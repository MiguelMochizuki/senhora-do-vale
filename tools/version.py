"""Decides the number of the next release from the commits since the last tag.

Before 1.0.0 (the whole story), a new act or a change that breaks old saves
moves the middle number; any other feature or fix moves the last one. From
1.0.0 on it is plain Semantic Versioning. Commits the player never sees make
no release.

Run: python -X utf8 tools/version.py [--apply | --check vX.Y.Z | --notes]
"""

import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).parent.parent
PROJECT = ROOT / "project.godot"
FIRST = "0.1.0"
SEEN = {"feat": "Novidades", "fix": "Correções", "perf": "Desempenho"}
HEAD = re.compile(r"^(?P<kind>\w+)(?:\((?P<scope>[^)]*)\))?(?P<bang>!)?: (?P<text>.+)")
LINE = re.compile(r'^config/version="([^"]*)"$', re.M)


def weigh(commit):
    """How much a commit weighs: 3 breaks, 2 is a new act, 1 a feature, 0 a fix; -1 unseen."""
    head = HEAD.match(commit)
    if not head:
        return -1
    if head["bang"] or "\nBREAKING CHANGE:" in commit:
        return 3
    if head["kind"] == "feat":
        return 2 if head["scope"] == "ato" else 1
    return 0 if head["kind"] in SEEN else -1


def following(last, commits):
    """The version after [last] ("X.Y.Z" or None), or None if nothing changed for the player."""
    if last is None:
        return FIRST
    weight = max(map(weigh, commits), default=-1)
    if weight < 0:
        return None
    major, minor, patch = map(int, last.split("."))
    if major and weight == 3:
        return f"{major + 1}.0.0"
    if weight >= (1 if major else 2):
        return f"{major}.{minor + 1}.0"
    return f"{major}.{minor}.{patch + 1}"


def notes(commits):
    """The page of a release: what the player sees, grouped by kind."""
    groups = {title: [] for title in SEEN.values()}
    for commit in commits:
        head = HEAD.match(commit)
        if head and head["kind"] in SEEN:
            groups[SEEN[head["kind"]]].append("- " + head["text"][0].upper() + head["text"][1:])
    return "\n\n".join(f"## {title}\n\n" + "\n".join(rows) for title, rows in groups.items() if rows)


def git(*words):
    return subprocess.run(["git", *words], cwd=ROOT, capture_output=True, text=True, encoding="utf-8")


def history(before="HEAD"):
    """The last tag before [before], as X.Y.Z or None, and the commits since."""
    found = git("describe", "--tags", "--abbrev=0", "--match", "v[0-9]*", before)
    tag = found.stdout.strip() if found.returncode == 0 else None
    log = git("log", "--format=%B%x00", f"{tag}..HEAD" if tag else "HEAD").stdout
    return tag and tag[1:], [text.strip() for text in log.split("\0") if text.strip()]


def main():
    """Answers the option asked for; alone, prints the next number."""
    words = sys.argv[1:]
    text = PROJECT.read_text(encoding="utf-8")
    now = LINE.search(text)[1]
    if words[:1] == ["--check"]:
        if words[1] != "v" + now:
            sys.exit(f"A tag {words[1]} não bate com a versão {now} de project.godot.")
        return
    if words == ["--notes"]:
        # On the tagged commit itself, the notes start at the tag before it.
        last, commits = history("HEAD^")
        print(notes(commits) if last else "Primeira versão: o Ato I completo.")
        return
    target = following(*history())
    if target is None:
        sys.exit("Nada mudou para quem joga: não há release a fazer.")
    if words == ["--apply"]:
        PROJECT.write_text(LINE.sub(f'config/version="{target}"', text), encoding="utf-8", newline="\n")
    print(target)


if __name__ == "__main__":
    main()
