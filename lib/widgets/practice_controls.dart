import 'package:flutter/material.dart';
import '../theme/studia_theme.dart';

class PracticeResultMetrics extends StatelessWidget {
  const PracticeResultMetrics({super.key, required this.items});
  final List<({String label, String value, Color color})> items;
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, constraints) {
    final oneColumn = constraints.maxWidth < 300 || MediaQuery.textScalerOf(context).scale(1) > 1.3;
    final width = oneColumn ? constraints.maxWidth : (constraints.maxWidth - 12) / 2;
    return Wrap(spacing: 12, runSpacing: 12, children: [for (final item in items)
      SizedBox(width: width, child: Container(padding: const EdgeInsets.all(16), decoration: BoxDecoration(
        color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: StudiaColors.border)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(item.label, style: const TextStyle(fontSize: 13, color: StudiaColors.textSecondary)),
          const SizedBox(height: 8),
          Text(item.value, style: TextStyle(fontSize: 30, fontWeight: FontWeight.w700, color: item.color)),
        ]))),
    ]);
  });
}

class PracticeAlgorithmOptions<T> extends StatelessWidget {
  const PracticeAlgorithmOptions({super.key, required this.values, required this.selected, required this.label, required this.onSelected});
  final List<T> values;
  final T selected;
  final String Function(T) label;
  final ValueChanged<T> onSelected;
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, constraints) {
    final columns = constraints.maxWidth < 240 ? 1 : 2;
    final width = (constraints.maxWidth - (columns - 1) * 12) / columns;
    return Wrap(spacing: 12, runSpacing: 12, children: [for (final value in values)
      SizedBox(width: width, child: Material(
        color: value == selected ? StudiaColors.paleBlue : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(
          color: value == selected ? StudiaColors.accent : StudiaColors.border, width: value == selected ? 2 : 1)),
        child: InkWell(borderRadius: BorderRadius.circular(12), onTap: () => onSelected(value),
          child: ConstrainedBox(constraints: const BoxConstraints(minHeight: 52), child: Padding(
            padding: const EdgeInsets.all(12), child: Center(child: Text(label(value), textAlign: TextAlign.center,
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600,
                color: value == selected ? StudiaColors.accent : StudiaColors.textBody))))),
      ))),
    ]);
  });
}

class PracticePlaybackControls extends StatelessWidget {
  const PracticePlaybackControls({super.key, required this.index, required this.length, required this.playing,
    required this.speed, required this.onMove, required this.onPlay, required this.onSpeed, required this.onResults});
  final int index, length, speed;
  final bool playing;
  final ValueChanged<int> onMove;
  final VoidCallback onPlay, onResults;
  final ValueChanged<int> onSpeed;
  @override
  Widget build(BuildContext context) => SafeArea(top: false, child: Container(
    decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: StudiaColors.border))),
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    child: Column(mainAxisSize: MainAxisSize.min, children: [
      Wrap(alignment: WrapAlignment.center, crossAxisAlignment: WrapCrossAlignment.center, children: [
        IconButton(tooltip: '처음', onPressed: index == 0 ? null : () => onMove(0), icon: const Icon(Icons.first_page)),
        IconButton(tooltip: '이전', onPressed: index == 0 ? null : () => onMove(index - 1), icon: const Icon(Icons.chevron_left)),
        IconButton.filled(tooltip: playing ? '일시 정지' : '자동 재생', onPressed: index == length - 1 && !playing ? null : onPlay,
          style: IconButton.styleFrom(backgroundColor: StudiaColors.primary, foregroundColor: Colors.white), icon: Icon(playing ? Icons.pause : Icons.play_arrow)),
        IconButton(tooltip: '다음', onPressed: index == length - 1 ? null : () => onMove(index + 1), icon: const Icon(Icons.chevron_right)),
        IconButton(tooltip: '마지막', onPressed: index == length - 1 ? null : () => onMove(length - 1), icon: const Icon(Icons.last_page)),
        DropdownButton<int>(value: speed, items: const [DropdownMenuItem(value: 1500, child: Text('느리게')),
          DropdownMenuItem(value: 800, child: Text('보통')), DropdownMenuItem(value: 300, child: Text('빠르게'))],
          onChanged: (value) { if (value != null) onSpeed(value); }),
      ]),
      SizedBox(width: double.infinity, child: TextButton(onPressed: onResults, child: const Text('전체 결과 보기'))),
    ]),
  ));
}
