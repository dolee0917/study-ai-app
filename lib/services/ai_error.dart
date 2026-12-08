import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

class AiHttpException implements Exception {
  const AiHttpException(this.statusCode, this.body, {this.retryAfter});
  final int statusCode;
  final String body;
  final String? retryAfter;
}

class AiLocalException implements Exception {
  const AiLocalException(this.code);
  final String code;
}

String? aiErrorCode(String body) {
  try {
    final data = jsonDecode(body);
    return data is Map && data['code'] is String ? data['code'] as String : null;
  } on FormatException {
    return null;
  }
}

const _messages = <String, String>{
  'AUTH_MISSING': '로그인이 필요합니다.',
  'AUTH_INVALID_FORMAT': '인증 정보에 문제가 발생했습니다. 다시 로그인해 주세요.',
  'AUTH_TOKEN_INVALID': '로그인 인증이 만료되었거나 유효하지 않습니다. 다시 로그인해 주세요.',
  'AUTH_TOKEN_EXPIRED': '로그인 인증이 만료되었습니다. 다시 로그인해 주세요.',
  'AUTH_CONFIG_ERROR': '서버 인증 설정에 문제가 발생했습니다.',
  'AUTH_UNAVAILABLE': '현재 인증 서비스를 이용할 수 없습니다. 잠시 후 다시 시도해 주세요.',
  'USER_RATE_LIMIT': 'AI 기능 이용 횟수를 초과했습니다. 잠시 후 다시 시도해 주세요.',
  'API_CONFIG_ERROR': '서버 주소 설정에 문제가 발생했습니다.',
  'AI_TIMEOUT': 'AI 응답 시간이 초과되었습니다. 잠시 후 다시 시도해 주세요.',
  'AI_UNAVAILABLE': '현재 AI 서비스를 이용할 수 없습니다. 잠시 후 다시 시도해 주세요.',
  'AI_RATE_LIMIT': 'AI 서비스의 이용 한도에 도달했습니다. 잠시 후 다시 시도해 주세요.',
  'AI_MODEL_NOT_FOUND': 'AI 서비스 설정에 문제가 발생했습니다.',
  'AI_AUTH_ERROR': 'AI 서비스 연결 설정에 문제가 발생했습니다.',
  'AI_EMPTY_RESPONSE': 'AI가 결과를 생성하지 못했습니다. 다시 시도해주세요.',
  'AI_INVALID_RESPONSE': 'AI가 생성한 결과의 형식이 올바르지 않습니다. 다시 시도해주세요.',
  'AI_CONFIG_ERROR': 'AI 서비스 설정에 문제가 발생했습니다.',
  'AI_UNKNOWN_ERROR': 'AI 결과 생성 중 오류가 발생했습니다. 다시 시도해주세요.',
};

String aiErrorMessage(Object error) {
  if (error is AiLocalException) return _messages[error.code] ?? _messages['AI_UNKNOWN_ERROR']!;
  if (error is TimeoutException) return _messages['AI_TIMEOUT']!;
  if (error is SocketException || error is http.ClientException) {
    return '서버에 연결할 수 없습니다. 연결 상태를 확인해주세요.';
  }
  if (error is FormatException || error is TypeError) return _messages['AI_INVALID_RESPONSE']!;
  if (error is AiHttpException) {
    try {
      final data = jsonDecode(error.body);
      if (data is Map && data['code'] is String && _messages.containsKey(data['code'])) {
        final message = _messages[data['code']]!;
        final seconds = int.tryParse(error.retryAfter ?? '');
        if ((data['code'] == 'USER_RATE_LIMIT' || data['code'] == 'AI_RATE_LIMIT') &&
            seconds != null && seconds > 0) {
          return '$message ($seconds초 후 다시 시도)';
        }
        return message;
      }
    } on FormatException {
      // Unstructured or legacy response: never display its contents.
    }
    if (error.statusCode == 404) return '서버 요청 경로를 찾을 수 없습니다.';
    if (error.statusCode == 429) return _messages['AI_RATE_LIMIT']!;
    if (error.statusCode == 503) return _messages['AI_UNAVAILABLE']!;
    if (error.statusCode == 504) return _messages['AI_TIMEOUT']!;
  }
  return _messages['AI_UNKNOWN_ERROR']!;
}
