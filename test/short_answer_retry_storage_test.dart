import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_ai_app/models/self_assessment.dart';
import 'package:study_ai_app/services/question_identity.dart';
import 'package:study_ai_app/services/study_storage.dart';

import 'study_test_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final original = StudyStorage.currentUserId;
  late String? uid;
  setUp(() {
    uid = 'alice';
    StudyStorage.currentUserId = () => uid;
    SharedPreferences.setMockInitialValues({});
    installStudyTestAuth();
  });
  tearDown(() => StudyStorage.currentUserId = original);

  Future<void> save(String id, SelfAssessment assessment) => StudyStorage.saveRetryResult(
    question: 'Q', userAnswer: 'U', correctAnswer: 'A', isCorrect: null,
    selfAssessment: assessment, subjectId: 'math', semesterCode: '2026-1', fileName: 'book',
    questionMetadata: {'questionId': id, 'noteId': 'note', 'type': 'short_answer',
      'keyPoints': ['key'], 'explanation': 'explanation'});

  test('SharedPreferences JSON reload keeps assessment, identity and account separation', () async {
    await save('a', SelfAssessment.partial);
    await save('b', SelfAssessment.incorrect);
    uid = 'bob';
    await save('a', SelfAssessment.correct);
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('quiz_retry_results')!;
    expect((jsonDecode(raw) as List), hasLength(3));
    expect((await StudyStorage.loadQuizRetryResults()).single['selfAssessment'], 'correct');
    uid = 'alice';
    await StudyStorage.resetForTesting();
    SharedPreferences.setMockInitialValues({'quiz_retry_results': raw});
    installStudyTestAuth();
    final snapshot = await StudyStorage.questionIdentitySnapshot();
    expect(snapshot.attempts, hasLength(2));
    final a = snapshot.attempts.singleWhere((r) => r['questionId'] == 'a');
    final b = snapshot.attempts.singleWhere((r) => r['questionId'] == 'b');
    expect(snapshot.index.resolve(a).status, IdentityStatus.resolved);
    expect(snapshot.index.resolve(a).key, isNot(snapshot.index.resolve(b).key));
    expect(a['selfAssessment'], 'incorrect');
    expect(SelfAssessment.parse(a['selfAssessment']), SelfAssessment.incorrect);
    expect(SelfAssessment.parse(b['selfAssessment']), SelfAssessment.incorrect);
    expect(a['isCorrect'], isNull);
    expect((await StudyStorage.getMultipleChoiceStats())['totalCount'], 0);
    expect((await SharedPreferences.getInstance()).getString('quiz_retry_results'), raw);
  });
}
