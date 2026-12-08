import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_ai_app/screens/quiz_screen.dart';
import 'package:study_ai_app/screens/study_note_screen.dart';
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

  testWidgets('누적 노트의 10문제를 불러와 풀고 식별자와 자기평가를 저장한다', (tester) async {
    final all = List.generate(10, (i) => <String, dynamic>{
      'type': i == 9 ? 'short_answer' : 'multiple_choice',
      'question': '문제 $i', 'answer': '정답',
      'options': i == 9 ? <String>[] : ['정답', '오답'],
      'questionId': 'question-$i', 'concept': '개념 $i',
      'subConcept': '세부 $i', 'difficulty': 'easy',
      'keyPoints': i == 9 ? ['핵심'] : <String>[],
    });
    Future<String> save(List<dynamic> questions, {bool append = false}) => StudyStorage.saveNote(
      noteId: 'note-id', fileName: '자료.pdf', summaryText: '요약', originalText: '본문',
      semesterCode: '2026-1', subjectId: 'os', questions: questions, appendQuestions: append);
    await save(all.take(8).toList());
    await save(all.skip(8).toList(), append: true);
    final note = (await StudyStorage.loadOwnedNotes()).single;
    final loaded = note['questions'] as List;
    expect(loaded, hasLength(10));
    expect(loaded.every((item) => item is Map<String, dynamic>), isTrue);
    expect((await StudyStorage.getRecommendedReviewQuestions(
      semesterCode: '2026-1', subjectId: 'os', limit: 20)), hasLength(10));
    await tester.pumpWidget(const MaterialApp(home: StudyNoteScreen(
      fileName: '자료.pdf', summaryText: '요약', originalText: '본문',
      isFromHistory: true, noteId: 'note-id', noteUserId: 'alice',
      semesterCode: '2026-1', subjectId: 'os')));
    await tester.pumpAndSettle();
    Future<void> tap(String label) async {
      final target = find.text(label);
      await tester.ensureVisible(target);
      await tester.tap(target);
      await tester.pumpAndSettle();
    }
    await tap('문제 풀이 시작');
    expect(find.byType(QuizScreen), findsOneWidget);
    for (var i = 0; i < 10; i++) {
      expect(find.text('문제 $i'), findsOneWidget);
      if (i == 9) {
        await tester.enterText(find.byType(TextField), '내 답안');
      } else {
        await tap(i == 0 ? '오답' : '정답');
      }
      await tap('정답 확인');
      if (i == 9) await tap('오답 · 0점');
      await tap(i == 9 ? '학습 결과 확인' : '다음 문제');
    }
    final result = (await StudyStorage.loadQuizResults()).single;
    final answers = result['answers'] as List;
    expect(answers, hasLength(10));
    expect(answers.first['isCorrect'], false);
    expect(answers[1]['isCorrect'], true);
    expect(answers[9]['selfAssessment'], 'incorrect');
    for (var i = 0; i < 10; i++) {
      expect(answers[i]['questionId'], 'question-$i');
      expect(answers[i]['noteId'], 'note-id');
      expect(answers[i]['concept'], '개념 $i');
      expect(answers[i]['subConcept'], '세부 $i');
      expect(answers[i]['difficulty'], 'easy');
    }
    final weak = (await StudyStorage.getQuestionAnalysis()).where((q) => q['wrongCount'] == 1).toList();
    expect(weak, hasLength(2));
    expect(weak.map((q) => q['type']).toSet(), {'multiple_choice', 'short_answer'});
  });

  testWidgets('문자열 키를 가진 동적 Map도 퀴즈 경계에서 정규화된다', (tester) async {
    final dynamicMap = <dynamic, dynamic>{'type': 'multiple_choice', 'question': '동적 문제',
      'answer': 'A', 'options': ['A', 'B'], 'questionId': 'old-id'};
    await tester.pumpWidget(MaterialApp(home: QuizScreen(questions: [dynamicMap], fileName: '자료.pdf')));
    expect(find.text('동적 문제'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
