"""Turns the book of memories, diary and letters into data/items/textos.json.

Run: python -I tools/texts.py docs/historia/a_senhora_do_vale_textos.pdf data/items/textos.json

Entries are keyed by the book's codes (L1..L5, D0..D14, B1..B11). Each has its
kind, title, the italic note under the title and the body. Paragraphs are
separated by blank lines; verse keeps its lines."""
import json, re, sys
from pypdf import PdfReader

HEADER = re.compile(r"^(Diário|Livro|Lembrança) · ([LDB]\d+)$")
LINE, GAP = 15.5, 20.0


def runs(pdf):
    for page in PdfReader(pdf).pages:
        found = []
        def visit(text, cm, tm, font, size):
            if text.strip():
                found.append(((font or {}).get("/BaseFont", "").split("+")[-1], round(size, 1),
                              cm[5] + tm[5] * cm[3], text))
        page.extract_text(visitor_text=visit)
        found.append(("page", 0, 0, ""))
        yield from found


def paragraphs(rows):
    """rows: [(y, italic, text)] in reading order -> list of (italic, [lines])."""
    blocks, last = [], None
    for y, italic, text in rows:
        if last is None or last - y > GAP or (blocks and blocks[-1][0] != italic):
            blocks.append((italic, []))
        if blocks[-1][1] and abs(last - y) < 1:
            blocks[-1][1][-1] += text
        else:
            blocks[-1][1].append(text)
        last = y
    return blocks


def join(lines):
    lines = [l.strip() for l in lines if l.strip()]
    verse = len(lines) > 1 and max(len(l) for l in lines[:-1]) < 52
    return "\n".join(lines) if verse else re.sub(r"\s+", " ", " ".join(lines))


def main(pdf, out):
    """Reads the PDF and files each entry under its code."""
    entries, current, rows = {}, None, []
    def close():
        if current:
            blocks = paragraphs(rows)
            note = join(blocks[0][1]) if blocks and blocks[0][0] else ""
            body = [join(lines) for italic, lines in (blocks[1:] if note else blocks)]
            entries[current["id"]]["note"] = note
            entries[current["id"]]["text"] = "\n\n".join(body)
    for font, size, y, text in runs(pdf):
        if font == "page":
            continue
        stripped = text.strip()
        match = HEADER.match(stripped) if size == 10.0 else None
        if match:
            close()
            kind = {"Diário": "diario", "Livro": "livro", "Lembrança": "lembranca"}[match.group(1)]
            current = {"id": match.group(2)}
            entries[current["id"]] = {"kind": kind, "title": "", "note": "", "text": ""}
            rows = []
            continue
        if current is None or (size in (9.0, 10.0) and "SemiBold" not in font):
            continue
        if "SemiBold" in font and size == 10.0:  # a speaker in the memories
            text = stripped.title().replace(" De ", " de ") + ": "
        if "SemiBold" in font and size >= 16 and not entries[current["id"]]["title"]:
            entries[current["id"]]["title"] = stripped
            continue
        # A new page restarts y near the top: treat it as a paragraph break.
        if rows and y > rows[-1][0] + 100:
            rows.append((rows[-1][0] - 2 * GAP, rows[-1][1], ""))
        rows.append((y, "Italic" in font and not rows_have_body(rows), text.replace("\n", "")))
    close()
    with open(out, "w", encoding="utf-8", newline="\n") as f:
        json.dump(entries, f, ensure_ascii=False, indent=1)
    print(len(entries), "textos:", " ".join(entries))


def rows_have_body(rows):
    return any(not italic and text.strip() for _, italic, text in rows)


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
