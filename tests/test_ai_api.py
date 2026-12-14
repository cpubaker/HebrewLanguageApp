import contextlib
import http.client
import json
import os
import tempfile
import threading
import unittest
from http.server import ThreadingHTTPServer
from pathlib import Path
from unittest import mock

from backend.ai_api.cache import JsonDiskCache
from backend.ai_api.content import (
    RequestValidationError,
    normalize_practice_text_request,
    normalize_word_context_request,
)
from backend.ai_api.openai_client import OpenAIClientError
from backend.ai_api.rate_limiter import RateLimiter
from backend.ai_api.server import AiApiApplication, create_handler


class AiApiApplicationTests(unittest.TestCase):
    def test_word_contexts_are_generated_and_cached(self):
        with tempfile.TemporaryDirectory() as temp_dir:
            fake_client = FakeOpenAIClient()
            app = _make_application(temp_dir, fake_client)

            payload = {
                "words": [
                    {
                        "word_id": "word_book",
                        "hebrew": "ספר",
                        "translation": "книга",
                        "english": "book",
                        "transcription": "sefer",
                    }
                ]
            }

            first_response = app.handle_word_contexts(payload)
            second_response = app.handle_word_contexts(payload)

        self.assertEqual(fake_client.word_context_calls, 1)
        self.assertEqual(first_response, second_response)
        self.assertEqual(first_response["contexts"][0]["word_id"], "word_book")
        self.assertEqual(first_response["contexts"][0]["source"], "ai")
        self.assertTrue(first_response["contexts"][0]["is_new"])
        self.assertEqual(first_response["contexts"][0]["translation"], "Я читаю книгу.")
        # Ukrainian responses keep the legacy field for older app builds.
        self.assertEqual(first_response["contexts"][0]["ukrainian"], "Я читаю книгу.")
        self.assertEqual(fake_client.last_target_language, "uk")

    def test_word_contexts_use_requested_target_language(self):
        with tempfile.TemporaryDirectory() as temp_dir:
            fake_client = FakeOpenAIClient()
            app = _make_application(temp_dir, fake_client)
            base_word = {"word_id": "word_book", "hebrew": "ספר", "english": "book"}

            app.handle_word_contexts({"words": [base_word]})
            en_response = app.handle_word_contexts(
                {"target_language": "en", "words": [base_word]}
            )

        # Different languages must not share a cache entry.
        self.assertEqual(fake_client.word_context_calls, 2)
        self.assertEqual(fake_client.last_target_language, "en")
        context = en_response["contexts"][0]
        self.assertEqual(context["translation"], "I am reading a book.")
        self.assertEqual(context["target_language"], "en")
        self.assertNotIn("ukrainian", context)

    def test_unknown_target_language_is_rejected(self):
        with self.assertRaises(RequestValidationError):
            normalize_word_context_request(
                {"target_language": "de", "words": [{"word_id": "w", "hebrew": "ספר"}]}
            )

    def test_target_language_defaults_to_ukrainian(self):
        normalized = normalize_practice_text_request(
            {"target_language": " ", "words": [{"word_id": "w", "hebrew": "ספר"}]}
        )

        self.assertEqual(normalized["target_language"], "uk")

    def test_practice_texts_are_generated_and_cached(self):
        with tempfile.TemporaryDirectory() as temp_dir:
            fake_client = FakeOpenAIClient()
            app = _make_application(temp_dir, fake_client)

            payload = {
                "mode": "reading_practice",
                "words": [
                    {
                        "word_id": "word_house",
                        "hebrew": "בית",
                        "translation": "будинок",
                        "english": "house",
                        "transcription": "bayit",
                    }
                ],
            }

            first_response = app.handle_practice_texts(payload)
            second_response = app.handle_practice_texts(payload)

        self.assertEqual(fake_client.practice_text_calls, 1)
        self.assertEqual(first_response, second_response)
        self.assertEqual(first_response["texts"][0]["word_ids"], ["word_house"])
        self.assertEqual(first_response["texts"][0]["source"], "ai")
        self.assertEqual(
            first_response["texts"][0]["translation"], "Будинок близько до школи."
        )

    def test_practice_texts_in_english_have_english_fallback_title(self):
        with tempfile.TemporaryDirectory() as temp_dir:
            fake_client = FakeOpenAIClient(practice_title="")
            app = _make_application(temp_dir, fake_client)

            response = app.handle_practice_texts(
                {
                    "target_language": "en",
                    "words": [{"word_id": "word_house", "hebrew": "בית"}],
                }
            )

        text = response["texts"][0]
        self.assertEqual(text["title"], "Practice text")
        self.assertEqual(text["translation"], "The house is close to the school.")
        self.assertNotIn("ukrainian", text)

    def test_invalid_word_request_is_rejected(self):
        with self.assertRaises(RequestValidationError):
            normalize_word_context_request({"words": []})

    def test_practice_text_request_is_bounded(self):
        payload = {
            "max_texts": 20,
            "words": [
                {"word_id": f"word_{index}", "hebrew": "ספר"}
                for index in range(30)
            ],
        }

        normalized = normalize_practice_text_request(payload)

        self.assertEqual(normalized["max_texts"], 3)
        self.assertEqual(len(normalized["words"]), 20)


