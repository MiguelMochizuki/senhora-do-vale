"""The books in Markdown are the source of the game's words: what the tools
read in them must be exactly what the game carries.

Run: python -X utf8 -m unittest tests/book_test.py"""
import json, sys, unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "tools"))
import book, texts


def read(path):
    return (ROOT / path).read_text(encoding="utf-8")


class Books(unittest.TestCase):
    maxDiff = 2000

    def test_dialogues(self):
        made, kept = book.parse(read("docs/historia/DIALOGOS.md")), json.loads(read("data/dialogues/livro.json"))
        self.assertEqual(list(made["lines"]), list(kept["lines"]))
        for key, line in kept["lines"].items():
            self.assertEqual(made["lines"][key], line, key)
        self.assertEqual(made["titles"], kept["titles"])
        self.assertEqual(made["options"], kept["options"])

    def test_texts(self):
        made, kept = texts.parse(read("docs/historia/TEXTOS.md")), json.loads(read("data/items/textos.json"))
        self.assertEqual(list(made), list(kept))
        for key, entry in kept.items():
            self.assertEqual(made[key], entry, key)

    def test_a_changed_word_reaches_the_game(self):
        page = "## 1.1 O sonho\n\n**ROBIN** *(baixo)* Você *volta*?\n\nVolta? `1.1-001`\n"
        self.assertEqual(book.parse(page)["lines"]["1.1-001"], {"who": "ROBIN", "dir": "baixo", "text": "Você volta? Volta?"})


if __name__ == "__main__":
    unittest.main()
