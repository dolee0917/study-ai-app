import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/cpu_scheduling.dart';
import '../services/cpu_scheduling_engine.dart';
import 'process_timeline.dart';

class RrQuantumComparison extends StatefulWidget {
  const RrQuantumComparison({super.key, required this.processes, this.onQuantumsChanged});
  final List<CpuProcess> processes;
  final void Function(int?, int?)? onQuantumsChanged;
  @override
  State<RrQuantumComparison> createState() => _RrQuantumComparisonState();
}

class _RrQuantumComparisonState extends State<RrQuantumComparison> {
  final _first = TextEditingController(text: '1');
  final _second = TextEditingController(text: '4');
  final _firstScroll = ScrollController();
  final _secondScroll = ScrollController();
  bool _syncing = false;
  @override
  void initState() {
    super.initState();
    _firstScroll.addListener(_syncFirst);
    _secondScroll.addListener(_syncSecond);
  }
  void _syncFirst() => _sync(_firstScroll, _secondScroll);
  void _syncSecond() => _sync(_secondScroll, _firstScroll);
  void _sync(ScrollController source, ScrollController target) {
    if (_syncing || !source.hasClients || !target.hasClients) return;
    _syncing = true;
    target.jumpTo(source.offset.clamp(target.position.minScrollExtent, target.position.maxScrollExtent));
    _syncing = false;
  }
  @override
  void dispose() { _first.dispose(); _second.dispose(); _firstScroll.dispose(); _secondScroll.dispose(); super.dispose(); }
  int? _parse(String value) {
    if (!RegExp(r'^\d+$').hasMatch(value)) return null;
    final q = int.tryParse(value);
    return q != null && q >= 1 && q <= 100 ? q : null;
  }
  @override
  Widget build(BuildContext context) {
    final q1 = _parse(_first.text), q2 = _parse(_second.text);
    final a = q1 == null ? null : simulateCpu(CpuAlgorithm.rr, widget.processes, quantum: q1);
    final b = q2 == null ? null : simulateCpu(CpuAlgorithm.rr, widget.processes, quantum: q2);
    final total = math.max(a?.finish ?? 0, b?.finish ?? 0);
    Widget field(TextEditingController controller, String label) => Expanded(child: TextField(
      controller: controller, keyboardType: TextInputType.number, onChanged: (_) { setState(() {}); widget.onQuantumsChanged?.call(_parse(_first.text), _parse(_second.text)); },
      decoration: InputDecoration(labelText: label, errorText: _parse(controller.text) == null ? '1~100 정수' : null)));
    Widget result(CpuResult r, int q, ScrollController controller) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('q = $q', style: const TextStyle(fontWeight: FontWeight.bold)),
      ProcessTimeline(result: r, currentTime: r.finish, totalTime: total, controller: controller, autoScroll: false),
      Text('평균 대기 ${r.averageWaiting.toStringAsFixed(2)} · 반환 ${r.averageTurnaround.toStringAsFixed(2)} · 응답 ${r.averageResponse.toStringAsFixed(2)}'),
    ]);
    return Card(color: Colors.white, elevation: 0, margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('RR 타임 퀀텀 비교', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        Row(children: [field(_first, '첫 번째 q'), const SizedBox(width: 12), field(_second, '두 번째 q')]),
        const SizedBox(height: 12),
        if (a != null && q1 != null) result(a, q1, _firstScroll),
        const SizedBox(height: 12),
        if (b != null && q2 != null) result(b, q2, _secondScroll),
      ])));
  }
}
