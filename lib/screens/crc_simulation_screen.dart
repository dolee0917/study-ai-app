import 'package:flutter/material.dart';
import '../models/crc_simulation.dart';
import '../services/crc_simulation_engine.dart';
import '../widgets/algorithm_overview_card.dart';
import '../widgets/architecture_practice.dart';
import '../widgets/practice_explanation_card.dart';
import '../services/practice_explanation_requests.dart';
import '../widgets/network_bits.dart';

class CrcSimulationScreen extends StatefulWidget {
  const CrcSimulationScreen({super.key});
  @override
  State<CrcSimulationScreen> createState() => _CrcSimulationScreenState();
}
class _CrcSimulationScreenState extends State<CrcSimulationScreen> {
  final data = TextEditingController(text: '1101011011'), polynomial = TextEditingController(text: '10011');
  String? error;
  @override
  void dispose() { data.dispose(); polynomial.dispose(); super.dispose(); }
  void run() {
    try {
      final r = generateCrc(data.text, polynomial.text);
      setState(() => error = null);
      Navigator.push(context, MaterialPageRoute<void>(builder: (_) => PracticeRunner(title: 'CRC 계산 과정', count: r.steps.length,
        stepBuilder: (_, i) { final s = r.steps[i]; return archCard([Text('단계 ${i+1} / ${r.steps.length}', style: archTitle),
          Text('원본: ${r.data}'), Text('생성 다항식: ${r.polynomial}'), Text('0 추가: ${r.data}${'0' * (r.polynomial.length-1)}'),
          const SizedBox(height: 12), Text(s.applied ? '선두 비트 1: XOR 실행' : '선두 비트 0: XOR 생략'),
          _CrcDivisionView(step: s, polynomial: r.polynomial),
          if (i == r.steps.length - 1) Text('CRC 나머지: ${r.remainder}'),
        ]); },
        resultBuilder: (_) => _CrcReceiveScreen(result: r))));
    } on FormatException catch (e) { setState(() => error = e.message); }
  }
  @override
  Widget build(BuildContext context) => Scaffold(backgroundColor: archBg, appBar: archAppBar('CRC 오류 검출'), body: SafeArea(child: ListView(padding: const EdgeInsets.all(16), children: [
    const AlgorithmOverviewCard(name: 'CRC', fullName: 'Cyclic Redundancy Check', koreanName: '순환 중복 검사', category: '오류 검출', definition: '비트열을 생성 다항식으로 나눈 나머지를 이용해 전송 오류를 검출합니다.',
      principle: '0을 덧붙인 데이터에 XOR 기반 modulo-2 나눗셈을 수행합니다.', advantage: '많은 전송 오류를 검출할 수 있습니다.', limitation: '모든 오류를 검출하거나 정정하지 않으며 표준 CRC-16/32 구현이 아닙니다.', illustration: Text('예제: 비트 XOR 생성 다항식')),
    const SizedBox(height: 16), archCard([const Text('CRC 설정', style: archTitle), const SizedBox(height: 12),
      TextField(controller: data, decoration: archInput('원본 데이터 (1~32비트)')), const SizedBox(height: 12),
      TextField(controller: polynomial, decoration: archInput('생성 다항식 (2~9비트)')),
      if (error != null) Text(error!, style: const TextStyle(color: Colors.red)),
      Wrap(children: [TextButton(onPressed: () => setState(() { data.text = '1101011011'; polynomial.text = '10011'; error = null; }), child: const Text('예제 불러오기')),
        TextButton(onPressed: () => setState(() { data.clear(); polynomial.clear(); error = null; }), child: const Text('초기화'))]),
      FilledButton(style: archButton, onPressed: run, child: const Text('계산 과정 확인'))]),
  ])));
}
class _CrcDivisionView extends StatefulWidget {
  const _CrcDivisionView({required this.step, required this.polynomial});
  final CrcStep step;
  final String polynomial;
  @override
  State<_CrcDivisionView> createState() => _CrcDivisionViewState();
}
class _CrcDivisionViewState extends State<_CrcDivisionView> {
  final scroll = ScrollController();
  void follow() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted && scroll.hasClients) scroll.jumpTo((widget.step.index * 33.0 - 50).clamp(0.0, scroll.position.maxScrollExtent));
  });
  @override
  void initState() { super.initState(); follow(); }
  @override
  void didUpdateWidget(covariant _CrcDivisionView oldWidget) { super.didUpdateWidget(oldWidget); if (oldWidget.step != widget.step) follow(); }
  @override
  void dispose() { scroll.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    Widget row(String bits, {bool divisor = false}) => Row(children: [for (var i = 0; i < widget.step.before.length; i++)
      Container(width: 30, height: 38, margin: const EdgeInsets.only(right: 3), alignment: Alignment.center,
        decoration: BoxDecoration(color: i >= widget.step.index && i < widget.step.index + widget.polynomial.length ? const Color(0xFFDBEAFE) : const Color(0xFFF1F5F9),
          border: i >= widget.step.index && i < widget.step.index + widget.polynomial.length ? Border.all(color: archBlue, width: 2) : null),
        child: Text(divisor ? (i >= widget.step.index && i < widget.step.index + widget.polynomial.length ? widget.polynomial[i-widget.step.index] : '') : bits[i], style: const TextStyle(fontFamily: 'monospace', fontSize: 16, fontWeight: FontWeight.w600)))]);
    return SingleChildScrollView(controller: scroll, scrollDirection: Axis.horizontal, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      row(widget.step.before), row(widget.step.before, divisor: true), const Text('XOR ─────────────────────'), row(widget.step.after),
    ]));
  }
}
class _CrcReceiveScreen extends StatefulWidget {
  const _CrcReceiveScreen({required this.result});
  final CrcResult result;
  @override
  State<_CrcReceiveScreen> createState() => _CrcReceiveScreenState();
}
class _CrcReceiveScreenState extends State<_CrcReceiveScreen> {
  late String received;
  @override
  void initState() { super.initState(); received = widget.result.codeword; }
  @override
  Widget build(BuildContext context) {
    final remainder = divideCrc(received, widget.result.polynomial).$1;
    final valid = !remainder.contains('1');
    return Scaffold(backgroundColor: archBg, appBar: archAppBar('CRC 수신 오류 검출'), body: SafeArea(child: ListView(padding: const EdgeInsets.all(16), children: [
      archCard([Text('CRC 나머지: ${widget.result.remainder}', style: archTitle), Text('송신 코드워드: ${widget.result.codeword}'), const SizedBox(height: 12),
        const Text('수신 비트를 눌러 변경할 수 있습니다.'), NetworkBits(bits: received, crcStart: widget.result.data.length,
          changed: {for (var i = 0; i < received.length; i++) if (received[i] != widget.result.codeword[i]) i},
          onTap: (i) => setState(() { final chars = received.split(''); chars[i] = chars[i] == '0' ? '1' : '0'; received = chars.join(); })),
        TextButton(onPressed: () => setState(() => received = widget.result.codeword), child: const Text('수신 데이터 초기화')),
        Container(width: double.infinity, padding: const EdgeInsets.all(12), color: valid ? const Color(0xFFDCFCE7) : const Color(0xFFFEE2E2),
          child: Text('${valid ? '검출된 오류 없음' : '전송 오류 검출'} · 나머지 $remainder', style: TextStyle(color: valid ? const Color(0xFF15803D) : const Color(0xFFB91C1C)))),
        const Text('검출된 오류가 없어도 모든 오류가 없음을 보장하지 않습니다.'),
      ]), const SizedBox(height: 16), PracticeExplanationCard(request: crcExplanationRequest(widget.result, received, remainder))
    ])));
  }
}
