import json
from pathlib import Path
import unittest
from unittest.mock import Mock, patch

import httpx
from fastapi.testclient import TestClient

from backend import main
from backend.firebase_auth import require_firebase_user
from backend.rate_limiter import RateLimiter
from backend.practice_explanation import PracticeRequest


class PracticeEndpointTests(unittest.TestCase):
    def setUp(self):
        main.app.dependency_overrides[require_firebase_user] = lambda: 'verified-user'
        self.addCleanup(main.app.dependency_overrides.clear)
        self.client = TestClient(main.app)
        self.addCleanup(self.client.close)
        self.key = patch.object(main, 'api_key', 'test-key')
        self.key.start()
        self.addCleanup(self.key.stop)
        limiter = patch.object(main, 'rate_limiter', RateLimiter())
        limiter.start()
        self.addCleanup(limiter.stop)
        client = patch.object(main.genai, 'Client')
        self.gemini = client.start()
        self.addCleanup(client.stop)
        self.generate = self.gemini.return_value.models.generate_content
        self.generate.return_value = Mock(text=json.dumps({'summary': '요약', 'principle': '원리',
            'resultExplanation': '결과', 'comparison': None, 'keyConcepts': ['개념'], 'caution': '주의'}))
        self.payload = {'practiceType': 'page_replacement', 'algorithm': 'fifo',
            'inputs': {'referenceString': [1, 2], 'frameCount': 2},
            'results': {'pageFaults': 2, 'pageHits': 0, 'faultRate': 100, 'hitRate': 0},
            'steps': [], 'comparison': []}

    def test_success_uses_one_gemini_call_and_no_uid(self):
        response = self.client.post('/practice/explain', json=self.payload)
        self.assertEqual(response.status_code, 200)
        self.assertEqual(response.json()['summary'], '요약')
        self.generate.assert_called_once()
        kwargs = self.generate.call_args.kwargs
        self.assertEqual(kwargs['model'], main.SUMMARY_MODEL)
        self.assertNotIn('verified-user', kwargs['contents'])
        self.assertEqual(json.loads(kwargs['contents'])['inputs'], self.payload['inputs'])

    def test_authentication_required(self):
        main.app.dependency_overrides.clear()
        response = self.client.post('/practice/explain', json=self.payload)
        self.assertEqual(response.status_code, 401)
        self.gemini.assert_not_called()

    def test_invalid_requests_rejected_before_gemini(self):
        for update in ({'practiceType': 'unknown'}, {'inputs': {}},
                       {'inputs': {'referenceString': [1], 'frameCount': '2'}},
                       {'inputs': {'referenceString': [True], 'frameCount': 2}},
                       {'inputs': {'referenceString': [1], 'frameCount': -1}},
                       {'inputs': {'referenceString': [1], 'frameCount': 2, 'email': 'test@example.com'}},
                       {'algorithm': 'ignore instructions'}):
            response = self.client.post('/practice/explain', json={**self.payload, **update})
            self.assertEqual(response.status_code, 422)
        self.gemini.assert_not_called()

    def test_invalid_ai_output_does_not_retry(self):
        self.generate.return_value = Mock(text='{"summary": "only"}')
        response = self.client.post('/practice/explain', json=self.payload)
        self.assertEqual(response.json()['code'], 'AI_INVALID_RESPONSE')
        self.generate.assert_called_once()

    def test_comparison_requires_explanation_when_data_is_provided(self):
        payload = {**self.payload, 'comparison': [{'algorithm': 'fifo', 'faults': 2, 'hits': 0}]}
        response = self.client.post('/practice/explain', json=payload)
        self.assertEqual(response.json()['code'], 'AI_INVALID_RESPONSE')
        self.generate.assert_called_once()

    def test_transient_error_is_bounded_and_sanitized(self):
        self.generate.side_effect = httpx.ReadTimeout('private information')
        with patch.object(main.time, 'sleep'):
            response = self.client.post('/practice/explain', json=self.payload)
        self.assertEqual(response.json()['code'], 'AI_TIMEOUT')
        self.assertNotIn('private information', response.text)
        self.assertEqual(self.generate.call_count, 2)

    def test_non_finite_number_rejected(self):
        payload = {**self.payload, 'results': {**self.payload['results'], 'faultRate': float('nan')}}
        response = self.client.post('/practice/explain', content=json.dumps(payload), headers={'content-type': 'application/json'})
        self.assertEqual(response.status_code, 422)
        self.gemini.assert_not_called()

    def test_all_fifteen_actual_flutter_payloads_validate(self):
        fixtures = json.loads(Path(__file__).with_name('practice_fixtures.json').read_text(encoding='utf-8'))
        self.assertEqual(len({item['practiceType'] for item in fixtures}), 15)
        for payload in fixtures:
            with self.subTest(practice=payload['practiceType']):
                PracticeRequest.model_validate(payload)

    def test_oversized_body_is_rejected_before_gemini(self):
        response = self.client.post('/practice/explain', content=b' ' * 131073,
                                    headers={'content-type': 'application/json'})
        self.assertEqual(response.status_code, 413)
        self.gemini.assert_not_called()


if __name__ == '__main__':
    unittest.main()
