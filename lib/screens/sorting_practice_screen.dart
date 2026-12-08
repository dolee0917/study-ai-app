import 'package:flutter/material.dart';
import '../models/sorting_practice.dart';
import '../services/algorithm_input.dart';
import '../services/sorting_engine.dart';
import '../widgets/algorithm_overview_card.dart';
import '../widgets/algorithm_practice_visuals.dart';
import '../widgets/architecture_practice.dart';
import '../widgets/practice_explanation_card.dart';
import '../services/practice_explanation_requests.dart';

class SortingPracticeScreen extends StatefulWidget {
  const SortingPracticeScreen({super.key});
  @override
  State<SortingPracticeScreen> createState() => _SortingPracticeScreenState();
}
class _SortingPracticeScreenState extends State<SortingPracticeScreen> {
  final input = TextEditingController(text: '5, 3, 8, 1, 4');
  SortAlgorithm algorithm = SortAlgorithm.bubble;
  String? error;
  @override
  void dispose() { input.dispose(); super.dispose(); }
  String name(SortAlgorithm a) => switch(a) { SortAlgorithm.bubble => 'Bubble Sort', SortAlgorithm.selection => 'Selection Sort', SortAlgorithm.insertion => 'Insertion Sort' };
  void run() {
    try {
      final values = parseAlgorithmArray(input.text, 20);
      final results = [for (final a in SortAlgorithm.values) simulateSort(values, a)];
      final r = results[algorithm.index];
      setState(() => error = null);
      Navigator.push(context, MaterialPageRoute<void>(builder: (_) => PracticeRunner(title: '정렬 실행', count: r.steps.length,
        stepBuilder: (_, i) { final s = r.steps[i]; return Column(children: [
          archCard([Text('단계 ${i+1} / ${r.steps.length}', style: archTitle), SortBars(step: s),
            const Text('회색 미정렬 · 파랑 비교 · 주황 교환/이동 · 초록 확정'),
            if (s.key != null) Text('보관 중인 key: ${s.key} · 빈칸은 삽입 위치'),
            if (s.sortedPrefix > 0) Text('정렬된 접두 구간: ${s.sortedPrefix}개 (최종 위치 확정과 다름)'),
            Text('현재 배열: ${s.values.map((v) => v?.toString() ?? '빈칸').join(', ')}')]), const SizedBox(height: 16),
          archCard([Text(s.reason), Text('비교 ${s.comparisons} · 교환 ${s.swaps} · 이동 ${s.moves}')]),
        ]); },
        resultBuilder: (_) => Scaffold(backgroundColor: archBg, appBar: archAppBar('정렬 결과'), body: SafeArea(child: ListView(padding: const EdgeInsets.all(16), children: [
          archCard([Text(name(algorithm), style: archTitle), Text('정렬 전: ${r.original.join(', ')}'), Text('정렬 후: ${r.last.values.join(', ')}'),
            Text('비교 ${r.last.comparisons} · 교환 ${r.last.swaps} · 이동 ${r.last.moves}'),
            Text(switch (r.algorithm) { SortAlgorithm.bubble => '시간 복잡도: 최선 O(n), 평균·최악 O(n²)', SortAlgorithm.selection => '시간 복잡도: 최선·평균·최악 O(n²)', SortAlgorithm.insertion => '시간 복잡도: 최선 O(n), 평균·최악 O(n²)' })]), const SizedBox(height: 16),
          archCard([const Text('비교 횟수 비교', style: archTitle), for (final item in results) ...[
            Text('${name(item.algorithm)} · 비교 ${item.last.comparisons} · 교환 ${item.last.swaps} · 이동 ${item.last.moves}'),
            LinearProgressIndicator(value: item.last.comparisons / (results.map((e) => e.last.comparisons).reduce((a,b) => a > b ? a : b) == 0 ? 1 : results.map((e) => e.last.comparisons).reduce((a,b) => a > b ? a : b)), color: archBlue), const SizedBox(height: 12)],
            const Text('교환과 이동 횟수', style: archTitle),
            SingleChildScrollView(scrollDirection: Axis.horizontal, child: DataTable(columns: const [DataColumn(label: Text('알고리즘')), DataColumn(label: Text('교환')), DataColumn(label: Text('이동'))],
              rows: [for (final item in results) DataRow(cells: [DataCell(Text(name(item.algorithm))), DataCell(Text('${item.last.swaps}')), DataCell(Text('${item.last.moves}'))])]))]),
          const SizedBox(height: 16), PracticeExplanationCard(request: sortExplanationRequest(r, results)),
        ]))))));
    } on FormatException catch (e) { setState(() => error = e.message); }
  }
  @override
  Widget build(BuildContext context) => Scaffold(backgroundColor: archBg, appBar: archAppBar('정렬 알고리즘'), body: SafeArea(child: ListView(padding: const EdgeInsets.all(16), children: [
    AlgorithmOverviewCard(name: name(algorithm), fullName: name(algorithm), koreanName: switch(algorithm) { SortAlgorithm.bubble => '버블 정렬', SortAlgorithm.selection => '선택 정렬', SortAlgorithm.insertion => '삽입 정렬' }, category: '오름차순 정렬',
      definition: '배열의 원소를 오름차순으로 정렬합니다.', principle: switch(algorithm) { SortAlgorithm.bubble => '인접 원소를 비교해 교환하고 교환이 없는 순회에서 종료합니다.', SortAlgorithm.selection => '미정렬 구간의 최솟값을 선택합니다.', SortAlgorithm.insertion => 'key를 보관하고 더 큰 원소를 이동한 후 삽입합니다.' },
      advantage: '단계별 비교와 배열 변화를 이해하기 쉽습니다.', limitation: '최악 시간 복잡도 O(n²)입니다.', illustration: const Text('예제: 5, 3 → 3, 5')),
    const SizedBox(height: 16), archCard([const Text('정렬 설정', style: archTitle),
      DropdownButtonFormField<SortAlgorithm>(isExpanded: true, initialValue: algorithm, decoration: archInput('알고리즘'), items: [for (final a in SortAlgorithm.values) DropdownMenuItem(value: a, child: Text(name(a), overflow: TextOverflow.ellipsis))], onChanged: (v) { if (v != null) setState(() => algorithm = v); }),
      const SizedBox(height: 12), TextField(controller: input, decoration: archInput('배열 (-999~999)'), onChanged: (_) => setState(() => error = null)),
      if (error != null) Text(error!, style: const TextStyle(color: Colors.red)),
      Wrap(children: [TextButton(onPressed: () => setState(() { input.text = '5, 3, 8, 1, 4'; error = null; }), child: const Text('예제 불러오기')), TextButton(onPressed: () => setState(() { input.clear(); error = null; }), child: const Text('초기화'))]),
      FilledButton(style: archButton, onPressed: run, child: const Text('시뮬레이션 실행'))]),
  ])));
}
