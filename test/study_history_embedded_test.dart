import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_ai_app/screens/study_history_screen.dart';
import 'package:study_ai_app/services/study_storage.dart';

import 'study_test_support.dart';

void main() {
  final originalUser = StudyStorage.currentUserId;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    StudyStorage.currentUserId = () => 'alice';
    installStudyTestAuth();
  });
  tearDown(() => StudyStorage.currentUserId = originalUser);

  testWidgets('과목 범위의 기록과 정확히 확인 가능한 수치만 표시하고 새로고침한다', (tester) async {
    await StudyStorage.saveQuizResult(fileName: '혼합.pdf', correctCount: 1,
      subjectId: 'os', semesterCode: '2026-1', answers: [
        {'type': 'multiple_choice', 'question': '객관식'},
        {'type': 'short_answer', 'question': '주관식', 'selfAssessment': 'partial'},
      ]);
    await StudyStorage.saveQuizResult(fileName: '다른 과목.pdf', correctCount: 0,
      subjectId: 'other', semesterCode: '2026-1', answers: []);
    final prefs = await SharedPreferences.getInstance();
    final records = jsonDecode(prefs.getString('quiz_results')!) as List;
    records.add({'userId': 'alice', 'fileName': '과거.pdf', 'subjectId': 'os',
      'semesterCode': '2026-1', 'correctCount': 2, 'totalQuestions': 8,
      'answers': [{'type': 'multiple_choice'}], 'createdAt': '2020-01-01'});
    records.add({'userId': 'bob', 'fileName': '다른 사용자.pdf', 'subjectId': 'os', 'semesterCode': '2026-1'});
    await prefs.setString('quiz_results', jsonEncode(records));
    Widget screen(int revision) => MaterialApp(home: Scaffold(body: StudyHistoryScreen(
      embedded: true, initialYear: 2026, initialSemester: '1학기', initialSubjectId: 'os', refreshRevision: revision)));
    await tester.pumpWidget(screen(0));
    await tester.pumpAndSettle();
    expect(find.text('혼합.pdf'), findsOneWidget);
    expect(find.text('객관식 정답: 1 / 1'), findsOneWidget);
    expect(find.text('전체 문제: 2문제'), findsOneWidget);
    expect(find.text('주관식 자기평가: 정답 0 · 오답 1'), findsOneWidget);
    expect(find.text('다른 과목.pdf'), findsNothing);
    expect(find.text('다른 사용자.pdf'), findsNothing);
    await tester.scrollUntilVisible(find.text('과거.pdf'), 200);
    expect(find.text('객관식 정답: 2개'), findsOneWidget);
    await StudyStorage.saveQuizResult(fileName: '새 기록.pdf', correctCount: 0,
      subjectId: 'os', semesterCode: '2026-1', answers: [{'type': 'multiple_choice', 'question': '새 문제'}]);
    await tester.pumpWidget(screen(1));
    await tester.pumpAndSettle();
    expect(find.text('새 기록.pdf'), findsOneWidget);
  });

  testWidgets('손상된 기록은 오류를 표시하고 복구 후 재시도한다', (tester) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('quiz_results', '{invalid');
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: StudyHistoryScreen(
      embedded: true, initialYear: 2026, initialSemester: '1학기', initialSubjectId: 'os'))));
    await tester.pumpAndSettle();
    expect(find.text('학습 기록을 불러오지 못했습니다.'), findsOneWidget);
    await prefs.setString('quiz_results', '[]');
    await tester.tap(find.text('다시 시도'));
    await tester.pumpAndSettle();
    expect(find.text('저장된 학습 기록이 없습니다.'), findsOneWidget);
  });

  testWidgets('요약은 숨기고 재풀이 기록은 표시하며 원본 요약을 보존한다', (tester) async {
    await StudyStorage.saveNote(noteId: 'note', fileName: '자료.pdf', summaryText: '보존할 요약',
      originalText: '원문', subjectId: 'os', semesterCode: '2026-1');
    await StudyStorage.saveRetryResult(question: '재풀이 문제', userAnswer: 'B', correctAnswer: 'A',
      isCorrect: false, subjectId: 'os', semesterCode: '2026-1', fileName: '자료.pdf',
      reviewType: 'recommended_review', questionMetadata: {'type': 'multiple_choice', 'options': ['A', 'B']});
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: StudyHistoryScreen(
      embedded: true, initialYear: 2026, initialSemester: '1학기', initialSubjectId: 'os'))));
    await tester.pumpAndSettle();
    expect(find.textContaining('학습 노트'), findsNothing);
    expect(find.text('자료.pdf'), findsOneWidget);
    await tester.tap(find.text('자료.pdf'));
    await tester.pumpAndSettle();
    expect(find.text('재풀이 문제'), findsOneWidget);
    expect((await StudyStorage.loadOwnedNotes()).single['summaryText'], '보존할 요약');
  });
}
