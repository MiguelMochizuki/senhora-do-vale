"""Turns the dialogue book into data/dialogues/livro.json.

Run: python -I tools/book.py docs/historia/a_senhora_do_vale_dialogos.pdf data/dialogues/livro.json

The book's identifiers are kept (scene-NNN, e.g. 1.2-004). The PDF marks roles
by font: SemiBold for scene titles, speakers and option labels, Italic for
narration and stage directions, Regular 11.5 for speech, Regular 10 for notes
and effects, 7.5 for line numbers.

Output: {"lines": {id: {who, dir, text}}, "titles": {scene: title},
         "options": [{scene, key, label, effects, first}]}
A scene's opening paragraph is stored as line scene-000 with no speaker."""
import json, re, sys
from pypdf import PdfReader

SCENE = re.compile(r"^([1-5]\.\d+[a-z]?|[RF]\.\d+) (.+)$")
OPTION = re.compile(r"^([A-E])\. (.*)$")
# The book's own seams: 1.1 opens with a setting paragraph run into line 001.
SPLITS = {"1.1-001": "Uma menina corre"}


def runs(pdf):
    for page in PdfReader(pdf).pages:
        found = []
        def visit(text, cm, tm, font, size):
            if text.strip():
                found.append(((font or {}).get("/BaseFont", "").split("+")[-1], round(size, 1), text))
        page.extract_text(visitor_text=visit)
        yield from found


def clean(parts):
    return re.sub(r"\s+", " ", "".join(parts)).strip()


def main(pdf, out):
    """Reads the PDF run by run and files each one by its font."""
    lines, intros, options, titles = {}, {}, [], {}
    scene, who, direction, speech, meta = None, "", "", [], []
    option, started = None, False
    for font, size, text in runs(pdf):
        bold, italic = "SemiBold" in font, "Italic" in font
        stripped = text.strip()
        if size != 10.0 or bold:
            if meta and option is not None and option["effects"] is None:
                option["effects"] = clean(meta)
            meta = [] if not (size == 10.0 and not bold) else meta
        if bold and size >= 14 and SCENE.match(stripped):
            started = started or stripped.startswith("1.1 O sonho")
            scene = SCENE.match(stripped).group(1)
            titles[scene] = SCENE.match(stripped).group(2)
            who, direction, speech, option = "", "", [], None
            continue
        if not started or scene is None or size == 9.0:
            continue
        if size == 7.5 and re.fullmatch(r"\d{3}", stripped):
            key = f"{scene}-{stripped}"
            said = clean(speech)
            if key in SPLITS:
                cut = said.index(SPLITS[key])
                intros[scene], said = said[:cut].strip(), said[cut:]
            lines[key] = {"who": who, "dir": direction, "text": said}
            if option is not None and option["first"] is None:
                option["first"] = key
            who, direction, speech = "", "", []
            continue
        if bold and size == 10.0:
            match = OPTION.match(stripped)
            if match:
                option = {"scene": scene, "key": match.group(1), "label": match.group(2).strip(), "effects": None, "first": None}
                options.append(option)
                if speech:  # setting paragraph before the first choice
                    intros.setdefault(scene, clean(speech))
                    speech = []
            else:
                if speech and not who:
                    intros.setdefault(scene, clean(speech))
                    speech = []
                who = stripped
            continue
        if bold:
            if speech and not who:
                intros.setdefault(scene, clean(speech))
                speech = []
            continue  # "Escolha:" headers
        if size == 10.0:
            meta.append(text)
            if speech and not who and stripped.startswith(("Nota:", "Se:")):
                intros.setdefault(scene, clean(speech))
                speech = []
            continue
        if italic and who and not speech and stripped.startswith("("):
            direction = stripped.strip("()")
            continue
        speech.append(text)
    for scene, text in intros.items():
        lines[f"{scene}-000"] = {"who": "", "dir": "", "text": text}
    lines = dict(sorted(lines.items(), key=lambda item: order(item[0])))
    with open(out, "w", encoding="utf-8", newline="\n") as f:
        json.dump({"lines": lines, "titles": titles, "options": options}, f, ensure_ascii=False, indent=1)
    print(len(lines), "falas,", len(intros), "aberturas,", len(options), "opções")


def order(key):
    scene, number = key.rsplit("-", 1)
    head, _, tail = scene.partition(".")
    digits = re.match(r"(\d+)(.*)", tail)
    return (head.isdigit(), head, int(digits.group(1)), digits.group(2), int(number))


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
