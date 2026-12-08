import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/number_conversion.dart';
import '../services/number_conversion_engine.dart';
import '../widgets/algorithm_overview_card.dart';
import '../widgets/architecture_practice.dart';
import '../widgets/practice_explanation_card.dart';
import '../services/practice_explanation_requests.dart';

class NumberConversionScreen extends StatefulWidget {
  const NumberConversionScreen({super.key});
  @override
  State<NumberConversionScreen> createState() => _NumberConversionScreenState();
}
class _NumberConversionScreenState extends State<NumberConversionScreen> {
  final input = TextEditingController(text: '13');
  int from = 10, to = 2;
  String? error;
  @override
  void dispose() { input.dispose(); super.dispose(); }
  void run() {
    try {
      final result = convertNumber(input.text.trim(), from, to);
      setState(() => error = null);
      Navigator.push(context, MaterialPageRoute<void>(builder: (_) => _NumberRunner(result: result)));
    } on FormatException catch (e) { setState(() => error = e.message); }
  }
  @override
  Widget build(BuildContext context) => Scaffold(backgroundColor: archBg, appBar: archAppBar('진법 변환'), body: SafeArea(child: ListView(padding: const EdgeInsets.all(16), children: [
    const AlgorithmOverviewCard(name: '진법 변환', fullName: 'Number System Conversion', koreanName: '진법 변환', category: '컴퓨터 데이터 표현',
      definition: '동일한 수를 서로 다른 기수의 수 체계로 표현하는 과정입니다.', principle: '자릿값과 기수에 따라 계산하고 반복 나눗셈의 나머지를 이용합니다.',
      advantage: '같은 값을 여러 수 체계에서 표현할 수 있습니다.', limitation: '이 실습은 32비트 이하의 음이 아닌 정수만 다룹니다.',
      illustration: Text('예제: 13₁₀ → 1101₂')),
    const SizedBox(height: 16),
    archCard([const Text('변환 설정', style: archTitle), const SizedBox(height: 12),
      LayoutBuilder(builder: (context, constraints) {
        Widget selector(String label, int value, ValueChanged<int?> change) => DropdownButtonFormField<int>(key: ValueKey('$label-$value'), initialValue: value, decoration: archInput(label),
          items: [for (final b in [2,8,10,16]) DropdownMenuItem(value: b, child: Text('$b진수'))], onChanged: change);
        final left = selector('입력 진법', from, (v) => setState(() => from = v ?? from));
        final right = selector('출력 진법', to, (v) => setState(() => to = v ?? to));
        return constraints.maxWidth < 280 ? Column(children: [left, const SizedBox(height: 12), right]) : Row(children: [Expanded(child: left), const SizedBox(width: 12), Expanded(child: right)]);
      }),
      const SizedBox(height: 12), TextField(controller: input, decoration: archInput('입력 숫자'), onChanged: (_) => setState(() => error = null)),
      if (error != null) Text(error!, style: const TextStyle(color: Color(0xFFB91C1C))),
      Wrap(spacing: 8, children: [TextButton(onPressed: () => setState(() { input.text = '13'; from = 10; to = 2; error = null; }), child: const Text('예제 불러오기')),
        TextButton(onPressed: () => setState(() { input.clear(); from = 10; to = 2; error = null; }), child: const Text('초기화'))]),
      FilledButton(style: archButton, onPressed: run, child: const Text('변환 과정 확인')),
    ]),
  ])));
}
class _NumberRunner extends StatelessWidget {
  const _NumberRunner({required this.result});
  final NumberConversion result;
  @override
  Widget build(BuildContext context) {
    final same = result.inputBase == result.outputBase;
    final places = same || result.inputBase == 10 ? 0 : result.places.length;
    final divisions = same || result.outputBase == 10 ? 0 : result.divisions.length;
    final count = places + divisions;
    return PracticeRunner(title: '변환 과정', count: count == 0 ? 1 : count,
      stepBuilder: (context, index) => archCard([
        Text('단계 ${index + 1} / ${count == 0 ? 1 : count}', style: archTitle), const SizedBox(height: 12),
        if (same) const Text('입력과 출력 진법이 같아 변환이 필요하지 않습니다.')
        else if (count == 0) Text('10진수 값: ${result.value}')
        else ...[
          if (places > 0) ...[const Text('자릿값 전개', style: archTitle),
            for (var i = 0; i < places && i <= index; i++)
              Container(width: double.infinity, padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: i == index ? const Color(0xFFEAF2FF) : Colors.white,
                  border: Border.all(color: i == index ? archBlue : archBorder)),
                child: Text('${result.places[i].digit} × ${result.inputBase}^${result.places[i].power} = ${result.places[i].product} · 누적 ${result.places[i].sum}'))],
          if (divisions > 0 && index >= places) ...[const SizedBox(height: 12), const Text('반복 나눗셈', style: archTitle),
            const Row(children: [Expanded(flex: 3, child: Text('계산식')), Expanded(child: Text('몫')), Expanded(child: Text('나머지'))]),
            for (var i = 0; i < divisions && i <= index - places; i++)
              Container(width: double.infinity, padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: i == index - places ? const Color(0xFFEAF2FF) : Colors.white,
                  border: Border.all(color: i == index - places ? archBlue : archBorder)),
                child: Row(children: [Expanded(flex: 3, child: Text('${result.divisions[i].value} ÷ ${result.outputBase}')),
                  Expanded(child: Text('${result.divisions[i].quotient}')), Expanded(child: Text(result.divisions[i].remainder.toRadixString(16).toUpperCase()))])),
            const Text('↑ 나머지를 아래에서 위로 읽습니다.')],
        ],
      ]),
      resultBuilder: (_) => Scaffold(backgroundColor: archBg, appBar: archAppBar('변환 결과'), body: SafeArea(child: ListView(padding: const EdgeInsets.all(16), children: [
        for (final entry in {2:'BIN', 8:'OCT', 10:'DEC', 16:'HEX'}.entries) ...[
          archCard([Text(entry.value, style: archTitle), SelectableText(result.inBase(entry.key)),
            TextButton.icon(onPressed: () => Clipboard.setData(ClipboardData(text: result.inBase(entry.key))), icon: const Icon(Icons.copy), label: const Text('복사'))]), const SizedBox(height: 16)],
        PracticeExplanationCard(request: numberExplanationRequest(result)),
      ]))));
  }
}
