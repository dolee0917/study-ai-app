import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:study_ai_app/services/ai_api.dart';
import 'package:study_ai_app/services/ai_error.dart';
import 'package:study_ai_app/services/study_auth_session.dart';

class _User implements User {
  _User(this.uid);
  @override
  final String uid;
  final refreshes = <bool>[];
  bool failToken = false;
  @override
  Future<String?> getIdToken([bool forceRefresh = false]) async {
    refreshes.add(forceRefresh);
    if (failToken) throw StateError('private token failure');
    return forceRefresh ? 'refreshed' : 'initial';
  }
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _User? user;
  late StreamController<User?> events;
  late StudyAuthSession session;
  late StudyAuthSnapshot snapshot;

  setUp(() {
    user = _User('alice');
    events = StreamController<User?>.broadcast(sync: true);
    session = StudyAuthSession(() => user?.uid, events.stream);
    snapshot = session.capture();
  });
  tearDown(() async {
    session.dispose();
    await events.close();
  });

  AiApiClient client() => AiApiClient(
    currentUser: () => user, session: session, baseUrl: Uri.parse('https://example.test/base/'));

  test('development and release URLs validate and join paths', () {
    expect(AiApiConfig.baseUrl(configured: '', release: false).toString(), 'http://127.0.0.1:8000');
    final base = AiApiConfig.baseUrl(configured: 'https://example.test/api///', release: true);
    expect(AiApiConfig.endpoint(base, 'summarize').toString(), 'https://example.test/api/summarize');
    for (final invalid in ['', 'http://example.test', 'https://localhost',
      'https://example.test?query=1', 'https://user@example.test', 'not a url']) {
      expect(() => AiApiConfig.baseUrl(configured: invalid, release: true),
        throwsA(isA<AiLocalException>()));
    }
  });

  test('both endpoints send bearer token and JSON to the configured server', () async {
    final requests = <http.Request>[];
    await http.runWithClient(() async {
      await client().summarize('input text', snapshot);
      await client().generateQuiz('input text', snapshot);
    }, () => MockClient((request) async {
      requests.add(request);
      return http.Response('{}', 200);
    }));
    expect(requests.map((r) => r.url.path), ['/base/summarize', '/base/generate-quiz']);
    for (final request in requests) {
      expect(request.headers['authorization'], 'Bearer initial');
      expect(request.headers['content-type'], 'application/json');
      expect(jsonDecode(request.body), {'text': 'input text'});
    }
  });

  test('practice explanation sends structured data with the existing authentication', () async {
    const payload = <String, Object?>{'practiceType': 'search', 'inputs': {'target': 1}};
    await http.runWithClient(() async {
      await client().explainPractice(payload, snapshot);
    }, () => MockClient((request) async {
      expect(request.url.path, '/base/practice/explain');
      expect(request.headers['authorization'], 'Bearer initial');
      expect(jsonDecode(request.body), payload);
      return http.Response('{}', 200);
    }));
  });

  test('missing user or failed token never sends a request', () async {
    var calls = 0;
    await http.runWithClient(() async {
      user = null;
      await expectLater(client().summarize('text', snapshot), throwsA(isA<AiLocalException>()));
      user = _User('alice')..failToken = true;
      await expectLater(client().generateQuiz('text', snapshot), throwsA(isA<AiLocalException>()));
    }, () => MockClient((_) async { calls++; return http.Response('{}', 200); }));
    expect(calls, 0);
  });

  test('expired token refreshes exactly once', () async {
    final headers = <String?>[];
    await http.runWithClient(() async {
      await expectLater(client().summarize('text', snapshot), throwsA(isA<AiHttpException>()));
    }, () => MockClient((request) async {
      headers.add(request.headers['authorization']);
      return http.Response('{"code":"AUTH_TOKEN_EXPIRED"}', 401);
    }));
    expect(headers, ['Bearer initial', 'Bearer refreshed']);
    expect(user!.refreshes, [false, true]);
  });

  test('expired token retries once with a refreshed token and returns success', () async {
    var calls = 0;
    await http.runWithClient(() async {
      final response = await client().generateQuiz('text', snapshot);
      expect(response.statusCode, 200);
    }, () => MockClient((request) async {
      calls++;
      if (calls == 1) return http.Response('{"code":"AUTH_TOKEN_EXPIRED"}', 401);
      expect(request.headers['authorization'], 'Bearer refreshed');
      return http.Response('{}', 200);
    }));
    expect(calls, 2);
    expect(user!.refreshes, [false, true]);
  });

  test('other authentication errors and rate limits are never retried', () async {
    for (final code in ['AUTH_TOKEN_INVALID', 'USER_RATE_LIMIT', 'AI_RATE_LIMIT']) {
      var calls = 0;
      await http.runWithClient(() async {
        await expectLater(client().generateQuiz('text', snapshot), throwsA(isA<AiHttpException>()));
      }, () => MockClient((_) async {
        calls++;
        return http.Response(jsonEncode({'code': code}), code.startsWith('AUTH') ? 401 : 429);
      }));
      expect(calls, 1);
    }
    expect(aiErrorMessage(const AiHttpException(429, '{"code":"USER_RATE_LIMIT"}', retryAfter: '30')),
      contains('30초'));
    expect(aiErrorMessage(const AiHttpException(429, '{"code":"AI_RATE_LIMIT"}')),
      isNot(aiErrorMessage(const AiHttpException(429, '{"code":"USER_RATE_LIMIT"}'))));
  });

  test('account change during request rejects the response even after return to A', () async {
    final started = Completer<void>();
    final reply = Completer<http.Response>();
    await http.runWithClient(() async {
      final pending = client().summarize('text', snapshot);
      await started.future;
      user = _User('bob');
      events.add(user);
      user = _User('alice');
      events.add(user);
      reply.complete(http.Response('{"summary":"private"}', 200));
      await expectLater(pending, throwsA(isA<AiLocalException>()));
    }, () => MockClient((_) { started.complete(); return reply.future; }));
  });
}
