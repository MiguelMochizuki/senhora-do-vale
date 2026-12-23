"""Checks the documentation rules of CONTRIBUTING.md.

Run: python -X utf8 tools/check_docs.py

GDScript: a ## header right after `extends` and a blank line below it; ##, not
#, above functions and variables; a description on every function longer than
LONG lines. Python: the same with docstrings, and a `Run:` line for whatever
can be run. Shaders: a // header after render_mode. Comments in English.
Documents: one title, on the first line that is not a warning; links that lead
somewhere; a line for each of them in docs/README.md."""
import ast, re, sys
from pathlib import Path

LONG = 12
ENGINE = {"_init", "_ready", "_process", "_physics_process", "_input",
          "_unhandled_input", "_initialize", "_draw"}
PORTUGUESE = re.compile(r"\b(não|uma|para|dela|dele|que|com|sem|está|são|pelo|pela|Missão)\b", re.I)
problems = []


def report(path, line, text):
    problems.append(f"{path.as_posix()}:{line}: {text}")


def english(path, line, comment):
    # Names of places and quoted options stay as the player sees them.
    if len(PORTUGUESE.findall(re.sub(r'"[^"]*"|`[^`]*`', "", comment))) > 1 or "Missão" in comment:
        report(path, line, "comment in Portuguese")


def gdscript(path):
    """Header, descriptions and comment style of one script."""
    lines = path.read_text(encoding="utf-8").split("\n")
    end = 1
    while lines[end].startswith("##"):
        end += 1
    if end == 1:
        report(path, 1, "no ## header right after extends")
    elif lines[end].strip():
        report(path, end+1, "no blank line after the header")
    for i, line in enumerate(lines):
        if re.match(r"\s*#", line):
            english(path, i+1, line)
        if re.match(r"(static )?func |(const|var|signal|enum) ", line) and re.match(r"# ", lines[i-1]):
            report(path, i, "# above a member, should be ##")
        found = re.match(r"(?:static )?func (\w+)", line)
        if not found or lines[i-1].startswith("##") or found[1] in ENGINE:
            continue
        if found[1] == "run" and path.parts[0] == "tests":
            continue        # The file's header says what the test does.
        size = 0
        for after in lines[i+1:]:
            if after and after[0] != "\t":
                break
            size += bool(after.strip())
        if size > LONG:
            report(path, i+1, f"{found[1]}() has {size} lines and no description")


def python(path):
    """Docstrings of one tool."""
    tree = ast.parse(path.read_text(encoding="utf-8"))
    header = ast.get_docstring(tree) or ""
    if not header:
        report(path, 1, "no docstring")
    elif "Run:" not in header and "Called by" not in header:
        report(path, 1, "the docstring does not say how to run it")
    if header and not header.split("\n")[0].endswith((".", ":")):
        report(path, 1, "the docstring does not start with one full sentence")
    outer = [n for n in tree.body if isinstance(n, (ast.FunctionDef, ast.ClassDef))]
    outer += [m for n in outer if isinstance(n, ast.ClassDef) for m in n.body if isinstance(m, ast.FunctionDef)]
    for node in outer:
        if node.end_lineno-node.lineno > LONG and not ast.get_docstring(node):
            report(path, node.lineno, f"{node.name} has no docstring")


def shader(path):
    lines = path.read_text(encoding="utf-8").split("\n")
    if not any(line.startswith("//") for line in lines[2:5]):
        report(path, 1, "no // header after render_mode")


def document(path):
    lines = [x for x in path.read_text(encoding="utf-8").split("\n")
             if x.strip() and not x.startswith((">", "<!--"))]
    if not lines[0].startswith("# "):
        report(path, 1, "does not start with a title")
    for i, line in enumerate(path.read_text(encoding="utf-8").split("\n")):
        for target in re.findall(r"\]\(([^)#\s]+)", line):
            if "://" not in target and not (path.parent/target).exists():
                report(path, i+1, f"broken link: {target}")


for folder in ("scripts", "tests"):
    for file in sorted(Path(folder).rglob("*.gd")):
        gdscript(file)
for file in sorted(Path("tools").glob("*.py")):
    python(file)
for file in sorted(Path("shaders").glob("*.gdshader")):
    shader(file)
index = Path("docs/README.md").read_text(encoding="utf-8")
for file in [Path("README.md"), Path("CONTRIBUTING.md"), *sorted(Path("docs").rglob("*.md"))]:
    document(file)
    if len(file.parts) > 2 and f"({file.relative_to('docs').as_posix()})" not in index:
        report(file, 1, "not in docs/README.md")
print("\n".join(problems) or "Documentation: no problems.")
sys.exit(bool(problems))