class FakeOpenAIClient:
    model = "test-model"

    def __init__(self, practice_title="בית קרוב"):
        self.word_context_calls = 0
        self.practice_text_calls = 0
        self.last_target_language = None
        self.practice_title = practice_title

    def generate_word_contexts(self, request_payload):
        self.word_context_calls += 1
        self.last_target_language = request_payload["target_language"]
        translations = {"uk": "Я читаю книгу.", "en": "I am reading a book."}
        return {
            "contexts": [
                {
                    "word_id": request_payload["words"][0]["word_id"],
                    "hebrew": "אני קורא ספר.",
                    "translation": translations[request_payload["target_language"]],
                }
            ]
        }

    def generate_practice_texts(self, request_payload):
        self.practice_text_calls += 1
        self.last_target_language = request_payload["target_language"]
        translations = {
            "uk": "Будинок близько до школи.",
            "en": "The house is close to the school.",
        }
        return {
            "texts": [
                {
                    "title": self.practice_title,
                    "hebrew": "הבית קרוב לבית הספר.",
                    "translation": translations[request_payload["target_language"]],
                    "word_ids": [request_payload["words"][0]["word_id"]],
                }
            ]
        }


def _make_application(temp_dir, fake_client):
    return AiApiApplication(
        cache=JsonDiskCache(Path(temp_dir) / "cache.json"),
        openai_client=fake_client,
    )


WORD_PAYLOAD = {"words": [{"word_id": "word_book", "hebrew": "ספר"}]}


class AiApiHttpTests(unittest.TestCase):
    def test_health_and_unknown_endpoints(self):
        with _serve() as request:
            self.assertEqual(request("GET", "/health")[:2], (200, {"status": "ok"}))
            self.assertEqual(request("GET", "/nope")[0], 404)
            self.assertEqual(request("POST", "/nope", WORD_PAYLOAD)[0], 404)

    def test_post_returns_generated_contexts(self):
        with _serve() as request:
            status, body, _ = request("POST", "/ai/word-contexts", WORD_PAYLOAD)

        self.assertEqual(status, 200)
        self.assertEqual(body["contexts"][0]["word_id"], "word_book")

    def test_bad_requests_are_rejected(self):
        with _serve() as request:
            self.assertEqual(request("POST", "/ai/word-contexts", {"words": []})[0], 400)
            self.assertEqual(request("POST", "/ai/word-contexts", [1, 2])[0], 400)
            self.assertEqual(request("POST", "/ai/word-contexts", "{broken")[0], 400)
            self.assertEqual(request("POST", "/ai/word-contexts")[0], 400)

    def test_upstream_error_is_hidden_behind_bad_gateway(self):
        with _serve(client=FailingOpenAIClient()) as request:
            status, body, _ = request("POST", "/ai/word-contexts", WORD_PAYLOAD)

        self.assertEqual(status, 502)
        self.assertEqual(body, {"error": "AI upstream error."})

    def test_rate_limit_returns_429(self):
        limiter = RateLimiter(max_requests=1, window_seconds=60.0)
        with _serve(rate_limiter=limiter) as request:
            self.assertEqual(request("POST", "/ai/word-contexts", WORD_PAYLOAD)[0], 200)
            self.assertEqual(request("POST", "/ai/word-contexts", WORD_PAYLOAD)[0], 429)

    def test_cors_headers_only_for_allowed_origins(self):
        allowed = "https://app.example"
        with _serve(allowed_origins=frozenset({allowed})) as request:
            _, _, ok_headers = request("OPTIONS", "/ai/word-contexts", origin=allowed)
            _, _, other_headers = request(
                "OPTIONS", "/ai/word-contexts", origin="https://evil.example"
            )

        self.assertEqual(ok_headers.get("Access-Control-Allow-Origin"), allowed)
        self.assertIsNone(other_headers.get("Access-Control-Allow-Origin"))


