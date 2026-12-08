import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_ai_app/theme/studia_theme.dart';
import 'package:study_ai_app/widgets/studia_components.dart';

void main() {
  testWidgets('공통 테마의 버튼, 입력 및 상태 컴포넌트', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(theme: buildStudiaTheme(), home: MediaQuery(
      data: const MediaQueryData(size: Size(320, 700), textScaler: TextScaler.linear(1.3)),
      child: Scaffold(body: SingleChildScrollView(child: StudiaCard(child: Column(children: [
        const StudiaSectionTitle('제목'),
        FilledButton(onPressed: () {}, child: const Text('실행')),
        const FilledButton(onPressed: null, child: Text('비활성')),
        const TextField(decoration: InputDecoration(labelText: '입력')),
        const TextField(decoration: InputDecoration(labelText: '오류', errorText: '확인')),
        const StudiaEmpty(message: '자료 없음'),
        const StudiaError(message: '오류'),
        const StudiaProgress(value: .5, label: '진행'),
      ])))))));
    final theme = Theme.of(tester.element(find.text('제목')));
    expect(theme.colorScheme.primary, StudiaColors.primary);
    expect(theme.scaffoldBackgroundColor, StudiaColors.background);
    final style = theme.filledButtonTheme.style!;
    expect(style.backgroundColor!.resolve({}), StudiaColors.primary);
    expect(style.backgroundColor!.resolve({WidgetState.disabled}), StudiaColors.disabledBg);
    expect((theme.inputDecorationTheme.focusedBorder! as OutlineInputBorder).borderSide.color, StudiaColors.accent);
    expect((theme.inputDecorationTheme.errorBorder! as OutlineInputBorder).borderSide.color, StudiaColors.error);
    await tester.tap(find.byType(TextField).first);
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
