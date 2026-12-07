import 'dart:async';
import 'package:flutter/material.dart';
import '../models/page_replacement.dart';
import '../models/algorithm_overview.dart';
import '../services/page_replacement_engine.dart';
import '../widgets/algorithm_illustration.dart';

class PageReplacementScreen extends StatefulWidget {
  const PageReplacementScreen({super.key});
  @override
  State<PageReplacementScreen> createState() => _PageReplacementScreenState();
}

class _PageReplacementScreenState extends State<PageReplacementScreen> {
  final _input = TextEditingController();
  PageAlgorithm _algorithm = PageAlgorithm.fifo;
  int _frameCount = 3, _index = 0, _speed = 800;
  Map<PageAlgorithm, PageResult>? _results;
  Timer? _timer;
  String? _error;
  PageResult get _result => _results![_algorithm]!;

  void _stop() { _timer?.cancel(); _timer = null; }
  void _invalidate() { _stop(); setState(() { _results = null; _index = 0; _error = null; }); }
  @override
  void dispose() { _stop(); _input.dispose(); super.dispose(); }

  void _run() {
    _stop();
    try {
      final refs = parsePageReferences(_input.text);
      final results = {for (final a in PageAlgorithm.values) a: simulatePages(a, refs, _frameCount)};
      setState(() { _results = results; _index = 0; _error = null; });
    } on FormatException catch (e) {
      setState(() { _results = null; _error = e.message; });
    }
  }

  void _play() {
    if (_timer != null) { setState(_stop); return; }
    if (_index >= _result.steps.length - 1) return;
    setState(() {
      _timer = Timer.periodic(Duration(milliseconds: _speed), (_) {
        if (!mounted || _results == null) { _stop(); return; }
        setState(() {
          if (_index < _result.steps.length - 1) _index++;
          if (_index >= _result.steps.length - 1) _stop();
        });
      });
    });
  }

