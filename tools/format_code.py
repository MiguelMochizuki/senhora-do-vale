"""Puts the spacing of the code in order, following Godot's style guide and PEP 8.

Run: python -X utf8 tools/format_code.py [--check]

Only spaces and blank lines change: the symbols are compared before and after,
and a file that would differ is left alone. GDScript: two blank lines around
functions, one between groups of members, spaces around operators and after
commas and colons. Python: the same, but arithmetic is left as written. With
--check nothing is written and the files out of order are listed."""
import ast
import re
import sys
from pathlib import Path

TOKEN = re.compile(r'''
    (?P<string>[&^r$]?(?:"""(?:\\.|[^\\])*?"""|\'\'\'(?:\\.|[^\\])*?\'\'\'|"(?:\\.|[^"\\])*"|'(?:\\.|[^'\\])*'))
  | (?P<comment>\#[^\n]*)
  | (?P<line>\\?\n)
  | (?P<space>[ \t]+)
  | (?P<number>0x[0-9a-fA-F_]+|0b[01_]+|(?:\d[\d_]*\.?[\d_]*|\.\d+)(?:e[+-]?\d+)?)
  | (?P<word>\$[\w/]+|@?[^\W\d]\w*)
  | (?P<op>\*\*=|<<=|>>=|:=|->|\*\*|<<|>>|==|!=|<=|>=|&&|\|\||\+=|-=|\*=|/=|%=|&=|\|=|\^=|\.\.|[-+*/%&|^~!<>=.,:;()\[\]{}])
''', re.X | re.S)
BINARY = {"**=", "<<=", ">>=", ":=", "->", "**", "<<", ">>", "==", "!=", "<=", ">=", "&&", "||",
          "+=", "-=", "*=", "/=", "%=", "&=", "|=", "^=", "+", "-", "*", "/", "%", "&", "|", "^",
          "<", ">", "="}
KEYWORDS = {"return", "in", "and", "or", "not", "if", "elif", "else", "while", "for", "match",
            "when", "await", "is", "as", "var", "const", "extends", "assert"}


def tokens(text):
    """The symbols of a script, as (kind, text)."""
    at, found = 0, []
    while at < len(text):
        m = TOKEN.match(text, at)
        if not m:
            raise ValueError(f"unknown symbol: {text[at:at+30]!r}")
        found.append((m.lastgroup, m[0]))
        at = m.end()
    return found


def symbols(text):
    """What must not change: everything but spaces and the ends of lines."""
    return [t for kind, t in tokens(text) if kind not in ("space", "line")]


def operand(kind, text):
    return kind in ("string", "number") or text in (")", "]", "}") or (kind == "word" and text not in KEYWORDS)


def spaced(text):
    """The script with its spaces in order within each line."""
    out, before, unary, gap, start = [], ("line", "\n"), False, False, True
    for kind, now in tokens(text):
        if kind == "line":
            out.append((" " if now[0] == "\\" else "")+now)
            before, unary, gap, start = (kind, now), False, False, True
            continue
        if kind == "space":
            if start:
                out.append(now)
            gap = not start
            start = False
            continue
        prefix = now in ("-", "+", "!", "~") and not operand(*before)
        if before[0] == "line":
            join = ""
        elif kind == "comment":
            join = "  "
        elif unary or before[1] in ("(", "[", "{", ".") or now in (",", ")", "]", "}", ".", ";", ":"):
            join = ""
        elif before[1] in (",", ":", ";") or (before[0] == "op" and before[1] in BINARY):
            join = " "
        elif now in BINARY and not prefix:
            join = " "
        elif now in ("(", "[") and operand(*before):
            join = ""
        else:
            join = " " if gap or operand(*before) and kind == "word" else ""
        out.append(join+now)
        before, unary, gap, start = (kind, now), prefix, False, False
    return "".join(out)


