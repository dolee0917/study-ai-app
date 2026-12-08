import 'dart:convert';

import '../models/practice_explanation.dart';
import 'ai_api.dart';
import 'study_auth_session.dart';

class PracticeExplanationService {
  PracticeExplanationService({AiApiClient? client}) : _client = client ?? AiApiClient();
  final AiApiClient _client;

  Future<PracticeExplanation> explain(
      Map<String, Object?> request, StudyAuthSnapshot snapshot) async {
    final response = await _client.explainPractice(request, snapshot);
    return PracticeExplanation.fromJson(jsonDecode(utf8.decode(response.bodyBytes)));
  }
}
