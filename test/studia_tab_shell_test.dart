import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_ai_app/screens/studia_tab_shell.dart';

void main() {
  testWidgets('다섯 탭 전환 시 상태를 유지하고 하위 화면에서는 바를 숨긴다', (tester) async {
    Widget page(int index) => Scaffold(body: Column(children: [
      Text('화면 $index'),
      if (index == 0) ...[
        const TextField(),
        Builder(builder: (context) => TextButton(onPressed: () => Navigator.push(context,
          MaterialPageRoute<void>(builder: (_) => const Scaffold(body: Text('상세 화면')))),
          child: const Text('상세 열기'))),
      ],
    ]));
    await tester.pumpWidget(MaterialApp(home: StudiaTabShell(
      pages: List.generate(5, (index) => (_) => page(index)))));
    await tester.enterText(find.byType(TextField), '상태 보존');
    for (final label in ['학습', '공학 실습', '분석', '내 정보', '홈']) {
      await tester.tap(find.text(label));
      await tester.pump();
      final i = ['홈', '학습', '공학 실습', '분석', '내 정보'].indexOf(label);
      expect(find.text('화면 $i'), findsOneWidget);
    }
    expect(find.text('상태 보존'), findsOneWidget);
    await tester.tap(find.text('상세 열기'));
    await tester.pumpAndSettle();
    expect(find.text('상세 화면'), findsOneWidget);
    expect(find.text('공학 실습'), findsNothing);
  });

  testWidgets('시스템 하단 안전 영역을 확보한다', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.view.padding = FakeViewPadding(bottom: 30);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPadding);
    await tester.pumpWidget(MaterialApp(home: StudiaTabShell(
      pages: List.generate(5, (_) => (_) => const SizedBox()))));
    expect(tester.getBottomLeft(find.text('홈')).dy, lessThanOrEqualTo(610));
    expect(tester.takeException(), isNull);
  });
}
