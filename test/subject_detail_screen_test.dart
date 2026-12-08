import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_ai_app/screens/subject_detail_screen.dart';
import 'package:study_ai_app/screens/study_note_screen.dart';
import 'package:study_ai_app/screens/engineering_practice_screen.dart';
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

  for (final name in ['운영체제', '컴퓨터구조', '알고리즘', '네트워크', '자료구조']) {
    testWidgets('기존 등록 $name 과목에서 같은 과목의 실습 화면으로 이동한다', (tester) async {
      await tester.pumpWidget(MaterialApp(home: SubjectDetailScreen(
        year: 2026, semester: '1학기', subjectId: 'existing-auto-id', subjectName: name,
        uploadBuilder: (_) => const SizedBox())));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '기존 검색');
      tester.testTextInput.hide();
      await tester.pumpAndSettle();
      await tester.tap(find.text('$name 공학 실습'));
      await tester.pumpAndSettle();
      final screen = tester.widget<EngineeringSubjectScreen>(find.byType(EngineeringSubjectScreen));
      expect(screen.subject.name, name);
      expect(find.text('실습 메뉴'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('기존 검색'), findsOneWidget);
      expect(find.text('$name 공학 실습'), findsOneWidget);
      expect(find.text('오답노트'), findsOneWidget);
      expect(find.text('학습 기록'), findsOneWidget);
    });
  }

  for (final name in ['교양 수학', '운영체제 실습', ' 운영체제', '운영체제 ', '시스템프로그래밍']) {
    testWidgets('정확히 일치하지 않는 $name 과목에는 바로가기를 표시하지 않는다', (tester) async {
      await tester.pumpWidget(MaterialApp(home: SubjectDetailScreen(
        year: 2026, semester: '1학기', subjectId: 'custom', subjectName: name,
        uploadBuilder: (_) => const SizedBox())));
      await tester.pumpAndSettle();
      expect(find.textContaining('공학 실습'), findsNothing);
    });
  }

  testWidgets('빈 자료, 검색, 중복 파일과 노트 식별자 전달', (tester) async {
    await tester.pumpWidget(screen());
    await tester.pumpAndSettle();
    expect(find.text('저장된 학습 자료가 없습니다.'), findsOneWidget);
    for (final id in ['one', 'two']) {
      await StudyStorage.saveNote(noteId: id, fileName: 'same.pdf', summaryText: '요약 $id',
        originalText: '원문', subjectId: 'os', semesterCode: '2026-1');
    }
    await tester.tap(find.text('학습 자료 추가'));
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
    expect(tester.getBottomLeft(find.text('학습 자료 추가')).dy, lessThanOrEqualTo(608));
  });

  testWidgets('탭 전환 후 검색 상태를 유지하고 중복 앱바와 필터를 표시하지 않는다', (tester) async {
    await tester.pumpWidget(screen());
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '검색 유지');
    await tester.tap(find.text('오답노트'));
    await tester.pumpAndSettle();
    expect(find.byType(AppBar), findsOneWidget);
    await tester.tap(find.text('학습 기록'));
    await tester.pumpAndSettle();
    expect(find.byType(AppBar), findsOneWidget);
    expect(find.text('학년도'), findsNothing);
    expect(find.text('과목 선택'), findsNothing);
    await tester.tap(find.text('학습 자료'));
    await tester.pumpAndSettle();
    expect(find.text('검색 유지'), findsOneWidget);
  });

  testWidgets('작은 화면과 확대 글자에서 각 탭이 넘치지 않는다', (tester) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    tester.view.padding = FakeViewPadding(bottom: 24);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPadding);
    await tester.pumpWidget(MaterialApp(builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.5)), child: child!),
      home: SubjectDetailScreen(year: 2026, semester: '1학기', subjectId: 'os',
        subjectName: '운영체제', uploadBuilder: (_) => const SizedBox())));
    await tester.pumpAndSettle();
    for (final label in ['오답노트', '학습 기록', '학습 자료']) {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });
}
