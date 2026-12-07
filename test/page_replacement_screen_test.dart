import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_ai_app/models/engineering_practice.dart';
import 'package:study_ai_app/models/page_replacement.dart';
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
    await tester.scrollUntilVisible(find.text('전체 결과 및 알고리즘 비교'), 300,
      scrollable: find.descendant(of: find.byType(PageReplacementScreen), matching: find.byType(Scrollable)).first);
    await tester.pumpAndSettle();
    expect(find.text('전체 결과 및 알고리즘 비교'), findsOneWidget);
    expect(find.textContaining('최소 부재: FIFO, OPT, CLOCK'), findsOneWidget);
    await tester.ensureVisible(find.byTooltip('다음'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('다음'));
    await tester.pumpAndSettle();
    expect(find.text('단계 2 / 7'), findsOneWidget);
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
    await tester.scrollUntilVisible(find.text('초기화'), -300,
      scrollable: find.descendant(of: find.byType(PageReplacementScreen), matching: find.byType(Scrollable)).first);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byType(DropdownButtonFormField<PageAlgorithm>));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<PageAlgorithm>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('LRU').last);
    await tester.pumpAndSettle();
    expect(find.text('단계 2 / 7'), findsNothing);
    await tap('시뮬레이션 실행');
    expect(find.text('단계 1 / 7'), findsOneWidget);
    await tap('초기화');
    expect(find.text('전체 결과 및 알고리즘 비교'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(EngineeringSubjectScreen), findsOneWidget);
  });
}
