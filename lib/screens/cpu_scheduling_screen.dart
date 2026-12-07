import 'dart:async';
import 'package:flutter/material.dart';
import '../models/cpu_scheduling.dart';
import '../models/algorithm_overview.dart';
import '../services/cpu_scheduling_engine.dart';
import '../widgets/process_timeline.dart';
import '../widgets/rr_quantum_comparison.dart';
import '../widgets/algorithm_illustration.dart';

class CpuSchedulingScreen extends StatefulWidget {
  const CpuSchedulingScreen({super.key});
  @override
  State<CpuSchedulingScreen> createState() => _CpuSchedulingScreenState();
}

class _RowInput {
  _RowInput(String id, String arrival, String burst)
      : id = TextEditingController(text: id), arrival = TextEditingController(text: arrival), burst = TextEditingController(text: burst);
  final TextEditingController id, arrival, burst;
  void dispose() { id.dispose(); arrival.dispose(); burst.dispose(); }
}

class _CpuSchedulingScreenState extends State<CpuSchedulingScreen> {
  final _rows = <_RowInput>[_RowInput('P1', '0', '5')];
  final _quantum = TextEditingController(text: '2');
  CpuAlgorithm _algorithm = CpuAlgorithm.fcfs;
  Map<CpuAlgorithm, CpuResult>? _results;
  String? _error;
  Timer? _timer;
  int _index = 0, _speed = 800, _runQuantum = 2;
  CpuResult get _result => _results![_algorithm]!;
  void _stop() { _timer?.cancel(); _timer = null; }
  void _invalidate() { _stop(); setState(() { _results = null; _index = 0; _error = null; }); }
  @override
  void dispose() { _stop(); for (final row in _rows) { row.dispose(); } _quantum.dispose(); super.dispose(); }
  void _replaceRows(List<_RowInput> rows) {
    for (final row in _rows) { row.dispose(); }
    _rows..clear()..addAll(rows);
    _invalidate();
  }
  void _run() {
    _stop();
    try {
      final ids = <String>{};
      final processes = <CpuProcess>[];
      for (final row in _rows) {
        final id = row.id.text.trim();
        final arrival = int.tryParse(row.arrival.text);
        final burst = int.tryParse(row.burst.text);
        if (id.isEmpty || !ids.add(id) || arrival == null || burst == null ||
            !RegExp(r'^\d+$').hasMatch(row.arrival.text) || !RegExp(r'^\d+$').hasMatch(row.burst.text)) {
          throw const FormatException('고유한 ID와 정수 도착·실행 시간을 입력하세요.');
        }
        processes.add(CpuProcess(id, arrival, burst));
      }
      final q = int.tryParse(_quantum.text);
      if (q == null || !RegExp(r'^\d+$').hasMatch(_quantum.text) || q < 1 || q > 100) {
        throw const FormatException('비교에 사용할 타임 퀀텀은 1~100이어야 합니다.');
      }
      final results = {for (final a in CpuAlgorithm.values) a: simulateCpu(a, processes, quantum: q)};
      setState(() { _results = results; _runQuantum = q; _index = 0; _error = null; });
    } on FormatException catch (e) { setState(() { _results = null; _error = e.message; }); }
  }
  void _play() {
    if (_timer != null) { setState(_stop); return; }
    if (_index >= _result.steps.length - 1) return;
    setState(() { _timer = Timer.periodic(Duration(milliseconds: _speed), (_) {
      if (!mounted || _results == null) { _stop(); return; }
      setState(() { _index++; if (_index >= _result.steps.length - 1) _stop(); });
    }); });
  }
  Widget _card(Widget child) => Card(color: Colors.white, elevation: 0, margin: const EdgeInsets.only(bottom: 12),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    child: Padding(padding: const EdgeInsets.all(16), child: child));
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFF9FAFB),
    appBar: AppBar(title: const Text('CPU 스케줄링'), backgroundColor: const Color(0xFF0B1F3B), foregroundColor: Colors.white),
    body: SafeArea(child: ListView(padding: const EdgeInsets.all(16), children: [
      Column(children: [AlgorithmOverviewSection(overview: cpuAlgorithmOverviews[_algorithm]!),
      const SizedBox(height: 12),
      _card(Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Text('시뮬레이션 설정', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        DropdownButtonFormField<CpuAlgorithm>(key: ValueKey(_algorithm), initialValue: _algorithm,
          decoration: const InputDecoration(labelText: '알고리즘'),
          items: [for (final a in CpuAlgorithm.values) DropdownMenuItem(value: a, child: Text(a.name.toUpperCase()))],
          onChanged: (v) { if (v != null) { _algorithm = v; _invalidate(); } }),
        for (var i = 0; i < _rows.length; i++) Padding(padding: const EdgeInsets.only(top: 12), child: Row(children: [
          Expanded(flex: 3, child: TextField(controller: _rows[i].id, onChanged: (_) => _invalidate(), decoration: const InputDecoration(labelText: 'ID'))),
          const SizedBox(width: 8),
          Expanded(flex: 2, child: TextField(controller: _rows[i].arrival, onChanged: (_) => _invalidate(), keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: '도착'))),
          const SizedBox(width: 8),
          Expanded(flex: 2, child: TextField(controller: _rows[i].burst, onChanged: (_) => _invalidate(), keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: '실행'))),
          IconButton(tooltip: '프로세스 삭제', onPressed: _rows.length == 1 ? null : () { final removed = _rows.removeAt(i); _invalidate(); WidgetsBinding.instance.addPostFrameCallback((_) => removed.dispose()); }, icon: const Icon(Icons.delete_outline)),
        ])),
        TextButton.icon(onPressed: _rows.length == 10 ? null : () { _rows.add(_RowInput('P${_rows.length + 1}', '0', '1')); _invalidate(); }, icon: const Icon(Icons.add), label: const Text('프로세스 추가')),
        if (_algorithm == CpuAlgorithm.rr) TextField(controller: _quantum, onChanged: (_) => _invalidate(), keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: '타임 퀀텀 (1~100)')),
        if (_algorithm != CpuAlgorithm.rr) Text('RR 비교 타임 퀀텀: ${_quantum.text} (RR 선택 시 변경)', style: const TextStyle(fontSize: 13)),
        if (_error != null) Text(_error!, style: const TextStyle(color: Colors.red)),
        Wrap(spacing: 8, children: [
          OutlinedButton(onPressed: () { _quantum.text = '2'; _replaceRows([_RowInput('P1','0','5'), _RowInput('P2','1','3'), _RowInput('P3','2','1'), _RowInput('P4','3','2')]); }, child: const Text('예제 입력')),
          OutlinedButton(onPressed: () { _algorithm = CpuAlgorithm.fcfs; _quantum.text = '2'; _replaceRows([_RowInput('', '', '')]); }, child: const Text('초기화')),
          FilledButton(onPressed: _run, child: const Text('시뮬레이션 실행')),
        ]),
      ]))]),
      if (_results != null) ...[_visualization(), if (_algorithm == CpuAlgorithm.rr)
        RrQuantumComparison(processes: _result.metrics.map((m) => m.process).toList()), _comparison()],
    ])));

  Widget _visualization() {
    final result = _result;
    final step = result.steps[_index];
    final ids = result.metrics.map((m) => m.process.id).toList();
    return _card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('간트 차트', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
        for (var i = 0; i < result.steps.length; i++) Column(children: [
          Container(width: 56, height: 48, alignment: Alignment.center,
            decoration: BoxDecoration(color: result.steps[i].running == null ? Colors.grey : processColor(ids, result.steps[i].running!),
              border: Border.all(color: i == _index ? Colors.black : Colors.white, width: i == _index ? 3 : 1)),
            child: Text(result.steps[i].running ?? 'Idle', overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white))),
          Text('${result.steps[i].start}–${result.steps[i].end}', style: const TextStyle(fontSize: 11)),
        ]),
      ])),
      const SizedBox(height: 8),
      const Text('프로세스별 실행 타임라인', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
      ProcessTimeline(result: result, currentTime: step.end),
      const SizedBox(height: 8),
      Text('현재 시간: ${step.end} · 단계 ${_index + 1}/${result.steps.length}'),
      Text.rich(TextSpan(children: [const TextSpan(text: '준비 큐 (단계 시작): '),
        if (step.ready.isEmpty) const TextSpan(text: '없음') else for (final id in step.ready)
          TextSpan(text: '$id  ', style: TextStyle(color: processColor(ids, id), fontWeight: FontWeight.w600))])),
      Text.rich(TextSpan(children: [const TextSpan(text: '남은 실행 시간 (단계 종료): '),
        for (final entry in step.remaining.entries) TextSpan(text: '${entry.key}: ${entry.value}  ',
          style: TextStyle(color: processColor(ids, entry.key), fontWeight: FontWeight.w600))])),
      Text.rich(TextSpan(children: [const TextSpan(text: '완료: '),
        if (step.completed.isEmpty) const TextSpan(text: '없음') else for (final id in step.completed)
          TextSpan(text: '$id  ', style: TextStyle(color: processColor(ids, id), fontWeight: FontWeight.w600))])),
      Text(step.reason),
      Wrap(children: [
        IconButton(tooltip: '처음', onPressed: () { _stop(); setState(() => _index = 0); }, icon: const Icon(Icons.first_page)),
        IconButton(tooltip: '이전', onPressed: _index == 0 ? null : () { _stop(); setState(() => _index--); }, icon: const Icon(Icons.chevron_left)),
        IconButton(tooltip: _timer == null ? '자동 재생' : '일시 정지', onPressed: _play, icon: Icon(_timer == null ? Icons.play_arrow : Icons.pause)),
        IconButton(tooltip: '다음', onPressed: _index == result.steps.length - 1 ? null : () { _stop(); setState(() => _index++); }, icon: const Icon(Icons.chevron_right)),
        IconButton(tooltip: '마지막', onPressed: () { _stop(); setState(() => _index = result.steps.length - 1); }, icon: const Icon(Icons.last_page)),
        DropdownButton<int>(value: _speed, items: const [DropdownMenuItem(value: 1500, child: Text('느리게')), DropdownMenuItem(value: 800, child: Text('보통')), DropdownMenuItem(value: 300, child: Text('빠르게'))], onChanged: (v) { if (v != null) { _stop(); setState(() => _speed = v); } }),
      ]),
      const Text('전체 프로세스 결과', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
      for (final m in result.metrics) Text('${m.process.id} · 최초 ${m.firstStart} · 완료 ${m.completion} · 반환 ${m.turnaround} · 대기 ${m.waiting} · 응답 ${m.response}'),
      Text('평균 반환 ${result.averageTurnaround.toStringAsFixed(2)} · 대기 ${result.averageWaiting.toStringAsFixed(2)} · 응답 ${result.averageResponse.toStringAsFixed(2)}'),
      Text('CPU 이용률 ${(result.utilization * 100).toStringAsFixed(1)}% · 전체 완료 ${result.finish}'),
    ]));
  }
  Widget _comparison() {
    Widget metric(String label, double Function(CpuResult) value) {
      final maximum = _results!.values.map(value).reduce((a, b) => a > b ? a : b);
      final minimum = _results!.values.map(value).reduce((a, b) => a < b ? a : b);
      final winners = _results!.values.where((r) => value(r) == minimum).map((r) => r.algorithm.name.toUpperCase()).join(', ');
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('$label · 최소: $winners'),
        for (final r in _results!.values) ...[Text('${r.algorithm.name.toUpperCase()}: ${value(r).toStringAsFixed(2)}'), LinearProgressIndicator(value: maximum == 0 ? 0 : value(r) / maximum, color: const Color(0xFF2563EB), backgroundColor: const Color(0xFFEAF2FF))],
        const SizedBox(height: 12),
      ]);
    }
    return _card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('알고리즘 비교', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      Text('동일 입력 · RR 타임 퀀텀: $_runQuantum'),
      metric('평균 대기 시간', (r) => r.averageWaiting),
      metric('평균 반환 시간', (r) => r.averageTurnaround),
      metric('평균 응답 시간', (r) => r.averageResponse),
    ]));
  }
}
