import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_ai_app/main.dart';
import 'package:study_ai_app/screens/exam_date_utils.dart';
import 'package:study_ai_app/screens/exam_management_screen.dart';
import 'package:study_ai_app/theme/studia_theme.dart';
import 'package:study_ai_app/services/study_storage.dart';
import 'study_test_support.dart';

// ignore: subtype_of_sealed_class
class _Subject implements QueryDocumentSnapshot<Map<String, dynamic>> {
  @override
  String get id => 'os';
  @override
  Map<String, dynamic> data() => {'name': '운영체제'};
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Subjects implements QuerySnapshot<Map<String, dynamic>> {
  @override
  List<QueryDocumentSnapshot<Map<String, dynamic>>> get docs => [_Subject()];
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('D-day 구간의 색상은 기존 날짜 계산을 바꾸지 않는다', () {
    expect(examDDayColor(-1), StudiaColors.textSecondary);
    expect(examDDayColor(0), StudiaColors.error);
    expect(examDDayColor(3), StudiaColors.error);
    expect(examDDayColor(4), StudiaColors.warning);
    expect(examDDayColor(7), StudiaColors.warning);
    expect(examDDayColor(8), StudiaColors.accent);
    expect(examDDayText(0), 'D-Day');
  });

  testWidgets('PDF 선택은 과목 선택 전과 처리 중 비활성화된다', (tester) async {
    var selected = 0;
    Widget panel(VoidCallback? action, bool busy) => MaterialApp(home: Scaffold(
      body: SingleChildScrollView(child: PdfSelectionPanel(onPickFile: action, isPicking: busy))));
    await tester.pumpWidget(panel(null, false));
    expect(tester.widget<OutlinedButton>(find.byType(OutlinedButton)).onPressed, isNull);
    await tester.pumpWidget(panel(() => selected++, false));
    await tester.tap(find.text('파일 찾아보기'));
    expect(selected, 1);
    await tester.pumpWidget(panel(() => selected++, true));
    expect(find.text('PDF 처리 중...'), findsOneWidget);
    expect(tester.widget<OutlinedButton>(find.byType(OutlinedButton)).onPressed, isNull);
  });

  testWidgets('작은 화면과 확대 글자에서 PDF 선택 영역은 스크롤된다', (tester) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.5)), child: child!),
      home: const Scaffold(body: SingleChildScrollView(child: PdfSelectionPanel(onPickFile: null, isPicking: false)))));
    await tester.pumpAndSettle();
    expect(find.text('파일 찾아보기'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('PDF 화면은 전달받은 학기와 과목 및 분석 활성 조건을 유지한다', (tester) async {
    final originalUser = StudyStorage.currentUserId;
    StudyStorage.currentUserId = () => 'alice';
    addTearDown(() => StudyStorage.currentUserId = originalUser);
    SharedPreferences.setMockInitialValues({});
    installStudyTestAuth();
    await tester.pumpWidget(MaterialApp(home: PdfUploadPage(initialYear: 2026,
      initialSemester: '1학기', initialSubjectId: 'os', subjectsStreamOverride: Stream.value(_Subjects()))));
    await tester.pumpAndSettle();
    expect(find.text('2026년'), findsOneWidget);
    expect(find.text('1학기'), findsOneWidget);
    expect(find.text('운영체제'), findsOneWidget);
    expect(tester.widget<OutlinedButton>(find.widgetWithText(OutlinedButton, '파일 찾아보기')).onPressed, isNotNull);
    var analysis = find.widgetWithText(ElevatedButton, 'AI 요약하기');
    expect(tester.widget<ElevatedButton>(analysis).onPressed, isNull);
    final dynamic state = tester.state(find.byType(PdfUploadPage));
    state.setState(() { state.selectedFileName = '자료.pdf'; state.extractedText = '분석할 학습 자료 텍스트입니다.'; });
    await tester.pumpAndSettle();
    expect(find.text('선택한 파일: 자료.pdf'), findsOneWidget);
    analysis = find.widgetWithText(ElevatedButton, 'AI 요약하기');
    expect(tester.widget<ElevatedButton>(analysis).onPressed, isNotNull);
  });

  testWidgets('작은 화면에서 시험 지표와 추천 복습 버튼을 확인한다', (tester) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.5)), child: child!),
      home: Scaffold(body: SingleChildScrollView(child: Padding(padding: const EdgeInsets.all(16),
        child: ExamReviewSummary(weakStats: Future.value({'remainingWeakCount': 2, 'resolutionRate': 50.0}),
          availableCount: Future.value(2), daysUntilExam: 3, onStart: (_) async {}))))));
    await tester.pumpAndSettle();
    expect(tester.widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator)).value, 0.5);
    expect(find.text('추천 복습 시작'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
