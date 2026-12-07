import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_ai_app/models/engineering_practice.dart';
import 'package:study_ai_app/screens/engineering_practice_screen.dart';
import 'package:study_ai_app/screens/data_structure_screen.dart';

void main() {
  testWidgets('자료구조 4개 메뉴와 설정·실행·결과 화면', (tester) async {
    tester.view.physicalSize = const Size(320,640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    for (final name in ['스택','큐','연결 리스트','트리']) {
      await tester.pumpWidget(MaterialApp(key: ValueKey(name), home: EngineeringSubjectScreen(subject: engineeringSubjects[4])));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text(name));
      await tester.pumpAndSettle();
      await tester.tap(find.text(name));
      await tester.pumpAndSettle();
      expect(find.byType(DataStructureScreen), findsOneWidget);
      await tester.scrollUntilVisible(find.text('실습 시작'), 250, scrollable: find.byType(Scrollable).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('실습 시작'));
      await tester.pumpAndSettle();
      expect(find.text('현재 자료구조'), findsOneWidget);
      await tester.tap(find.text('결과 확인'));
      await tester.pumpAndSettle();
      expect(find.text('실습 결과'), findsOneWidget);
      expect(tester.takeException(), isNull, reason: name);
    }
  });
  testWidgets('스택 연산 재생 중에는 연산을 막고 이전 단계는 상태를 되돌리지 않는다', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: DataStructureScreen(kind: StructureKind.stack)));
    await tester.scrollUntilVisible(find.text('실습 시작'), 250, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('실습 시작'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, '데이터 (-999~999)'), '10');
    tester.testTextInput.hide();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Push'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Push'));
    await tester.pump();
    final push = tester.widget<OutlinedButton>(find.widgetWithText(OutlinedButton, 'Push'));
    expect(push.onPressed, isNull);
    await tester.tap(find.byTooltip('다음 단계'));
    await tester.pump();
    expect(find.textContaining('TOP -1 → 0'), findsNWidgets(2));
    await tester.tap(find.byTooltip('이전 단계'));
    await tester.pump();
    await tester.tap(find.byTooltip('다음 단계'));
    await tester.pump();
    await tester.tap(find.text('결과 확인'));
    await tester.pumpAndSettle();
    expect(find.textContaining('전체 1 · 성공 1 · 실패 0'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('작은 화면 자동 재생과 화면 종료 시 타이머 정리', (tester) async {
    tester.view.physicalSize = const Size(320,640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(home: MediaQuery(data: MediaQueryData(textScaler: TextScaler.linear(1.4)), child: DataStructureScreen(kind: StructureKind.stack))));
    await tester.scrollUntilVisible(find.text('실습 시작'), 250, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('실습 시작'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Pop'), 200, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pop'));
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('재생'));
    await tester.pump(const Duration(milliseconds: 900));
    expect(find.textContaining('Underflow'), findsWidgets);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 2));
    expect(tester.takeException(), isNull);
  });
}
