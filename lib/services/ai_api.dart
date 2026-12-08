import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'ai_error.dart';
import 'study_auth_session.dart';
import 'study_storage.dart';

class AiApiConfig {
  static const _configured = String.fromEnvironment('API_BASE_URL');
  static const _developmentDefault = 'http://127.0.0.1:8000';

  static Uri baseUrl({String? configured, bool? release}) {
    final isRelease = release ?? kReleaseMode;
    final value = (configured ?? _configured).trim();
    if (isRelease && value.isEmpty) throw const AiLocalException('API_CONFIG_ERROR');
    final url = value.isEmpty ? _developmentDefault : value;
    final uri = Uri.tryParse(url);
    if (uri == null || !uri.hasAuthority || uri.host.isEmpty ||
        uri.userInfo.isNotEmpty || uri.hasQuery || uri.hasFragment ||
        (uri.scheme != 'http' && uri.scheme != 'https') ||
        (isRelease && (uri.scheme != 'https' ||
            uri.host == 'localhost' || uri.host == '127.0.0.1' ||
            uri.host == '10.0.2.2' || uri.host == '::1'))) {
      throw const AiLocalException('API_CONFIG_ERROR');
    }
    return uri;
  }

  static Uri endpoint(Uri base, String path) => base.replace(
    path: '${base.path.replaceAll(RegExp(r'/+$'), '')}/$path',
  );
}

class AiApiClient {
  AiApiClient({User? Function()? currentUser, StudyAuthSession? session, this.baseUrl})
      : _currentUser = currentUser ?? (() => FirebaseAuth.instance.currentUser),
        _session = session ?? StudyStorage.authSession;

  final User? Function() _currentUser;
  final StudyAuthSession _session;
  final Uri? baseUrl;
  static const timeout = Duration(seconds: 240);

  Future<http.Response> summarize(String text, StudyAuthSnapshot snapshot) =>
      _post('summarize', text, snapshot);

  Future<http.Response> generateQuiz(String text, StudyAuthSnapshot snapshot) =>
      _post('generate-quiz', text, snapshot);

  Future<http.Response> explainPractice(
          Map<String, Object?> data, StudyAuthSnapshot snapshot) =>
      _postJson('practice/explain', data, snapshot);

  Future<http.Response> _post(String path, String text, StudyAuthSnapshot snapshot) =>
      _postJson(path, {'text': text.length > 30000 ? text.substring(0, 30000) : text}, snapshot);

  Future<http.Response> _postJson(String path, Map<String, Object?> data, StudyAuthSnapshot snapshot) async {
    final user = _currentUser();
    if (user == null) {
      if (kDebugMode) debugPrint('[AiApi] ID token: failed (no user)');
      throw const AiLocalException('AUTH_MISSING');
    }
    void checkSession() {
      if (!_session.isValid(snapshot) || _currentUser()?.uid != user.uid ||
          snapshot.uid != user.uid) {
        throw const AiLocalException('AUTH_TOKEN_INVALID');
      }
    }

    Future<String> token({bool refresh = false}) async {
      checkSession();
      String? value;
      try {
        value = await user.getIdToken(refresh);
      } catch (_) {
        if (kDebugMode) debugPrint('[AiApi] ID token: failed');
        checkSession();
        throw const AiLocalException('AUTH_TOKEN_INVALID');
      }
      checkSession();
      if (value == null || value.trim().isEmpty) {
        if (kDebugMode) debugPrint('[AiApi] ID token: failed (empty)');
        throw const AiLocalException('AUTH_TOKEN_INVALID');
      }
      if (kDebugMode) debugPrint('[AiApi] ID token: acquired');
      return value;
    }

    if (kReleaseMode && baseUrl != null) {
      throw const AiLocalException('API_CONFIG_ERROR');
    }
    final uri = AiApiConfig.endpoint(baseUrl ?? AiApiConfig.baseUrl(), path);
    if (kDebugMode) debugPrint('[AiApi] URL: $uri');
    final body = jsonEncode(data);
    Future<http.Response> send(String idToken) async {
      checkSession();
      if (kDebugMode) debugPrint('[AiApi] HTTP request: started');
      late http.Response response;
      try {
        response = await http.post(uri,
          headers: {'Content-Type': 'application/json', 'Authorization': 'Bearer $idToken'},
          body: body).timeout(timeout);
      } catch (error) {
        if (kDebugMode) debugPrint('[AiApi] HTTP exception type: ${error.runtimeType}');
        rethrow;
      }
      if (kDebugMode) {
        debugPrint('[AiApi] HTTP status: ${response.statusCode}');
        final code = aiErrorCode(response.body);
        const knownCodes = {
          'AUTH_MISSING', 'AUTH_INVALID_FORMAT', 'AUTH_TOKEN_INVALID',
          'AUTH_TOKEN_EXPIRED', 'AUTH_CONFIG_ERROR', 'AUTH_UNAVAILABLE',
          'USER_RATE_LIMIT', 'AI_TIMEOUT', 'AI_UNAVAILABLE', 'AI_RATE_LIMIT',
          'AI_MODEL_NOT_FOUND', 'AI_AUTH_ERROR', 'AI_EMPTY_RESPONSE',
          'AI_INVALID_RESPONSE', 'AI_CONFIG_ERROR', 'AI_UNKNOWN_ERROR',
        };
        if (response.statusCode != 200) {
          debugPrint('[AiApi] Server error code: ${knownCodes.contains(code) ? code : 'unknown'}');
        }
      }
      checkSession();
      return response;
    }

    var response = await send(await token());
    if (response.statusCode == 401 && aiErrorCode(response.body) == 'AUTH_TOKEN_EXPIRED') {
      response = await send(await token(refresh: true));
    }
    checkSession();
    if (response.statusCode != 200) {
      throw AiHttpException(response.statusCode,
        utf8.decode(response.bodyBytes, allowMalformed: true),
        retryAfter: response.headers['retry-after']);
    }
    return response;
  }
}
