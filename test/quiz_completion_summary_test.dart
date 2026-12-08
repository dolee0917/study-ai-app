import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_ai_app/screens/quiz_screen.dart';
import 'package:study_ai_app/screens/study_note_screen.dart';
import 'package:study_ai_app/services/study_storage.dart';
import 'study_test_support.dart';

void main() {
  test('문항 유형별 집계에서 기존 부분 정답을 오답으로 계산한다', () {
    for (final count in [5, 9]) {
      final summary = QuizResultSummary([
        for (var i = 0; i < count; i++) {'type': 'multiple_choice', 'isCorrect': i < 3},
        {'type': 'short_answer', 'selfAssessment': 'correct'},
        {'type': 'short_answer', 'selfAssessment': 'partial'},
        {'type': 'short_answer', 'selfAssessment': 'incorrect'},
        {'type': 'short_answer'},
      ]);
      expect(summary.multipleTotal, count);
      expect(summary.multipleCorrect, 3);
      expect(summary.multipleAccuracy, closeTo(300 / count, 0.001));
      expect([summary.shortTotal, summary.shortCorrect, summary.shortIncorrect], [4, 1, 2]);
      expect([summary.shortAssessed, summary.shortUnassessed], [3, 1]);
    }
    final empty = QuizResultSummary([]);
    expect(empty.multipleAccuracy, 0);
    expect([empty.multipleTotal, empty.shortTotal], [0, 0]);
  });

  testWidgets('저장 완료 후 기록으로 이동하고 뒤로 가도 완료된 퀴즈가 나타나지 않는다', (tester) async {
    final originalUser = StudyStorage.currentUserId;
    SharedPreferences.setMockInitialValues({});
    StudyStorage.currentUserId = () => 'alice';
    installStudyTestAuth();
    addTearDown(() => StudyStorage.currentUserId = originalUser);
    await StudyStorage.saveNote(noteId: 'note', fileName: '자료.pdf', summaryText: '요약',
      originalText: '본문', subjectId: 'os', semesterCode: '2026-1', questions: [
        {'type': 'multiple_choice', 'question': '질문', 'answer': 'A', 'options': ['A', 'B'], 'questionId': 'q'},
      ]);
    await tester.pumpWidget(MaterialApp(home: Builder(builder: (context) => Scaffold(
      body: TextButton(onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) =>
        StudyNoteScreen(fileName: '자료.pdf', summaryText: '요약', originalText: '본문',
          isFromHistory: true, noteId: 'note', noteUserId: 'alice', semesterCode: '2026-1', subjectId: 'os',
          historyScreenBuilder: (_) => Scaffold(appBar: AppBar(title: const Text('기록 화면')),
            body: FutureBuilder(future: StudyStorage.loadQuizResults(), builder: (_, snapshot) =>
              Text('저장 기록 ${snapshot.data?.length ?? 0}개')))))), child: const Text('노트 열기'))))));
    Future<void> tap(String label) async {
      await tester.ensureVisible(find.text(label));
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }
    await tap('노트 열기');
    await tap('문제 풀이 시작');
    await tap('A');
    await tap('정답 확인');
    await tap('학습 결과 확인');
    expect(find.text('정답 1 / 1문제'), findsOneWidget);
    expect(find.text('정답률 100.0%'), findsOneWidget);
    expect(find.text('완전 정답 0 / 0문제'), findsOneWidget);
    await tap('학습 기록 확인');
    expect(find.text('기록 화면'), findsOneWidget);
    expect(find.text('저장 기록 1개'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(QuizScreen), findsNothing);
    expect(find.text('노트 열기'), findsOneWidget);
  });
}
