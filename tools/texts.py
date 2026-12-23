"""Turns the book of memories, diary and letters into data/items/textos.json.

Run: python -X utf8 tools/texts.py

The book is docs/historia/TEXTOS.md, and what it says is what counts. Entries
are keyed by its codes (L1..L5, D0..D14, B1..B11). Each has its kind, title,
the italic note under the title and the body. Paragraphs are separated by
blank lines; verse ends its lines with two spaces and keeps them."""
import json, re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SOURCE, TARGET = ROOT / "docs/historia/TEXTOS.md", ROOT / "data/items/textos.json"
HEADER = re.compile(r"^(Diário|Livro|Lembrança) · ([LDB]\d+)$")
KINDS = {"Diário": "diario", "Livro": "livro", "Lembrança": "lembranca"}
SPEAKER = re.compile(r"^\*\*([^*]+)\*\*\s+(?=\S)")


def clean(block):
    """The words of a paragraph, without the marks; verse keeps its lines."""
    speaker = SPEAKER.match(block)
    lead = ""
    if speaker:
        lead, block = speaker.group(1).strip().title().replace(" De ", " de ") + ": ", block[speaker.end():]
    lines = [re.sub(r"\s+", " ", line.replace("*", "")).strip() for line in block.split("\n")]
    return lead + ("\n" if "  \n" in block else " ").join(lines)


def parse(page):
    """Files each entry of the book under its code."""
    entries, entry = {}, None
    for block in re.split(r"\n\s*\n", page):
        block = block.strip()
        header = HEADER.match(block)
        if header:
            entry = {"kind": KINDS[header.group(1)], "title": "", "note": "", "text": ""}
            entries[header.group(2)] = entry
        elif entry is None or not block:
            continue
        elif block.startswith("#"):
            entry["title"] = block.lstrip("# ")
        elif not entry["note"] and not entry["text"] and re.fullmatch(r"\*[^*].*[^*]\*", block, re.S):
            entry["note"] = clean(block)
        else:
            entry["text"] += ("\n\n" if entry["text"] else "") + clean(block)
    return entries


if __name__ == "__main__":
    entries = parse(SOURCE.read_text(encoding="utf-8"))
    TARGET.write_text(json.dumps(entries, ensure_ascii=False, indent=1), encoding="utf-8", newline="\n")
    print(len(entries), "textos:", " ".join(entries))