class FailingOpenAIClient(FakeOpenAIClient):
    def generate_word_contexts(self, request_payload):
        raise OpenAIClientError("boom", upstream_status=500, upstream_body="secret")


@contextlib.contextmanager
def _serve(client=None, **handler_options):
    """Runs the real HTTP handler on a free local port and yields a request helper."""
    with tempfile.TemporaryDirectory() as temp_dir, mock.patch.dict(
        os.environ, {"AI_API_QUIET_LOGS": "1"}
    ):
        app = _make_application(temp_dir, client or FakeOpenAIClient())
        server = ThreadingHTTPServer(
            ("127.0.0.1", 0), create_handler(app, **handler_options)
        )
        threading.Thread(target=server.serve_forever, daemon=True).start()

        def request(method, path, body=None, origin=None):
            connection = http.client.HTTPConnection(*server.server_address)
            headers = {"Origin": origin} if origin else {}
            raw = body if isinstance(body, str) else None
            if body is not None and raw is None:
                raw = json.dumps(body)
            connection.request(method, path, body=raw, headers=headers)
            response = connection.getresponse()
            data = response.read()
            connection.close()
            return response.status, json.loads(data) if data else None, response.headers

        try:
            yield request
        finally:
            server.shutdown()
            server.server_close()


class OpenAIClientErrorTests(unittest.TestCase):
    def test_upstream_body_is_kept_off_the_message(self):
        body = "raw upstream payload with possibly sensitive snippet"
        error = OpenAIClientError(
            "OpenAI API returned status 500.",
            upstream_status=500,
            upstream_body=body,
        )

        self.assertNotIn(body, str(error))
        self.assertEqual(error.upstream_status, 500)
        self.assertEqual(error.upstream_body, body)


class RateLimiterTests(unittest.TestCase):
    def test_disabled_when_max_is_zero(self):
        limiter = RateLimiter(max_requests=0, window_seconds=60.0)

        for _ in range(5):
            self.assertTrue(limiter.allow("1.2.3.4"))
        self.assertFalse(limiter.enabled)

    def test_blocks_after_budget_in_window(self):
        limiter = RateLimiter(max_requests=2, window_seconds=60.0)
        now = 1000.0

        self.assertTrue(limiter.allow("1.2.3.4", now=now))
        self.assertTrue(limiter.allow("1.2.3.4", now=now + 1))
        self.assertFalse(limiter.allow("1.2.3.4", now=now + 2))

    def test_separates_clients(self):
        limiter = RateLimiter(max_requests=1, window_seconds=60.0)
        now = 1000.0

        self.assertTrue(limiter.allow("1.2.3.4", now=now))
        self.assertTrue(limiter.allow("5.6.7.8", now=now))
        self.assertFalse(limiter.allow("1.2.3.4", now=now))

    def test_recovers_after_window(self):
        limiter = RateLimiter(max_requests=1, window_seconds=10.0)
        now = 1000.0

        self.assertTrue(limiter.allow("1.2.3.4", now=now))
        self.assertFalse(limiter.allow("1.2.3.4", now=now + 5))
        self.assertTrue(limiter.allow("1.2.3.4", now=now + 11))


if __name__ == "__main__":
    unittest.main()