  Widget _card(Widget child) => Card(color: Colors.white, elevation: 0,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    margin: const EdgeInsets.only(bottom: 12), child: Padding(padding: const EdgeInsets.all(16), child: child));

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFF9FAFB),
    appBar: AppBar(title: const Text('페이지 교체 알고리즘'), backgroundColor: const Color(0xFF0B1F3B), foregroundColor: Colors.white),
    body: SafeArea(child: ListView(padding: const EdgeInsets.all(16), children: [
      Column(children: [AlgorithmOverviewSection(overview: pageAlgorithmOverviews[_algorithm]!),
      const SizedBox(height: 12),
      _card(Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const Text('시뮬레이션 설정', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 12),
        DropdownButtonFormField<PageAlgorithm>(key: ValueKey('algorithm-$_algorithm'), initialValue: _algorithm,
          decoration: const InputDecoration(labelText: '알고리즘', border: OutlineInputBorder()),
          items: [for (final a in PageAlgorithm.values) DropdownMenuItem(value: a, child: Text(a.name.toUpperCase()))],
          onChanged: (value) { if (value != null) { _algorithm = value; _invalidate(); } }),
        const SizedBox(height: 12),
        TextField(controller: _input, onChanged: (_) => _invalidate(),
          decoration: InputDecoration(labelText: '페이지 참조열', hintText: '1, 2, 3, 1, 4, 2, 5',
            errorText: _error, border: const OutlineInputBorder())),
        const SizedBox(height: 12),
        DropdownButtonFormField<int>(key: ValueKey('frames-$_frameCount'), initialValue: _frameCount,
          decoration: const InputDecoration(labelText: '프레임 수', border: OutlineInputBorder()),
          items: [for (var i = 1; i <= 10; i++) DropdownMenuItem(value: i, child: Text('$i개'))],
          onChanged: (v) { if (v != null) { _frameCount = v; _invalidate(); } }),
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 8, children: [
          OutlinedButton(onPressed: () { _input.text = '1, 2, 3, 1, 4, 2, 5'; _frameCount = 3; _invalidate(); }, child: const Text('예제 입력')),
          OutlinedButton(onPressed: () { _input.clear(); _frameCount = 3; _algorithm = PageAlgorithm.fifo; _invalidate(); }, child: const Text('초기화')),
          FilledButton(onPressed: _run, child: const Text('시뮬레이션 실행')),
        ]),
      ]))]),
      if (_results != null) ...[_visualization(), _comparison()],
    ])),
  );

  Widget _visualization() {
    final result = _result;
    final step = result.steps[_index];
    Widget cell(String text, {Color? color, Color? foreground, bool bold = false}) => Container(
      width: 54, height: 38, alignment: Alignment.center,
      decoration: BoxDecoration(color: color, border: Border.all(color: const Color(0xFFE2E8F0))),
      child: Text(text, style: TextStyle(color: foreground, fontWeight: bold ? FontWeight.bold : FontWeight.normal)));
    return _card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('단계 ${_index + 1} / ${result.steps.length}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      SizedBox(height: 300, child: SingleChildScrollView(scrollDirection: Axis.horizontal,
        child: SingleChildScrollView(child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Column(children: [cell('참조'), for (var f = 0; f < _frameCount; f++) cell('F${f + 1}'), cell('결과')]),
          for (var i = 0; i < result.steps.length; i++)
            Column(children: [
              cell('${result.steps[i].page}', color: i == _index ? const Color(0xFFEAF2FF) : null, bold: i == _index),
              for (var f = 0; f < _frameCount; f++)
                cell(result.steps[i].after[f]?.toString() ?? '–',
                  color: result.steps[i].changedFrame == f ? const Color(0xFFEAF2FF) : null,
                  bold: result.steps[i].changedFrame == f),
              cell(result.steps[i].fault ? 'F' : 'H', foreground: result.steps[i].fault ? Colors.red.shade900 : Colors.green.shade900,
                color: result.steps[i].fault ? Colors.red.shade100 : Colors.green.shade100, bold: true),
            ]),
        ])))),
      const SizedBox(height: 8),
      Text(step.reason),
      Text('현재 단계 누적: 부재 ${step.faults}회 · 적중 ${step.hits}회'),
      if (_algorithm == PageAlgorithm.clock) ...[
        Text('참조 비트: ${step.bitsAfter.join(', ')} · 다음 포인터: 프레임 ${step.pointerAfter + 1}'),
        if (step.clockScan.isEmpty) const Text('탐색 없음') else
          for (final scan in step.clockScan)
            Text('프레임 ${scan.frame + 1}: ${scan.bitBefore} → ${scan.bitAfter}, ${scan.selected ? '적재' : '다음 프레임으로 이동'} (포인터 ${scan.nextPointer + 1})'),
      ],
      Wrap(spacing: 4, children: [
        IconButton(tooltip: '처음', onPressed: () { _stop(); setState(() => _index = 0); }, icon: const Icon(Icons.first_page)),
        IconButton(tooltip: '이전', onPressed: _index == 0 ? null : () { _stop(); setState(() => _index--); }, icon: const Icon(Icons.chevron_left)),
        IconButton(tooltip: _timer == null ? '자동 재생' : '일시 정지', onPressed: _play, icon: Icon(_timer == null ? Icons.play_arrow : Icons.pause)),
        IconButton(tooltip: '다음', onPressed: _index == result.steps.length - 1 ? null : () { _stop(); setState(() => _index++); }, icon: const Icon(Icons.chevron_right)),
        IconButton(tooltip: '마지막', onPressed: () { _stop(); setState(() => _index = result.steps.length - 1); }, icon: const Icon(Icons.last_page)),
        DropdownButton<int>(value: _speed, items: const [DropdownMenuItem(value: 1500, child: Text('느리게')),
          DropdownMenuItem(value: 800, child: Text('보통')), DropdownMenuItem(value: 300, child: Text('빠르게'))],
          onChanged: (v) { if (v != null) { _stop(); setState(() => _speed = v); } }),
      ]),
    ]));
  }

  Widget _comparison() {
    final best = _results!.values.map((r) => r.faults).reduce((a, b) => a < b ? a : b);
    final winners = _results!.values.where((r) => r.faults == best).map((r) => r.algorithm.name.toUpperCase()).join(', ');
    return _card(Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('전체 결과 및 알고리즘 비교', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      Text('총 참조 ${_result.steps.length}회 · 최소 부재: $winners'),
      const SizedBox(height: 8),
      for (final result in _results!.values) ...[
        Text('${result.algorithm.name.toUpperCase()} · 부재 ${result.faults}회 · 적중 ${result.hits}회'),
        Text('부재율 ${(result.faultRate * 100).toStringAsFixed(1)}% · 적중률 ${(result.hitRate * 100).toStringAsFixed(1)}%'),
        LinearProgressIndicator(value: result.faultRate, color: const Color(0xFF2563EB), backgroundColor: const Color(0xFFEAF2FF)),
        const SizedBox(height: 12),
      ],
    ]));
  }
}
