import copy
import json
import unittest

from scripts.exercise_audit import (
    EXERCISES_DIR,
    audit_exercises,
    audit_task,
    words_known_by,
)

LESSON = "04_definiteness_demonstratives"


class ExerciseFilesTests(unittest.TestCase):
    def test_exercises_follow_the_rules(self):
        self.assertGreater(len(list(EXERCISES_DIR.glob("*.json"))), 0)
        self.assertEqual(audit_exercises(), [])


class ExerciseAuditRuleTests(unittest.TestCase):
    def setUp(self):
        path = EXERCISES_DIR / f"{LESSON}.json"
        tasks = json.loads(path.read_text(encoding="utf-8"))["tasks"]
        self.known = words_known_by(f"{LESSON}.md")
        self.choose = copy.deepcopy(
            next(task for task in tasks if task["id"] == "this_is_a_girl")
        )
        self.build = copy.deepcopy(
            next(task for task in tasks if task["type"] == "build")
        )

    def assert_problem(self, task, expected):
        problems = audit_task(task, self.known)
        self.assertTrue(any(expected in problem for problem in problems), problems)

    def test_detects_two_correct_options(self):
        for option in self.choose["options"]:
            option["correct"] = True
        self.assert_problem(self.choose, "exactly one correct option")

    def test_detects_a_correct_option_that_does_not_fit_the_result(self):
        self.choose["options"][0].pop("correct")
        self.choose["options"][1]["correct"] = True
        self.assert_problem(self.choose, "does not give the result")

    def test_detects_a_missing_language(self):
        self.choose["why"]["en"] = ""
        self.assert_problem(self.choose, "why has no en text")

    def test_detects_a_word_from_a_later_lesson(self):
        self.choose["options"][1]["text"] = "מִשְׁפָּחָה"
        self.assert_problem(self.choose, "not taught yet")

    def test_detects_tiles_that_cannot_make_the_answer(self):
        self.build["tiles"].pop(0)
        self.assert_problem(self.build, "tiles cannot make")


if __name__ == "__main__":
    unittest.main()
