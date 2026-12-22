"""Turns one of the project's PDFs into Markdown, for reading and searching.

Run: python -X utf8 -I tools/pdf2md.py INPUT.pdf OUTPUT.md ["Warning on top"]

Headings, speakers, narration and line numbers are told apart by font, as in
tools/book.py. Lines of dialogue keep the book's identifier (1.2-004). After
writing, every word of the PDF is looked for in the result."""
import re, sys
from collections import Counter
from pypdf import PdfReader

BULLET = re.compile(r"^[\uf0b7\u2022\x7f\ue000-\uf8ff]\s*")
URL = re.compile(r"^https?://\S+$")
DOTS = re.compile(r"(\.\s+){4,}")
SCENE = re.compile(r"^([1-5]\.\d+[a-z]?|[RF]\.\d+) ")


def rows(pdf):
    """Printed lines as (page, x, y, [(font, size, text)])."""
    found = []
    for number, page in enumerate(PdfReader(pdf).pages):
        line = None

        def visit(text, cm, tm, font, size):
            nonlocal line
            x, y = round(tm[4]*cm[0]+cm[4]), round(tm[5]*cm[3]+cm[5])
            for part in re.split(r"(\n)", text):
                if part == "\n":
                    line = None
                elif part.strip():
                    if line is None or abs(line[2]-y) > 3:
                        line = (number, x, y, [])
                        found.append(line)
                    line[3].append(((font or {}).get("/BaseFont", "").split("+")[-1], round(size, 1), part))
        page.extract_text(visitor_text=visit)
    return [r for r in found if not (r[2] < 40 and "".join(s[2] for s in r[3]).strip().isdigit())
            and not DOTS.search("".join(s[2] for s in r[3]))]


def level(font, size, body):
    """Heading depth of a run, 0 for running text."""
    if size >= 24:
        return 1 if "ExtraBold" not in font else 2
    if "SemiBold" in font and size >= 14:
        return 3 if body == 12.0 else 2
    if size in (16.0, 13.0) and "Italic" in font:
        return 9
    if "SemiBold" in font and size == 12.0 and body == 11.5:
        return 4
    return 0


def convert(pdf, warning):
    """The whole document as Markdown, told apart by font."""
    lines = rows(pdf)
    sizes = Counter(s[1] for r in lines for s in r[3])
    body = 11.5 if sizes[11.5] > sizes[12.0] else 12.0
    out, scene, para, last, index = [], "", [], None, False

    def close():
        nonlocal para
        if not para:
            return
        verse = len(para) > 2 and max(len(re.sub(r"[*`]", "", p)) for p in para) < 50
        out.append("  \n".join(p.strip() for p in para) if verse else re.sub(r"(?<!\*)\* +\*(?!\*)", " ", re.sub(r" +", " ", " ".join(p.strip() for p in para))))
        para = []

    for page, x, y, spans in lines:
        font, size, _ = spans[0]
        text = re.sub(r"\s+", " ", "".join(s[2] for s in spans)).strip()
        bullet = BULLET.match(text)
        depth = level(font, size, body)
        if text in ("Cenas", "Textos"):
            index = True
        elif index and body == 11.5 and (size in (10.5, 11.0) or "SemiBold" in font and size in (10.0, 11.5)):
            continue  # the printed table of contents
        else:
            index = False
        if depth:
            same = last and last[3] == (font, size) and not para and 0 < last[2]-y < size*1.6
            if index:
                close()
                continue
            if same:
                out[-1] = out[-1].rstrip("*")+" "+text+("*" if depth == 9 else "")
            else:
                close()
                out.append("*"+text+"*" if depth == 9 else "#"*depth+" "+text)
            if SCENE.match(text):
                scene = SCENE.match(text).group(1)
            last = (page, x, y, (font, size))
            continue
        made = ""
        for f, s, t in spans:
            bare = t.strip()
            lead, tail = (" " if t[:1].isspace() else ""), (" " if t[-1:].isspace() else "")
            if s == 7.5 and re.fullmatch(r"\d{3}", bare):
                made += f" `{scene}-{bare}`"
            elif "Bold" in f:
                made += lead+"**"+bare+"**"+tail
            elif "Italic" in f:
                made += lead+"*"+bare+"*"+tail
            else:
                made += t
        made = made.replace("** **", " ").replace("* *", " ")
        if bullet:
            made = "- "+BULLET.sub("", made.strip())
        starts = "SemiBold" in font and size in (10.0, 10.5) or text.startswith(("Lembrança · ", "Diário · ", "Livro · "))
        gap = last is None or page == last[0] and (last[2]-y > size*1.62 or y > last[2])
        finished = last is not None and para and re.search(r"(`|[.!?”\"…):])$", para[-1].rstrip(" *"))
        turned = last is not None and page != last[0] and finished
        style = last is not None and last[3] != (font, size) and finished
        # A list item, a link and what follows a link stand on their own.
        starts = starts or bullet or bool(URL.match(text)) or bool(para and URL.match(para[-1].strip()) and not re.fullmatch(r"[\w./-]+", text))
        if starts or gap or turned or style or (para and para[-1].endswith("`")):
            close()
        para.append(made)
        last = (page, x, y, (font, size))
    close()
    if out[0].startswith("## ") and not any(x.startswith("# ") for x in out):
        out[0] = out[0][1:]
    head = [f"> **{warning}**"] if warning else []
    head.append(f"<!-- Gerado por tools/pdf2md.py a partir de {pdf.replace(chr(92), '/').split('/')[-1]}. -->")
    return "\n\n".join(head+out).replace("***(", "** *(")+"\n", lines


if __name__ == "__main__":
    source, target = sys.argv[1:3]
    result, printed = convert(source, sys.argv[3] if len(sys.argv) > 3 else "")
    with open(target, "w", encoding="utf-8", newline="\n") as file:
        file.write(result)
    words = lambda t: Counter(re.findall(r"\w+", t))
    # The index repeats titles, so compare which words exist, not how often.
    lost = words(" ".join("".join(s[2] for s in r[3]) for r in printed))-words(result)
    print(target, len(result), "caracteres; palavras que faltaram:", [w for w in lost if w not in words(result)])
