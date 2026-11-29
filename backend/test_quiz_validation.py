import contextlib
import io
import json
import unittest
from unittest.mock import Mock, patch

from backend.main import (AIError, QuizRequest, QuizValidationError, generate_quiz,
                          validate_quiz_questions)


def valid_questions():
    return [
        {"type": "multiple_choice" if i < 5 else "short_answer",
         "question": f"Question {i}", "answer": "A", "explanation": "Explanation",
         "options": ["A", "B", "C", "D"] if i < 5 else [],
         "difficulty": "easy", "concept": "shared", "subConcept": "shared",
         "keyPoints": [] if i < 5 else ["point 1", "point 2"]}
        for i in range(8)
    ]


class QuizValidationTests(unittest.TestCase):
    def test_valid_and_flexible_difficulty(self):
        for difficulties in (["easy"] * 8,
                             ["hard", "hard", "medium", "easy", "easy", "hard", "medium", "easy"]):
            with self.subTest(difficulties=difficulties):
                questions = valid_questions()
                for question, difficulty in zip(questions, difficulties):
                    question["difficulty"] = difficulty
                result = validate_quiz_questions(questions)
                self.assertEqual([q["difficulty"] for q in result], difficulties)
                self.assertEqual(result[5]["keyPoints"], ["point 1", "point 2"])
                self.assertEqual(len(result), 8)

    def test_invalid_structure(self):
        cases = []
        cases.extend(([None], valid_questions()[:-1], valid_questions() + [valid_questions()[0]]))
        q = valid_questions(); q[5]["type"] = "multiple_choice"; cases.append(q)
        q = valid_questions(); q[0] = None; cases.append(q)
        q = valid_questions(); q[0]["type"] = "other"; cases.append(q)
        for field in ("question", "answer", "explanation"):
            for value in (None, "  ", 4):
                q = valid_questions(); q[0][field] = value; cases.append(q)
            q = valid_questions(); del q[0][field]; cases.append(q)
        for options in (["A"], ["A", "A", "C", "D"], ["A", " ", "C", "D"],
                        ["A", 7, "C", "D"], "ABCD"):
            q = valid_questions(); q[0]["options"] = options; cases.append(q)
        q = valid_questions(); q[0]["answer"] = "missing"; cases.append(q)
        for options in (["A"], None, ""):
            q = valid_questions(); q[5]["options"] = options; cases.append(q)
        q = valid_questions(); q[5]["question"] = q[0]["question"]; cases.append(q)
        q = valid_questions(); q[0]["question"] = "word  spacing"; q[5]["question"] = " word\tspacing "; cases.append(q)
        for case in cases:
            with self.subTest(case=case):
                with self.assertRaises(QuizValidationError):
                    validate_quiz_questions(case)

    def test_normalization_and_compatibility(self):
        questions = valid_questions()
        questions[0].update(question=" Question 0 ", answer=" A ", explanation=" Explanation ",
                            options=[" A ", " B", "C ", " D "], keyPoints=["ignored"],
                            difficulty="bad", concept=[], subConcept={})
        questions[5]["keyPoints"] = [" ", None, " one ", "two", "one", 3, "three", "four", "five", "six"]
        questions[6].pop("keyPoints")
        questions[7]["keyPoints"] = "not an array"
        result = validate_quiz_questions(questions)
        self.assertEqual(result[0]["answer"], "A")
        self.assertEqual(result[0]["question"], "Question 0")
        self.assertEqual(result[0]["explanation"], "Explanation")
        self.assertEqual(result[0]["options"], ["A", "B", "C", "D"])
        self.assertEqual(result[0]["keyPoints"], [])
        self.assertEqual(result[0]["difficulty"], "unspecified")
        self.assertIsNone(result[0]["concept"])
        self.assertIsNone(result[0]["subConcept"])
        self.assertEqual(result[5]["keyPoints"], ["one", "two", "three", "four", "five"])
        self.assertEqual(result[6]["keyPoints"], [])
        self.assertEqual(result[7]["keyPoints"], [])
        self.assertEqual(result[1]["concept"], result[2]["concept"])
        self.assertEqual(result[1]["subConcept"], result[2]["subConcept"])
        self.assertEqual(result[1]["answer"], result[2]["answer"])

    def test_one_point_and_no_valid_points_are_allowed(self):
        questions = valid_questions()
        questions[5]["keyPoints"] = [" one "]
        questions[6]["keyPoints"] = [None, "  ", 7]
        result = validate_quiz_questions(questions)
        self.assertEqual(result[5]["keyPoints"], ["one"])
        self.assertEqual(result[6]["keyPoints"], [])

    def test_validation_failure_returns_existing_error_without_sensitive_log(self):
        questions = valid_questions()
        questions[0]["question"] = "PRIVATE_QUESTION"
        questions[0]["answer"] = "not an option"
        with patch("backend.main.api_key", "test-key"), patch("backend.main.genai.Client") as client:
            client.return_value.models.generate_content.return_value = Mock(text=json.dumps({"questions": questions}))
            logs = io.StringIO()
            with contextlib.redirect_stdout(logs), self.assertRaises(AIError) as raised:
                generate_quiz(QuizRequest(text="test material long enough"))
            self.assertEqual((raised.exception.status_code, raised.exception.code), (502, "AI_INVALID_RESPONSE"))
            self.assertIn("validation_error=answer_not_in_options index=0", logs.getvalue())
            self.assertNotIn("PRIVATE_QUESTION", logs.getvalue())
            client.return_value.models.generate_content.assert_called_once()


if __name__ == "__main__":
    unittest.main()
