import 'package:flutter/material.dart';
import '../models/search_practice.dart';
import '../services/algorithm_input.dart';
import '../services/search_engine.dart';
import '../widgets/algorithm_overview_card.dart';
import '../widgets/algorithm_practice_visuals.dart';
import '../widgets/architecture_practice.dart';
import '../widgets/practice_explanation_card.dart';
import '../services/practice_explanation_requests.dart';

class SearchPracticeScreen extends StatefulWidget {
  const SearchPracticeScreen({super.key});
  @override
  State<SearchPracticeScreen> createState() => _SearchPracticeScreenState();
}
class _SearchPracticeScreenState extends State<SearchPracticeScreen> {
  final input = TextEditingController(text: '2, 5, 8, 12, 17, 21, 30');
  final target = TextEditingController(text: '17');
  SearchAlgorithm algorithm = SearchAlgorithm.linear;
  String? error;
  @override
  void dispose() { input.dispose(); target.dispose(); super.dispose(); }
  bool sorted(List<int> values) => List.generate(values.length - 1, (i) => values[i] <= values[i+1]).every((v) => v);
  void run() {
    try {
      final values = parseAlgorithmArray(input.text, 30);
      final t = int.tryParse(target.text);
      if (t == null) throw const FormatException('목표값은 -999~999 정수입니다.');
      final r = simulateSearch(values, t, algorithm);
      setState(() => error = null);
      Navigator.push(context, MaterialPageRoute<void>(builder: (_) => PracticeRunner(title: '탐색 실행', count: r.steps.length,
        stepBuilder: (_, i) { final s = r.steps[i]; return Column(children: [
          archCard([Text('단계 ${i+1} / ${r.steps.length}', style: archTitle), SearchArray(result: r, step: s),
            Row(children: [for (final entry in {'Low': s.low, 'Mid': s.mid, 'High': s.high}.entries)
              Expanded(child: Container(margin: const EdgeInsets.all(3), padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: const Color(0xFFEAF2FF), borderRadius: BorderRadius.circular(8)),
                child: Column(children: [Text(entry.key), Text('${entry.value}', style: const TextStyle(fontWeight: FontWeight.bold))])))]),
            Text('${r.values[s.mid]} ${s.relation == 0 ? '=' : s.relation < 0 ? '<' : '>'} ${r.target}'),
            Text(s.relation == 0 ? '목표를 발견했습니다.' : '다음 범위: ${s.nextLow} ~ ${s.nextHigh}'), Text('누적 비교 ${s.comparisons}회')]),
        ]); },
        resultBuilder: (_) => Scaffold(backgroundColor: archBg, appBar: archAppBar('탐색 결과'), body: SafeArea(child: ListView(padding: const EdgeInsets.all(16), children: [
          archCard([Text(r.index >= 0 ? '탐색 성공' : '탐색 실패', style: archTitle), Text('목표 ${r.target} · 인덱스 ${r.index} · 비교 ${r.steps.length}회'),
            Text(algorithm == SearchAlgorithm.linear ? '시간 복잡도 O(n)' : '시간 복잡도 O(log n)'),
            const Text('중복값에서 이진 탐색은 첫 번째 일치 위치를 보장하지 않습니다.')]), const SizedBox(height: 16),
          archCard([const Text('비교 횟수', style: archTitle), if (sorted(values)) ...[
            for (final a in SearchAlgorithm.values) Text('${a == SearchAlgorithm.linear ? '순차' : '이진'}: ${simulateSearch(values, t, a).steps.length}회')
          ] else const Text('배열이 정렬되지 않아 이진 탐색과 비교할 수 없습니다.')]),
          const SizedBox(height: 16), PracticeExplanationCard(request: searchExplanationRequest(r,
            sorted(values) ? [for (final a in SearchAlgorithm.values) simulateSearch(values, t, a)] : [])),
        ]))))));
    } on FormatException catch (e) { setState(() => error = e.message); }
  }
  @override
  Widget build(BuildContext context) => Scaffold(backgroundColor: archBg, appBar: archAppBar('탐색 알고리즘'), body: SafeArea(child: ListView(padding: const EdgeInsets.all(16), children: [
    AlgorithmOverviewCard(name: algorithm == SearchAlgorithm.linear ? 'Linear Search' : 'Binary Search', fullName: algorithm == SearchAlgorithm.linear ? 'Linear Search' : 'Binary Search',
      koreanName: algorithm == SearchAlgorithm.linear ? '순차 탐색' : '이진 탐색', category: '배열 탐색', definition: '배열에서 목표값의 위치를 찾습니다.',
      principle: algorithm == SearchAlgorithm.linear ? '앞에서부터 하나씩 비교하고 첫 일치 위치에서 종료합니다.' : '정렬된 배열의 중앙값을 비교하고 탐색 범위를 반으로 줄입니다.',
      advantage: algorithm == SearchAlgorithm.linear ? '정렬되지 않은 배열에도 적용할 수 있습니다.' : '정렬된 배열에서 비교 횟수를 줄일 수 있습니다.',
      limitation: algorithm == SearchAlgorithm.linear ? '시간 복잡도는 O(n)입니다.' : '오름차순 입력이 필요하며 시간 복잡도는 O(log n)입니다.', illustration: const Text('예제: 2, 5, 8에서 5 찾기')),
    const SizedBox(height: 16), archCard([const Text('탐색 설정', style: archTitle),
      DropdownButtonFormField<SearchAlgorithm>(isExpanded: true, initialValue: algorithm, decoration: archInput('알고리즘'), items: const [DropdownMenuItem(value: SearchAlgorithm.linear, child: Text('Linear Search', overflow: TextOverflow.ellipsis)), DropdownMenuItem(value: SearchAlgorithm.binary, child: Text('Binary Search', overflow: TextOverflow.ellipsis))], onChanged: (v) { if (v != null) setState(() => algorithm = v); }),
      const SizedBox(height: 12), TextField(controller: input, decoration: archInput('배열'), onChanged: (_) => setState(() => error = null)), const SizedBox(height: 12),
      TextField(controller: target, decoration: archInput('목표값'), keyboardType: TextInputType.number, onChanged: (_) => setState(() => error = null)),
      if (error != null) Text(error!, style: const TextStyle(color: Colors.red)),
      Wrap(children: [TextButton(onPressed: () { try { final values = parseAlgorithmArray(input.text, 30)..sort(); setState(() { input.text = values.join(', '); error = null; }); } on FormatException catch (e) { setState(() => error = e.message); } }, child: const Text('배열 정렬')),
        TextButton(onPressed: () => setState(() { input.text = '2, 5, 8, 12, 17, 21, 30'; target.text = '17'; error = null; }), child: const Text('예제 불러오기')),
        TextButton(onPressed: () => setState(() { input.clear(); target.clear(); error = null; }), child: const Text('초기화'))]),
      FilledButton(style: archButton, onPressed: run, child: const Text('시뮬레이션 실행'))]),
  ])));
}
