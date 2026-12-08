import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_ai_app/screens/review_selection_screen.dart';
import 'package:study_ai_app/theme/studia_theme.dart';

void main() {
  testWidgets('복습 선택 카드가 320 너비와 확대 글자에서도 표시된다', (tester) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(theme: buildStudiaTheme(),
      builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.5)), child: child!),
      home: const ReviewSelectionScreen()));
    expect(find.text('맞춤 복습'), findsOneWidget);
    expect(find.text('취약 문제 집중 복습'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
