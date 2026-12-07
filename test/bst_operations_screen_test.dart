import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_ai_app/models/data_structure_practice.dart';
import 'package:study_ai_app/screens/data_structure_screen.dart';
import 'package:study_ai_app/services/bst_practice_engine.dart';
import 'package:study_ai_app/widgets/data_structure_visuals.dart';

void main() {
  final cases = <String, List<int>>{
    '삽입': [20, 30, 40, 50, 60, 65, 70, 80],
    '삭제': [20, 30, 40, 60, 70, 80],
    '탐색': [20, 30, 40, 50, 60, 70, 80],
    '전위 순회': [50, 30, 20, 40, 70, 60, 80],
    '중위 순회': [20, 30, 40, 50, 60, 70, 80],
    '후위 순회': [20, 40, 30, 60, 80, 70, 50],
  };
  for (final entry in cases.entries) {
    testWidgets('BST ${entry.key} 화면에서 선택하고 실행', (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(const MaterialApp(home: DataStructureScreen(kind: StructureKind.bst)));
      await tester.ensureVisible(find.text('기본 예제 불러오기'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('기본 예제 불러오기'));
      await tester.pumpAndSettle();
      expect(find.text('기본 연산'), findsOneWidget);
      expect(find.text('트리 순회'), findsOneWidget);
      await tester.tap(find.widgetWithText(ChoiceChip, entry.key));
      await tester.pumpAndSettle();
      final traversal = entry.key.endsWith('순회');
      expect(find.byType(TextField), traversal ? findsNothing : findsOneWidget);
      if (!traversal) {
        await tester.enterText(find.byType(TextField), entry.key == '삽입' ? '65' : entry.key == '삭제' ? '50' : '40');
      }
      await tester.ensureVisible(find.text('연산 실행'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('연산 실행'));
      await tester.pumpAndSettle();
      final nextFinder = find.byWidgetPredicate((w) => w is IconButton && w.tooltip == '다음 단계');
      var next = tester.widget<IconButton>(nextFinder);
      var count = 0;
      while (next.onPressed != null && count++ < 100) {
        await tester.tap(nextFinder);
        await tester.pump();
        next = tester.widget<IconButton>(nextFinder);
      }
      expect(count, lessThan(100));
      await tester.ensureVisible(find.text('현재 자료구조'));
      await tester.pumpAndSettle();
      final visual = tester.widget<StructureVisual>(find.byType(StructureVisual).first);
      if (traversal) {
        expect(visual.visited, entry.value);
        expect(find.textContaining('순회 완료:'), findsWidgets);
      } else {
        expect(traverseTree((visual.state as TreeState).root, '중위 순회'), entry.value);
      }
      expect(tester.takeException(), isNull);
    });
  }
}