def spaced_python(text):
    """The same for Python: only commas, comparisons and plain assignments."""
    out, before, gap, start, depth, inline = [], "\n", "", True, 0, False
    for kind, now in tokens(text):
        if kind == "line":
            out.append((gap if now[0] == "\\" else "")+now)
            before, gap, start, inline = now, "", True, inline and depth > 0
            continue
        if kind == "space":
            gap = now
            continue
        # A default value in a lambda or a call keeps its = tight.
        inline = inline or now == "lambda"
        loose = {"==", "!=", "<=", ">=", "<", ">"} | (set() if depth or inline else {"="})
        if start:
            join = gap
        elif now == "," or now in ")]}" and before == ",":
            join = ""
        elif before == "," or before in loose or now in loose:
            join = " "
        else:
            join = gap
        out.append(join+now)
        depth += (now in ("(", "[", "{"))-(now in (")", "]", "}"))
        before, gap, start = now, "", False
    return "".join(out)


def open_lines(text):
    """For each line, whether it starts outside every bracket and string."""
    found, depth, at = [True], 0, 0
    for _, now in tokens(text):
        depth += (now in ("(", "[", "{"))-(now in (")", "]", "}"))
        for _ in range(now.count("\n")):
            found.append(depth == 0 and now in ("\n",))
    return found


def member(line):
    """The kind of block that a line at the margin opens."""
    line = re.sub(r"^(@\w+(\([^)]*\))?\s+)+", "", line)
    word = re.match(r"\w+", line)
    if re.match(r"(static func|func|class|def)\b", line):
        return "block"
    return {"static": "var"}.get(word[0], word[0]) if word else ""


def blank_lines(text):
    """Two blank lines around functions, one between groups of members."""
    lines, free = text.split("\n"), open_lines(text)
    items, held, gap = [], [], 0        # [kind, blank lines before, lines]
    for line, outside in zip(lines, free):
        if not outside:
            items[-1][2].append(line)
            continue
        line = line.rstrip()
        if not line:
            gap += 1
            continue
        if line[0] in " \t":
            body = items[-1][2]
            if held:
                raise ValueError("a comment at the margin inside a block")
            # Methods of an inner class stand one line apart.
            method = re.match(r"(\t|    )(static func|func|def) ", line) and re.match(r"class ", body[0].lstrip())
            if method:
                at = len(body)
                while re.match(r"\s+[#@]", body[at-1]) and not gap:
                    at -= 1
                if at > 1 and body[at-1]:
                    body.insert(at, "")
                    gap = 0
            body.extend([""]*min(gap, 1)+[line])
        elif line[0] in ")]}":
            items[-1][2].append(line)
        elif line[0] == "#" or re.fullmatch(r"@\w+(\(.*\))?", line):
            if held and gap:
                items.append(["comment", held[0], held[1]])
                held = []
            held = held or [gap, []]
            held[1].append(line)
        else:
            if held and gap:
                items.append(["comment", held[0], held[1]])
                held = []
            before, notes = held or (gap, [])
            items.append([member(line), before, notes+[line]])
            held = []
        gap = 0
    if held:
        items.append(["comment", *held])
    out, last = [], ""
    for kind, before, body in items:
        grouped = {"signal", "enum", "const", "var"}
        if "block" in (kind, last):
            before = 2
        elif kind != last and {kind, last} <= grouped:
            before = 1
        out.extend([""]*(min(before, 2 if "block" in (kind, last) else 1) if out else 0)+body)
        last = kind
    return "\n".join(out)+"\n"


def formatted(path):
    text = path.read_text(encoding="utf-8")
    python = path.suffix == ".py"
    result = blank_lines(spaced_python(text) if python else spaced(text))
    if symbols(result) != symbols(text) or python and ast.dump(ast.parse(result)) != ast.dump(ast.parse(text)):
        raise ValueError("the symbols would change")
    return text, result


if __name__ == "__main__":
    wrong = 0
    for file in [*sorted(Path("scripts").rglob("*.gd")), *sorted(Path("tests").glob("*.gd")), *sorted(Path("tools").glob("*.py"))]:
        try:
            old, new = formatted(file)
        except ValueError as error:
            print(f"{file.as_posix()}: not formatted: {error}")
            wrong += 1
            continue
        if old != new:
            print(file.as_posix())
            if "--check" in sys.argv:
                wrong += 1
            else:
                file.write_text(new, encoding="utf-8", newline="\n")
    sys.exit(bool(wrong))
