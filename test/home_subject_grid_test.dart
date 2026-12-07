import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_ai_app/screens/study_home_screen.dart';

void main() {
  testWidgets('과목 카드에 각각의 자료 수를 표시하고 선택한 ID를 전달한다', (tester) async {
    String? selected;
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: HomeSubjectGrid(
      subjects: const {'os': '운영체제', 'math': '수학'},
      counts: const {'os': 2}, onSelect: (id) => selected = id,
    ))));
    expect(find.text('학습 자료 2개'), findsOneWidget);
    expect(find.text('학습 자료 0개'), findsOneWidget);
    await tester.tap(find.text('수학'));
    expect(selected, 'math');
  });

  testWidgets('작은 화면에서 긴 과목명이 두 줄로 제한된다', (tester) async {
    tester.view.physicalSize = const Size(320, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const name = '매우 긴 과목 이름을 가진 전공 및 교양 과목의 학습 자료와 추가 정보';
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: HomeSubjectGrid(
      subjects: const {'long': name}, counts: const {}, onSelect: (_) {},
    ))));
    expect(tester.takeException(), isNull);
    final label = tester.widget<Text>(find.text(name));
    expect(label.maxLines, 2);
    expect(label.overflow, TextOverflow.ellipsis);
  });

  testWidgets('자료와 과목 갱신이 카드에 반영된다', (tester) async {
    Widget grid(Map<String, String> subjects, Map<String, int> counts) =>
        MaterialApp(home: Scaffold(body: HomeSubjectGrid(
          subjects: subjects, counts: counts, onSelect: (_) {},
        )));
    await tester.pumpWidget(grid(const {'one': '원래 과목'}, const {'one': 1}));
    expect(find.text('학습 자료 1개'), findsOneWidget);
    await tester.pumpWidget(grid(const {'one': '변경 과목', 'two': '새 과목'}, const {'one': 2}));
    expect(find.text('원래 과목'), findsNothing);
    expect(find.text('변경 과목'), findsOneWidget);
    expect(find.text('새 과목'), findsOneWidget);
    expect(find.text('학습 자료 2개'), findsOneWidget);
    await tester.pumpWidget(grid(const {'two': '새 과목'}, const {}));
    expect(find.text('변경 과목'), findsNothing);
  });
}
