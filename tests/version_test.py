"""The number of a release, decided from the commits since the last one.

Run: python -X utf8 -m unittest tests/version_test.py
"""

import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent.parent / "tools"))
import version


class Next(unittest.TestCase):
    def check(self, last, commits, expected):
        self.assertEqual(version.following(last, commits), expected)

    def test_first_release_is_what_the_project_says(self):
        self.check(None, ["feat: tudo"], "0.1.0")

    def test_nothing_the_player_sees_makes_no_release(self):
        self.check("0.1.0", ["docs: x", "test: y", "chore: z", "refactor(road): w"], None)
        self.check("0.1.0", [], None)

    def test_features_and_fixes_inside_an_act_are_patches(self):
        for commit in ("fix: a luta", "feat(road): a carroça", "perf: a capa"):
            self.check("0.1.3", [commit], "0.1.4")

    def test_a_new_act_is_a_minor(self):
        self.check("0.1.7", ["fix: x", "feat(ato): começa o Ato II"], "0.2.0")

    def test_breaking_old_saves_is_a_minor_before_one(self):
        self.check("0.1.7", ["feat!: novo formato"], "0.2.0")
        self.check("0.1.7", ["feat(core)!: novo formato"], "0.2.0")
        self.check("0.1.7", ["fix: x\n\nBREAKING CHANGE: partidas antigas não abrem"], "0.2.0")

    def test_plain_semver_after_one(self):
        self.check("1.2.3", ["fix: x"], "1.2.4")
        self.check("1.2.3", ["fix: x", "feat: y"], "1.3.0")
        self.check("1.2.3", ["feat!: z"], "2.0.0")

    def test_numbers_are_not_text(self):
        self.check("0.1.9", ["fix: x"], "0.1.10")

    def test_notes_group_what_the_player_sees(self):
        notes = version.notes(["feat(ui): minimapa", "fix: a luta", "docs: nada"])
        self.assertIn("## Novidades\n\n- Minimapa", notes)
        self.assertIn("## Correções\n\n- A luta", notes)
        self.assertNotIn("nada", notes)


if __name__ == "__main__":
    unittest.main()
