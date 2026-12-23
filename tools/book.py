"""Turns the dialogue book into data/dialogues/livro.json.

Run: python -X utf8 tools/book.py

The book is docs/historia/DIALOGOS.md, and what it says is what counts. Its
identifiers are kept (scene-NNN, e.g. 1.2-004). How it is read:
    ## 1.2 Title                         a scene
    **WHO** *(direction)* text `1.2-004` a line, over one or more paragraphs
    *text* `1.2-001`                     narration
    **A. label** effects                 an option; its first line comes next
    Nota: / **Se: …** / Segue para       for people, not for the game

Output: {"lines": {id: {who, dir, text}}, "titles": {scene: title},
         "options": [{scene, key, label, effects, first}]}
A scene's opening paragraph is stored as line scene-000 with no speaker."""
import json, re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SOURCE, TARGET = ROOT / "docs/historia/DIALOGOS.md", ROOT / "data/dialogues/livro.json"
SCENE = re.compile(r"^## ([1-5]\.\d+[a-z]?|[RF]\.\d+) (.+)$")
OPTION = re.compile(r"^\*\*([A-E])\. ?([^*]*)\*\*(.*)$", re.S)
SPEAKER = re.compile(r"^\*\*([^*]+)\*\*(?: \*\(([^*]*)\)\*)?(.*)$", re.S)
NUMBER = re.compile(r"\s*`([^`]+-\d{3})`$")
ASIDE = ("Nota:", "Se:", "**Se:", "Segue para")


def clean(text):
    return re.sub(r"\s+", " ", text.replace("*", "")).strip()


def parse(page):
    """Reads the book paragraph by paragraph."""
    lines, intros, options, titles = {}, {}, [], {}
    scene, who, direction, speech, option = None, "", "", [], None

    def open_scene():
        """What came before anybody spoke is the setting of the scene."""
        nonlocal speech
        if speech and not who:
            if not any(key.startswith(scene + "-") for key in lines):
                intros.setdefault(scene, clean(" ".join(speech)))
            speech = []

    for block in re.split(r"\n\s*\n", page):
        block = block.strip()
        title = SCENE.match(block)
        if title:
            scene = title.group(1)
            titles[scene] = title.group(2)
            who, direction, speech, option = "", "", [], None
            continue
        if scene is None or not block:
            continue
        if block.startswith(("#", *ASIDE)):
            open_scene()
            continue
        choice = OPTION.match(block)
        if choice:
            open_scene()
            if not choice.group(2):  # only points to another scene
                continue
            option = {"scene": scene, "key": choice.group(1), "label": choice.group(2).strip(),
                      "effects": clean(choice.group(3)) or None, "first": None}
            options.append(option)
            continue
        number = NUMBER.search(block)
        block = NUMBER.sub("", block)
        if number and number.group(1).endswith("-001"):
            open_scene()
        speaker = SPEAKER.match(block)
        if speaker:
            open_scene()
            who, direction, block = speaker.group(1).strip(), speaker.group(2) or "", speaker.group(3)
        speech.append(block)
        if number:
            key, said = number.group(1), clean(" ".join(speech))
            lines[key] = {"who": who, "dir": direction, "text": said}
            if option is not None and option["first"] is None:
                option["first"] = key
            who, direction, speech = "", "", []
    for place, text in intros.items():
        lines[f"{place}-000"] = {"who": "", "dir": "", "text": text}
    return {"lines": dict(sorted(lines.items(), key=lambda item: order(item[0]))), "titles": titles, "options": options}


def order(key):
    scene, number = key.rsplit("-", 1)
    head, _, tail = scene.partition(".")
    digits = re.match(r"(\d+)(.*)", tail)
    return (head.isdigit(), head, int(digits.group(1)), digits.group(2), int(number))


if __name__ == "__main__":
    book = parse(SOURCE.read_text(encoding="utf-8"))
    TARGET.write_text(json.dumps(book, ensure_ascii=False, indent=1), encoding="utf-8", newline="\n")
    print(len(book["lines"]), "falas,", len(book["options"]), "opções")
