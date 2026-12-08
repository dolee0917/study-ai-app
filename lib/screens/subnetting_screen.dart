import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/subnetting.dart';
import '../services/subnetting_engine.dart';
import '../widgets/algorithm_overview_card.dart';
import '../widgets/architecture_practice.dart';
import '../widgets/practice_explanation_card.dart';
import '../services/practice_explanation_requests.dart';
import '../widgets/network_bits.dart';

class SubnettingScreen extends StatefulWidget {
  const SubnettingScreen({super.key});
  @override
  State<SubnettingScreen> createState() => _SubnettingScreenState();
}
class _SubnettingScreenState extends State<SubnettingScreen> {
  final address = TextEditingController(text: '192.168.1.100');
  int prefix = 26;
  String? error;
  @override
  void dispose() { address.dispose(); super.dispose(); }
  void run() {
    try {
      final r = calculateSubnet(address.text.trim(), prefix);
      setState(() => error = null);
      Navigator.push(context, MaterialPageRoute<void>(builder: (_) => PracticeRunner(title: '서브넷 계산 과정', count: 6,
        stepBuilder: (_, i) => archCard([Text('단계 ${i+1} / 6', style: archTitle), const SizedBox(height: 12),
          Text(['IPv4 이진수 변환','서브넷 마스크 생성','IP와 마스크 AND','네트워크 주소','호스트 비트','브로드캐스트와 호스트 범위'][i]),
          const SizedBox(height: 12), const Text('IP · 8비트씩 네 옥텟'), NetworkBits(bits: ipv4Bits(r.ip), networkLength: r.prefix, highlightStart: i == 2 ? 0 : null, highlightLength: i == 2 ? 32 : 0),
          if (i >= 1) ...[const Text('Mask'), NetworkBits(bits: ipv4Bits(r.mask), networkLength: r.prefix, highlightStart: i == 2 ? 0 : null, highlightLength: i == 2 ? 32 : 0)],
          if (i >= 2) ...[const Text('AND 결과'), NetworkBits(bits: ipv4Bits(r.network), networkLength: r.prefix, highlightStart: i == 2 ? 0 : null, highlightLength: i == 2 ? 32 : 0)],
          if (i >= 3) Text('네트워크: ${ipv4String(r.network)}'),
          if (i >= 4) Text('호스트 비트 ${32-r.prefix} · 전체 주소 ${r.total}'),
          if (i >= 5) Text(r.broadcast == null ? (r.prefix == 31 ? '/31 점대점 링크: 두 주소 사용 가능, 일반 브로드캐스트 없음' : '/32 단일 호스트 경로, 일반 브로드캐스트 없음') : '브로드캐스트 ${ipv4String(r.broadcast!)} · 호스트 ${ipv4String(r.firstHost!)} ~ ${ipv4String(r.lastHost!)}'),
        ]),
        resultBuilder: (_) => _SubnetResultScreen(result: r))));
    } on FormatException catch (e) { setState(() => error = e.message); }
  }
  @override
  Widget build(BuildContext context) => Scaffold(backgroundColor: archBg, appBar: archAppBar('서브넷 계산'), body: SafeArea(child: ListView(padding: const EdgeInsets.all(16), children: [
    const AlgorithmOverviewCard(name: '서브넷 계산', fullName: 'Subnetting', koreanName: 'IPv4 서브넷', category: '네트워크 주소', definition: 'IPv4 주소와 프리픽스로 네트워크 범위를 계산합니다.', principle: '마스크와 IP를 AND해 네트워크 주소를 구합니다.', advantage: '주소 범위와 호스트 수를 파악할 수 있습니다.', limitation: 'IPv6, VLSM 및 특수 목적 주소의 실제 할당 여부는 판단하지 않습니다.', illustration: Text('예: 192.168.1.100/26')),
    const SizedBox(height: 16), archCard([const Text('서브넷 설정', style: archTitle), const SizedBox(height: 12),
      TextField(controller: address, decoration: archInput('IPv4 주소')), const SizedBox(height: 12),
      DropdownButtonFormField<int>(key: ValueKey(prefix), initialValue: prefix, isExpanded: true, decoration: archInput('CIDR 프리픽스'), items: [for (var i = 0; i <= 32; i++) DropdownMenuItem(value: i, child: Text('/$i'))], onChanged: (v) { if (v != null) setState(() => prefix = v); }),
      Text('마스크 미리보기: ${ipv4String(calculateSubnet('0.0.0.0', prefix).mask)}'),
      if (error != null) Text(error!, style: const TextStyle(color: Colors.red)),
      Wrap(children: [TextButton(onPressed: () => setState(() { address.text = '192.168.1.100'; prefix = 26; error = null; }), child: const Text('예제 불러오기')),
        TextButton(onPressed: () => setState(() { address.clear(); prefix = 26; error = null; }), child: const Text('초기화'))]),
      FilledButton(style: archButton, onPressed: run, child: const Text('계산 과정 확인'))]),
  ])));
}
class _SubnetResultScreen extends StatelessWidget {
  const _SubnetResultScreen({required this.result});
  final SubnetResult result;
  @override
  Widget build(BuildContext context) {
    Widget row(String label, String value) => ListTile(contentPadding: EdgeInsets.zero, title: Text(label), subtitle: SelectableText(value), trailing: IconButton(tooltip: '$label 복사', onPressed: () => Clipboard.setData(ClipboardData(text: value)), icon: const Icon(Icons.copy)));
    return Scaffold(backgroundColor: archBg, appBar: archAppBar('서브넷 결과'), body: SafeArea(child: ListView(padding: const EdgeInsets.all(16), children: [
      archCard([row('IP', '${ipv4String(result.ip)}/${result.prefix}'), row('마스크', ipv4String(result.mask)), row('네트워크', ipv4String(result.network)),
        row('브로드캐스트', result.broadcast == null ? '없음' : ipv4String(result.broadcast!)), row('첫 호스트', ipv4String(result.firstHost!)), row('마지막 호스트', ipv4String(result.lastHost!)),
        Row(children: [Expanded(child: Text('전체 주소\n${result.total}')), Expanded(child: Text('사용 가능 호스트\n${result.hosts}'))]),
        Text(result.prefix == 31 ? '/31은 점대점 링크 모델을 적용합니다.' : result.prefix == 32 ? '/32는 단일 호스트 경로입니다.' : '일반적인 계산 모델이며 실제 할당 가능 여부는 별도입니다.')]),
      const SizedBox(height: 16), PracticeExplanationCard(request: subnetExplanationRequest(result)),
    ])));
  }
}
