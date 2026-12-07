import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_ai_app/models/engineering_practice.dart';
import 'package:study_ai_app/screens/engineering_practice_screen.dart';
import 'package:study_ai_app/screens/subnetting_screen.dart';
import 'package:study_ai_app/screens/crc_simulation_screen.dart';
import 'package:study_ai_app/screens/routing_simulation_screen.dart';

void main() {
  testWidgets('네트워크 메뉴에서 설정, 실행, 결과에 진입한다', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    for (final entry in <(String, Type, String, String)>[
      ('서브넷 계산', SubnettingScreen, '계산 과정 확인', '서브넷 결과'),
      ('CRC 오류 검출', CrcSimulationScreen, '계산 과정 확인', 'CRC 수신 오류 검출'),
      ('라우팅 알고리즘', RoutingSimulationScreen, '시뮬레이션 실행', '라우팅 결과'),
    ]) {
      await tester.pumpWidget(MaterialApp(key: ValueKey(entry.$1), home: EngineeringSubjectScreen(subject: engineeringSubjects[3])));
      await tester.pumpAndSettle();
      await tester.tap(find.text(entry.$1));
      await tester.pumpAndSettle();
      expect(find.byType(entry.$2), findsOneWidget);
      await tester.scrollUntilVisible(find.text(entry.$3), 300, scrollable: find.byType(Scrollable).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text(entry.$3));
      await tester.pumpAndSettle();
      expect(find.text('결과 확인'), findsOneWidget);
      await tester.tap(find.text('결과 확인'));
      await tester.pumpAndSettle();
      expect(find.text(entry.$4), findsOneWidget);
      if (entry.$1 == 'CRC 오류 검출') {
        expect(find.textContaining('검출된 오류 없음'), findsOneWidget);
        await tester.tap(find.byKey(const ValueKey('receive-bit-0')));
        await tester.pump();
        expect(find.textContaining('전송 오류 검출'), findsOneWidget);
      }
      if (entry.$1 == '라우팅 알고리즘') expect(find.textContaining('A → B → C → D'), findsOneWidget);
      expect(tester.takeException(), isNull, reason: entry.$1);
    }
  });
  testWidgets('CRC 자동 재생 중 뒤로가면 타이머를 정리한다', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(home: MediaQuery(data: MediaQueryData(textScaler: TextScaler.linear(1.5)), child: CrcSimulationScreen())));
    await tester.scrollUntilVisible(find.text('계산 과정 확인'), 300, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('계산 과정 확인'));
    await tester.pumpAndSettle();
    expect(find.text('단계 1 / 10'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('재생'));
    await tester.pump(const Duration(milliseconds: 900));
    expect(find.text('단계 2 / 10'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 2));
    expect(tester.takeException(), isNull);
  });
  testWidgets('거리 벡터 모드에서 예제 경로와 수렴을 표시한다', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: RoutingSimulationScreen()));
    await tester.scrollUntilVisible(find.text('라우터 수'), 250, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Link State').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Link State').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Distance Vector').last);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('시뮬레이션 실행'), 250, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('시뮬레이션 실행'));
    await tester.pumpAndSettle();
    expect(find.text('거리 벡터 라운드 0'), findsOneWidget);
    await tester.tap(find.text('결과 확인'));
    await tester.pumpAndSettle();
    expect(find.textContaining('A → B → C → D'), findsOneWidget);
    expect(find.textContaining('라운드에서 수렴'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
