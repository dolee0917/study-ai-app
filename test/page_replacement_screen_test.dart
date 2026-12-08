import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_ai_app/models/engineering_practice.dart';
import 'package:study_ai_app/screens/engineering_practice_screen.dart';
import 'package:study_ai_app/screens/page_replacement_screen.dart';

void main() {
  testWidgets('운영체제 메뉴에서 진입하여 입력, 비교, 재생 및 초기화', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(home: EngineeringSubjectScreen(subject: engineeringSubjects.first)));
    await tester.tap(find.text('실습 시작').first);
    await tester.pumpAndSettle();
    expect(find.byType(PageReplacementScreen), findsOneWidget);
    Future<void> tap(String label) async {
      await tester.ensureVisible(find.text(label));
      await tester.pumpAndSettle();
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }
    await tap('시뮬레이션 실행');
    expect(find.text('페이지 참조열을 입력하세요.'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '-1');
    await tap('시뮬레이션 실행');
    expect(find.textContaining('음이 아닌 정수'), findsOneWidget);
    await tap('예제 입력');
    await tap('시뮬레이션 실행');
    expect(find.text('단계 1 / 7'), findsOneWidget);
    expect(find.descendant(of: find.byKey(const ValueKey('page-frame-1-0')), matching: find.text('–')), findsOneWidget);
    expect(find.descendant(of: find.byKey(const ValueKey('page-result-1')), matching: find.text('–')), findsOneWidget);
    expect(find.text('전체 결과 및 알고리즘 비교'), findsNothing);
    await tester.tap(find.text('전체 결과 보기'));
    await tester.pumpAndSettle();
    expect(find.text('전체 시뮬레이션 결과입니다.'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('전체 결과 및 알고리즘 비교'), 300,
      scrollable: find.descendant(of: find.byType(ListView).first, matching: find.byType(Scrollable)).first);
    expect(find.text('전체 결과 및 알고리즘 비교'), findsOneWidget);
    expect(find.textContaining('최소 부재: FIFO, OPT, CLOCK'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byTooltip('다음'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('다음'));
    await tester.pumpAndSettle();
    expect(find.text('단계 2 / 7'), findsOneWidget);
    expect(find.descendant(of: find.byKey(const ValueKey('page-result-1')), matching: find.text('F')), findsOneWidget);
    await tester.tap(find.byTooltip('이전'));
    await tester.pumpAndSettle();
    expect(find.text('단계 1 / 7'), findsOneWidget);
    await tester.tap(find.byTooltip('자동 재생'));
    await tester.pump(const Duration(milliseconds: 850));
    expect(find.text('단계 2 / 7'), findsOneWidget);
    await tester.tap(find.byTooltip('일시 정지'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('단계 2 / 7'), findsOneWidget);
    await tester.tap(find.byTooltip('자동 재생'));
    await tester.pump();
    await tester.tap(find.text('전체 결과 보기'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('단계 2 / 7'), findsOneWidget);
    expect(find.byTooltip('자동 재생'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, '1, 2, 3, 1, 4, 2, 5');
    await tester.ensureVisible(find.text('LRU'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('LRU'));
    await tester.pumpAndSettle();
    expect(find.text('단계 2 / 7'), findsNothing);
    await tap('시뮬레이션 실행');
    expect(find.text('단계 1 / 7'), findsOneWidget);
    await tester.tap(find.text('전체 결과 보기'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('다시 실습하기'), 300,
      scrollable: find.descendant(of: find.byType(ListView).first, matching: find.byType(Scrollable)).first);
    await tester.tap(find.text('다시 실습하기'));
    await tester.pumpAndSettle();
    await tap('초기화');
    expect(find.text('전체 결과 및 알고리즘 비교'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(EngineeringSubjectScreen), findsOneWidget);
  });

  testWidgets('작은 화면과 큰 글자에서 재생 및 결과로 이동한다', (tester) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    tester.view.padding = FakeViewPadding(bottom: 24);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPadding);
    await tester.pumpWidget(MaterialApp(builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.5)), child: child!),
      home: const PageReplacementScreen()));
    await tester.ensureVisible(find.text('예제 입력'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('예제 입력'));
    await tester.ensureVisible(find.text('시뮬레이션 실행'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('시뮬레이션 실행'));
    await tester.pumpAndSettle();
    expect(find.text('단계 1 / 7'), findsOneWidget);
    expect(find.text('전체 결과 보기'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('최대 참조 100개와 10개 프레임에서 행 제목이 가로 스크롤에 고정된다', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.5)), child: child!), home: const PageReplacementScreen()));
    await tester.enterText(find.byType(TextField), List.generate(100, (i) => '$i').join(','));
    tester.testTextInput.hide();
    await tester.ensureVisible(find.byType(DropdownButtonFormField<int>));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<int>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('10개').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('시뮬레이션 실행'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('시뮬레이션 실행'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('page-fixed-labels')));
    await tester.pumpAndSettle();
    final before = tester.getTopLeft(find.byKey(const ValueKey('page-fixed-labels'))).dx;
    final firstLabel = find.ancestor(of: find.text('F1'), matching: find.byType(Container)).first;
    expect(tester.getTopLeft(firstLabel).dy, tester.getTopLeft(find.byKey(const ValueKey('page-frame-1-0'))).dy);
    await tester.drag(find.byKey(const ValueKey('page-frame-1-0')), const Offset(-400, 0));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.byKey(const ValueKey('page-fixed-labels'))).dx, before);
    expect(find.descendant(of: find.byKey(const ValueKey('page-result-1')), matching: find.text('–')), findsOneWidget);
    await tester.tap(find.byTooltip('마지막')); await tester.pumpAndSettle();
    expect(find.text('단계 100 / 100'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('전체 결과 보기')); await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.byKey(const ValueKey('result-fixed-labels')), 250,
      scrollable: find.descendant(of: find.byType(ListView).first, matching: find.byType(Scrollable)).first);
    expect(find.byKey(const ValueKey('result-fixed-labels')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
