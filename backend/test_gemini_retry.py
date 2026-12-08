import unittest
from unittest.mock import Mock, call, patch

from google.genai import errors
import httpx

from backend.main import call_gemini_with_retry, call_gemini_with_fallback


class GeminiRetryTest(unittest.TestCase):
    @staticmethod
    def api_error(code):
        return errors.APIError(code, {"error": {"code": code}})

    @patch("backend.main.time.sleep")
    def test_success_without_retry(self, sleep):
        request = Mock(return_value="response")

        self.assertEqual(call_gemini_with_retry(request, model="model"), "response")
        request.assert_called_once_with(model="model")
        sleep.assert_not_called()

    @patch("backend.main.time.sleep")
    def test_503_then_success(self, sleep):
        request = Mock(side_effect=[self.api_error(503), "response"])

        self.assertEqual(call_gemini_with_retry(request), "response")
        self.assertEqual(request.call_count, 2)
        sleep.assert_called_once_with(2)

    @patch("backend.main.time.sleep")
    def test_repeated_503_raises_after_one_retry(self, sleep):
        error = self.api_error(503)
        request = Mock(side_effect=error)

        with self.assertRaises(errors.APIError) as raised:
            call_gemini_with_retry(request)
        self.assertIs(raised.exception, error)
        self.assertEqual(request.call_count, 2)
        self.assertEqual(sleep.call_args_list, [call(2)])

    @patch("backend.main.time.sleep")
    def test_504_and_transport_timeout_retry(self, sleep):
        for error in (self.api_error(504), httpx.ReadTimeout("secret")):
            with self.subTest(error=type(error).__name__):
                request = Mock(side_effect=[error, "response"])
                self.assertEqual(call_gemini_with_retry(request), "response")
                self.assertEqual(request.call_count, 2)
        self.assertEqual(sleep.call_count, 2)

    @patch("backend.main.time.sleep")
    def test_insufficient_budget_stops_retry(self, sleep):
        request = Mock(side_effect=self.api_error(503))
        with patch("backend.main.time", Mock(monotonic=Mock(return_value=100), sleep=sleep)):
            with self.assertRaises(errors.APIError):
                call_gemini_with_retry(request, _deadline=131)
        self.assertEqual(request.call_count, 1)
        sleep.assert_not_called()

    @patch("backend.main.time.sleep")
    def test_404_raises_without_retry(self, sleep):
        error = self.api_error(404)
        request = Mock(side_effect=error)

        with self.assertRaises(errors.APIError) as raised:
            call_gemini_with_retry(request)
        self.assertIs(raised.exception, error)
        request.assert_called_once_with()
        sleep.assert_not_called()

    @patch("backend.main.time.sleep")
    def test_fallback_after_504_or_transport_timeout(self, sleep):
        for error in (self.api_error(504), httpx.ReadTimeout("private"), TimeoutError()):
            with self.subTest(error=type(error).__name__):
                request = Mock(side_effect=[error, error, 'fallback result'])
                result = call_gemini_with_fallback(request, model='primary',
                    fallback_model='fallback', feature='test', deadline=10**12, contents='prompt')
                self.assertEqual(result, 'fallback result')
                self.assertEqual([c.kwargs['model'] for c in request.call_args_list],
                                 ['primary', 'primary', 'fallback'])
                self.assertTrue(all(c.kwargs['contents'] == 'prompt' for c in request.call_args_list))

    @patch("backend.main.time.sleep")
    def test_insufficient_budget_prevents_fallback(self, sleep):
        request = Mock(side_effect=self.api_error(503))
        with patch("backend.main.time", Mock(monotonic=Mock(return_value=100), sleep=sleep)):
            with self.assertRaises(errors.APIError):
                call_gemini_with_fallback(request, model='primary', fallback_model='fallback',
                                          feature='test', deadline=131)
        request.assert_called_once_with(model='primary')
        sleep.assert_not_called()


if __name__ == "__main__":
    unittest.main()
