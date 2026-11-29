import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_ai_app/services/study_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final originalUser = StudyStorage.currentUserId;
  String? uid;

  Map<String, dynamic> note(String id, String? owner) => {
    'id': id,
    'userId': ?owner,
    'fileName': '$id.pdf',
    'semesterCode': '2026-1',
    'subjectId': 'math',
    'questions': [
      {'type': 'multiple_choice', 'question': id,
       'options': ['A', 'B'], 'answer': 'A'},
    ],
  };

  Map<String, dynamic> result(String question, String? owner) => {
    'userId': ?owner,
    'id': question,
    'fileName': '$question.pdf',
    'semesterCode': '2026-1',
    'subjectId': 'math',
    'answers': [
      {'type': 'multiple_choice', 'question': question,
       'isCorrect': false, 'correctAnswer': 'A'},
    ],
  };

  late String notesRaw;
  late String resultsRaw;

  setUp(() {
    uid = 'alice';
    notesRaw = jsonEncode([note('alice', 'alice'), note('bob', 'bob'), note('legacy', null)]);
    resultsRaw = jsonEncode([result('alice', 'alice'), result('bob', 'bob'), result('legacy', null)]);
    SharedPreferences.setMockInitialValues({
      'study_notes': notesRaw,
      'quiz_results': resultsRaw,
    });
    StudyStorage.currentUserId = () => uid;
  });

  tearDown(() => StudyStorage.currentUserId = originalUser);

  test('notes are restricted to the current UID and empty when logged out', () async {
    expect((await StudyStorage.loadNotes()).map((n) => n['id']), ['alice']);
    uid = 'bob';
    expect((await StudyStorage.loadOwnedNotes()).map((n) => n['id']), ['bob']);
    uid = null;
    expect(await StudyStorage.loadNotes(), isEmpty);
    expect(await StudyStorage.loadOwnedNotes(), isEmpty);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('study_notes'), notesRaw);
  });

  test('foreign and ownerless records do not enter analysis or recommendations', () async {
    expect((await StudyStorage.loadQuizResults()).map((r) => r['id']), ['alice']);
    expect((await StudyStorage.getMultipleChoiceStats())['totalCount'], 1);
    expect((await StudyStorage.getQuestionAnalysis()).map((q) => q['question']), ['alice']);
    final recommended = await StudyStorage.getRecommendedReviewQuestions(
      semesterCode: '2026-1', subjectId: 'math', limit: 10);
    expect(recommended.map((q) => q['question']), ['alice']);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('study_notes'), notesRaw);
    expect(prefs.getString('quiz_results'), resultsRaw);
  });

  test('changing accounts during an asynchronous note lookup rejects its result', () async {
    final pending = StudyStorage.loadNotes();
    uid = 'bob';
    await expectLater(pending, throwsStateError);
    expect((await StudyStorage.loadNotes()).map((n) => n['id']), ['bob']);
  });
}
