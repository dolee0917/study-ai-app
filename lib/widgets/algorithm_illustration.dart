import 'package:flutter/material.dart';
import '../models/algorithm_overview.dart';
import 'algorithm_overview_card.dart';

/// Static teaching examples; these are independent of user simulation inputs.
class AlgorithmIllustration extends StatelessWidget {
  const AlgorithmIllustration({super.key, required this.overview});
  final AlgorithmOverview overview;

  @override
  Widget build(BuildContext context) {
    final examples = <String, List<String>>{
      'FCFS': ['도착 P1', '도착 P2', '도착 P3', 'CPU P1'],
      'SJF': ['P1 실행 5', 'P2 실행 3', 'P3 실행 1', 'CPU P3'],
      'SRTF': ['P1 남음 4', 'P2 도착 · 남음 2', 'P1 선점', 'CPU P2'],
      'RR': ['준비 큐 P1', 'P2', 'P3', 'P1 실행 q', '큐 뒤로 P1'],
      'FIFO': ['먼저 적재 A', '다음 B', '마지막 C', 'A 교체'],
      'LRU': ['오래전 참조 A', '최근 B', '가장 최근 C', 'A 교체'],
      'OPT': ['프레임 A · B', '미래 참조 A → A', 'B 다시 참조 없음', 'B 교체'],
      'CLOCK': ['포인터 → A · 비트 1', 'A: 1 → 0', '다음 B · 비트 0', 'B 교체 → 포인터 이동'],
    };
    final items = examples[overview.name];
    if (items == null) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('개념 예시 · 실제 시뮬레이션 결과가 아닙니다',
        style: TextStyle(fontSize: 12, color: AlgorithmOverviewCard.bodyColor)),
      const SizedBox(height: 8),
      if (overview.name == 'CLOCK') ...[
        const Text('원형 프레임 · 포인터 → A', style: TextStyle(fontSize: 12, color: AlgorithmOverviewCard.navy)),
        Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
          for (final label in ['A · 1', 'B · 0', 'C · 1'])
            Container(padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white,
                border: Border.all(color: AlgorithmOverviewCard.blue)),
              child: Text(label, style: const TextStyle(fontSize: 12, color: AlgorithmOverviewCard.navy))),
          const Icon(Icons.autorenew, color: AlgorithmOverviewCard.blue, semanticLabel: '원형 프레임 탐색'),
        ]),
        const SizedBox(height: 8),
      ],
      Wrap(spacing: 6, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const Icon(Icons.arrow_forward, size: 16, color: AlgorithmOverviewCard.blue),
          Container(
            constraints: const BoxConstraints(minWidth: 44),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(color: i == items.length - 1 ? AlgorithmOverviewCard.navy : Colors.white,
              borderRadius: BorderRadius.circular(8), border: Border.all(color: AlgorithmOverviewCard.border)),
            child: Text(items[i], style: TextStyle(fontSize: 12,
              color: i == items.length - 1 ? Colors.white : AlgorithmOverviewCard.navy))),
        ],
        if (overview.name == 'CLOCK') const Icon(Icons.autorenew, color: AlgorithmOverviewCard.blue, semanticLabel: '원형 탐색'),
      ]),
    ]);
  }
}

class AlgorithmOverviewSection extends StatelessWidget {
  const AlgorithmOverviewSection({super.key, required this.overview});
  final AlgorithmOverview overview;
  @override
  Widget build(BuildContext context) => AlgorithmOverviewCard(
    name: overview.name, fullName: overview.fullName, koreanName: overview.koreanName,
    category: overview.category, definition: overview.definition, principle: overview.principle,
    advantage: overview.advantage, limitation: overview.limitation,
    illustration: AlgorithmIllustration(overview: overview));
}
