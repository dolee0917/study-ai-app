import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_ai_app/screens/recommended_review_screen.dart';
import 'package:study_ai_app/services/study_storage.dart';

import 'study_test_support.dart';

void main() {
  final original = StudyStorage.currentUserId;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    StudyStorage.currentUserId = () => 'alice';
    installStudyTestAuth();
  });
  tearDown(() => StudyStorage.currentUserId = original);
  Map<String, dynamic> q(String id, bool correct) => {'type': 'multiple_choice',
    'question': 'Q', 'questionId': id, 'noteId': 'n', 'correctAnswer': 'A',
    'options': ['A', 'B'], 'isCorrect': correct};
  Future<void> save(List<Map<String, dynamic>> answers) => StudyStorage.saveQuizResult(
    fileName: 'book', subjectId: 'math', semesterCode: '2026-1', answers: answers, correctCount: 0);

  test('identical content with separate IDs has independent streaks', () async {
    await save([q('a', false), q('b', false)]);
    await save([q('a', true)]);
    await save([q('a', true)]);
    expect(await StudyStorage.getQuestionLearningStatus(question: 'Q', fileName: 'book',
      subjectId: 'math', semesterCode: '2026-1'), '판정 보류');
    expect(await StudyStorage.getConsecutiveCorrectCount(question: 'Q', fileName: 'book',
      subjectId: 'math', semesterCode: '2026-1', questionId: 'a', noteId: 'n'), 2);
    final results = await StudyStorage.getQuestionAnalysis();
    expect(results, hasLength(2));
    expect(results.singleWhere((r) => r['questionId'] == 'a')['status'], '해제');
    expect(results.singleWhere((r) => r['questionId'] == 'b')['status'], '복습 필요');
  });

  test('ambiguous legacy attempts cannot change either streak and raw data stays intact', () async {
    await save([q('a', false), q('b', false)]);
    final prefs = await SharedPreferences.getInstance();
    final raw = jsonEncode([for (final correct in [true, false]) {
      'userId': 'alice', 'question': 'Q', 'fileName': 'book', 'subjectId': 'math',
      'semesterCode': '2026-1', 'isCorrect': correct, 'correctAnswer': 'A'}]);
    await prefs.setString('quiz_retry_results', raw);
    final results = await StudyStorage.getQuestionAnalysis();
    expect(results, hasLength(2));
    expect(results.every((r) => r['wrongCount'] == 1 && r['consecutiveCorrect'] == 0), isTrue);
    expect(prefs.getString('quiz_retry_results'), raw);
    expect((await StudyStorage.getMultipleChoiceStats())['totalCount'], 4);
  });

  test('standalone incomplete legacy attempts are held and do not change aggregate accuracy', () async {
    await save([{'type': 'multiple_choice', 'question': 'legacy', 'isCorrect': false}]);
    expect(await StudyStorage.getQuestionAnalysis(), isEmpty);
    expect((await StudyStorage.getMultipleChoiceStats())['wrongCount'], 1);
  });

  test('conflicting metadata for an ID holds all its attempts', () async {
    await save([q('a', false)]);
    await save([{...q('a', true), 'correctAnswer': 'B'}]);
    expect(await StudyStorage.getQuestionAnalysis(), isEmpty);
    expect((await StudyStorage.getMultipleChoiceStats())['totalCount'], 2);
  });

  test('difficulty filters before selecting the highest priority representative', () async {
    final first = {...q('a', false), 'answer': 'A', 'difficulty': 'easy'};
    final second = {...q('b', false), 'answer': 'A', 'difficulty': 'hard'};
    await StudyStorage.saveNote(noteId: 'n', fileName: 'book', subjectId: 'math',
      semesterCode: '2026-1', summaryText: 's', originalText: 't', questions: [first, second]);
    await save([q('a', false)]);
    await save([q('a', true)]);
    await save([q('a', true)]);
    Future<List<Map<String, dynamic>>> recommend([String? difficulty]) =>
        StudyStorage.getRecommendedReviewQuestions(semesterCode: '2026-1', subjectId: 'math',
          limit: 10, difficulty: difficulty);
    expect((await recommend()).single['questionId'], 'b');
    expect((await recommend('easy')).single['questionId'], 'a');
    expect((await recommend('hard')).single['questionId'], 'b');
  });

  testWidgets('selected representative ID is saved by recommended retry', (tester) async {
    final first = {...q('a', false), 'answer': 'A', 'difficulty': 'easy'};
    final second = {...q('b', false), 'answer': 'A', 'difficulty': 'hard'};
    await StudyStorage.saveNote(noteId: 'n', fileName: 'book', subjectId: 'math',
      semesterCode: '2026-1', summaryText: 's', originalText: 't', questions: [first, second]);
    await save([q('a', false)]);
    await save([q('a', true)]);
    await save([q('a', true)]);
    await tester.pumpWidget(const MaterialApp(home: RecommendedReviewScreen(
      semesterCode: '2026-1', subjectId: 'math', count: 1)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('B'));
    await tester.pump();
    await tester.ensureVisible(find.text('정답 확인하기'));
    await tester.tap(find.text('정답 확인하기'));
    await tester.pumpAndSettle();
    final prefs = await SharedPreferences.getInstance();
    expect((jsonDecode(prefs.getString('quiz_retry_results')!) as List).single['questionId'], 'b');
    final analysis = await StudyStorage.getQuestionAnalysis();
    expect(analysis.singleWhere((a) => a['questionId'] == 'a')['status'], '해제');
    expect(analysis.singleWhere((a) => a['questionId'] == 'b')['wrongCount'], 1);
  });
}
