import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_ai_app/screens/recommended_review_screen.dart';
import 'package:study_ai_app/services/study_storage.dart';

import 'study_test_support.dart';

void main() {
  final originalUser = StudyStorage.currentUserId;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    StudyStorage.currentUserId = () => 'test-user';
    installStudyTestAuth();
  });
  tearDown(() => StudyStorage.currentUserId = originalUser);

  Map<String, dynamic> short(String question, {String difficulty = 'easy'}) => {
    'type': 'short_answer', 'question': question, 'answer': '모범',
    'difficulty': difficulty, 'keyPoints': ['핵심'], 'explanation': '설명',
  };
  Future<void> seed(List<Map<String, dynamic>> questions) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('study_notes', jsonEncode([{
      'id': 'note', 'userId': 'test-user', 'fileName': 'book',
      'semesterCode': '2026-1', 'subjectId': 'math', 'questions': questions,
    }]));
  }

  test('미평가 주관식부터 추천하고 난이도 적용 뒤 중복을 제거한다', () async {
    await seed([short('미평가'), short('미평가'), short('오답'), short('정답'),
      short('다른 난이도', difficulty: 'hard')]);
    await StudyStorage.saveQuizResult(fileName: 'book', semesterCode: '2026-1', subjectId: 'math',
      correctCount: 1, answers: [
        {...short('미평가'), 'correctAnswer': '모범', 'selfAssessment': null},
        {...short('오답'), 'correctAnswer': '모범', 'selfAssessment': 'incorrect'},
        {...short('정답'), 'correctAnswer': '모범', 'selfAssessment': 'correct'},
      ]);
    final questions = await StudyStorage.getRecommendedReviewQuestions(
      semesterCode: '2026-1', subjectId: 'math', limit: 10, difficulty: 'easy');
    expect(questions.map((q) => q['question']), ['미평가', '오답', '정답']);
    expect(await StudyStorage.getRecommendedReviewQuestionCount(
      semesterCode: '2026-1', subjectId: 'math', difficulty: 'hard'), 1);
  });

  testWidgets('주관식 제출 후 자기평가를 수정해 저장하고 결과와 성취도에 반영한다', (tester) async {
    await seed([short('서술 문제')]);
    await tester.pumpWidget(const MaterialApp(home: RecommendedReviewScreen(
      semesterCode: '2026-1', subjectId: 'math', count: 1)));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '내 답');
    await tester.pump();
    await tester.tap(find.text('답안 제출'));
    await tester.pumpAndSettle();
    expect(find.text('모범 답안'), findsOneWidget);
    expect(find.text('핵심 정답 요소'), findsOneWidget);
    expect(find.text('문제 해설'), findsOneWidget);
    final button = find.widgetWithText(ElevatedButton, '결과 확인');
    expect(tester.widget<ElevatedButton>(button).onPressed, isNull);
    await tester.ensureVisible(find.text('정답 · 1점'));
    await tester.tap(find.text('정답 · 1점'));
    await tester.pump();
    await tester.tap(find.text('오답 · 0점'));
    await tester.pump();
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.text('주관식 자기평가: 정답 0 / 1개'), findsOneWidget);
    final retry = (await StudyStorage.loadQuizRetryResults()).single;
    expect(retry['reviewType'], 'recommended_review');
    expect(retry['selfAssessment'], 'incorrect');
    expect((await StudyStorage.getIntegratedAchievementStats())['wrongCount'], 1);
    expect((await StudyStorage.getQuestionAnalysis()).single['status'], '복습 필요');
  });
}
