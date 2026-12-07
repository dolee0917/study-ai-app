import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_ai_app/screens/subject_detail_screen.dart';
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

  Widget screen() => MaterialApp(home: SubjectDetailScreen(
    year: 2026, semester: '1학기', subjectId: 'os', subjectName: '운영체제',
    uploadBuilder: (_) => Scaffold(appBar: AppBar(), body: const Text('업로드 화면'))));

  testWidgets('빈 자료, 검색, 중복 파일과 노트 식별자 전달', (tester) async {
    await tester.pumpWidget(screen());
    await tester.pumpAndSettle();
    expect(find.text('저장된 학습 자료가 없습니다.'), findsOneWidget);
    for (final id in ['one', 'two']) {
      await StudyStorage.saveNote(noteId: id, fileName: 'same.pdf', summaryText: '요약 $id',
        originalText: '원문', subjectId: 'os', semesterCode: '2026-1');
    }
    await tester.tap(find.text('PDF 업로드'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('학습 자료 2개'), findsOneWidget);
    expect(find.text('same.pdf'), findsNWidgets(2));
    await tester.enterText(find.byType(TextField), '없음');
    await tester.pump();
    expect(find.text('검색 결과가 없습니다.'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'same');
    await tester.pump();
    await tester.tap(find.text('same.pdf').first);
    await tester.pumpAndSettle();
    final note = tester.widget<StudyNoteScreen>(find.byType(StudyNoteScreen));
    expect(note.noteId, 'two');
    expect(note.subjectId, 'os');
    expect(note.semesterCode, '2026-1');
  });

  testWidgets('작은 화면 하단 업로드 버튼은 시스템 안전 영역 위에 있다', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.view.padding = FakeViewPadding(bottom: 32);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPadding);
    await tester.pumpWidget(screen());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(tester.getBottomLeft(find.text('PDF 업로드')).dy, lessThanOrEqualTo(608));
  });
}
