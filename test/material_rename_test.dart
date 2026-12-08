import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_ai_app/screens/subject_detail_screen.dart';
import 'package:study_ai_app/screens/study_note_screen.dart';
import 'package:study_ai_app/services/study_storage.dart';
import 'study_test_support.dart';

class FailingPreferences implements StudyPreferences {
  bool fail = false;
  @override
  Future<String?> getString(String key) async => (await SharedPreferences.getInstance()).getString(key);
  @override
  Future<bool> setString(String key, String value) async => fail ? false : (await SharedPreferences.getInstance()).setString(key, value);
}

void main() {
  final original = StudyStorage.currentUserId;
  late FailingPreferences preferences;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    StudyStorage.currentUserId = () => 'alice';
    preferences = FailingPreferences();
    installStudyTestAuth(preferences: preferences);
  });
  tearDown(() => StudyStorage.currentUserId = original);

  Future<void> seed() async {
    for (final id in ['a', 'b']) {
      await StudyStorage.saveNote(noteId: id, fileName: 'same.pdf', summaryText: '요약 $id',
        originalText: '원문', semesterCode: '2026-1', subjectId: 'os', questions: [
          {'questionId': 'question-$id', 'type': 'multiple_choice', 'question': '문제 $id',
            'answer': 'A', 'options': ['A', 'B']},
        ]);
    }
    await StudyStorage.saveQuizResult(fileName: 'same.pdf', semesterCode: '2026-1', subjectId: 'os',
      correctCount: 0, answers: [{'questionId': 'question-a', 'noteId': 'a',
        'type': 'multiple_choice', 'question': '문제 a', 'correctAnswer': 'A',
        'options': ['A', 'B'], 'isCorrect': false}]);
  }
  Widget screen() => MaterialApp(home: SubjectDetailScreen(year: 2026, semester: '1학기',
    subjectId: 'os', subjectName: '과목', uploadBuilder: (_) => const SizedBox()));

  test('표시 이름만 변경하며 문제 식별자, 기록, 추천과 통계는 유지한다', () async {
    await seed();
    final before = await StudyStorage.getIntegratedAchievementStats();
    final weak = await StudyStorage.getQuestionAnalysis();
    final recommendations = await StudyStorage.getRecommendedReviewQuestions(semesterCode: '2026-1', subjectId: 'os', limit: 10);
    await StudyStorage.renameNote(noteId: 'a', semesterCode: '2026-1', subjectId: 'os', displayName: '  새 이름  ');
    final notes = await StudyStorage.loadOwnedNotes();
    expect(StudyStorage.noteDisplayName(notes.firstWhere((n) => n['id'] == 'a')), '새 이름');
    expect(StudyStorage.noteDisplayName(notes.firstWhere((n) => n['id'] == 'b')), 'same.pdf');
    expect(notes.firstWhere((n) => n['id'] == 'a')['fileName'], 'same.pdf');
    expect(notes.firstWhere((n) => n['id'] == 'a')['questions'].single['questionId'], 'question-a');
    expect(await StudyStorage.getIntegratedAchievementStats(), before);
    expect(await StudyStorage.getQuestionAnalysis(), weak);
    expect(await StudyStorage.getRecommendedReviewQuestions(semesterCode: '2026-1', subjectId: 'os', limit: 10), recommendations);
    await expectLater(StudyStorage.renameNote(noteId: 'a', semesterCode: '2026-1', subjectId: 'other', displayName: '잘못됨'), throwsStateError);
    await expectLater(StudyStorage.renameNote(noteId: 'a', semesterCode: '2026-1', subjectId: 'os', displayName: '  '), throwsArgumentError);
  });

  testWidgets('빈 이름과 취소 및 저장 실패를 처리하고 성공 시 상세에 반영한다', (tester) async {
    await seed();
    await tester.pumpWidget(screen());
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('자료명 변경').last);
    await tester.pumpAndSettle();
    expect(find.text('same.pdf'), findsNWidgets(3));
    await tester.enterText(find.byType(TextField).last, '   ');
    await tester.tap(find.text('변경'));
    await tester.pump();
    expect(find.byType(AlertDialog), findsOneWidget);
    await tester.tap(find.text('취소'));
    await tester.pumpAndSettle();
    expect(find.text('same.pdf'), findsNWidgets(2));
    preferences.fail = true;
    await tester.tap(find.byTooltip('자료명 변경').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '새 이름');
    await tester.tap(find.text('변경'));
    await tester.pumpAndSettle();
    expect(find.text('자료명을 변경하지 못했습니다. 다시 시도해주세요.'), findsOneWidget);
    expect(find.text('same.pdf'), findsNWidgets(2));
    preferences.fail = false;
    await tester.tap(find.byTooltip('자료명 변경').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, ' 새 이름 ');
    await tester.tap(find.text('변경'));
    await tester.pumpAndSettle();
    expect(find.text('새 이름'), findsOneWidget);
    await tester.tap(find.text('새 이름'));
    await tester.pumpAndSettle();
    expect(tester.widget<StudyNoteScreen>(find.byType(StudyNoteScreen)).fileName, 'same.pdf');
    expect(find.text('새 이름'), findsOneWidget);
  });
}
