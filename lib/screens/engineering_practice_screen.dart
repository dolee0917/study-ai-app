import 'package:flutter/material.dart';
import '../models/engineering_practice.dart';
import 'page_replacement_screen.dart';
import 'cpu_scheduling_screen.dart';
import 'number_conversion_screen.dart';
import 'cache_simulation_screen.dart';
import 'instruction_pipeline_screen.dart';
import 'sorting_practice_screen.dart';
import 'search_practice_screen.dart';
import 'shortest_path_screen.dart';
import 'subnetting_screen.dart';
import 'crc_simulation_screen.dart';
import 'routing_simulation_screen.dart';
import 'data_structure_screen.dart';

const _navy = Color(0xFF0B1F3B);
const _blue = Color(0xFF2563EB);
const _border = Color(0xFFE2E8F0);
const _muted = Color(0xFF64748B);

class EngineeringPracticeScreen extends StatelessWidget {
  const EngineeringPracticeScreen({super.key});

  @override
  Widget build(BuildContext context) => SafeArea(child: LayoutBuilder(
    builder: (context, constraints) => ListView(padding: const EdgeInsets.all(16), children: [
      const Text('공학 실습', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: _navy)),
      const SizedBox(height: 8),
      const Text('과목을 선택해 실습 주제를 확인하세요.', style: TextStyle(color: _muted, fontSize: 13)),
      const SizedBox(height: 20),
      Wrap(spacing: 12, runSpacing: 12, children: [
        for (final subject in engineeringSubjects)
          SizedBox(width: constraints.maxWidth < 320 || MediaQuery.textScalerOf(context).scale(1) > 1.3
            ? constraints.maxWidth - 32 : (constraints.maxWidth - 44) / 2, child: _SubjectCard(subject: subject)),
      ]),
    ]),
  ));
}

class _SubjectCard extends StatelessWidget {
  const _SubjectCard({required this.subject});
  final PracticeSubject subject;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: _border)),
    child: InkWell(borderRadius: BorderRadius.circular(16),
      onTap: () => Navigator.push(context, MaterialPageRoute<void>(
        builder: (_) => EngineeringSubjectScreen(subject: subject))),
      child: ConstrainedBox(constraints: const BoxConstraints(minHeight: 150),
        child: Padding(padding: const EdgeInsets.all(16), child: Column(
          crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(width: 44, height: 44, decoration: BoxDecoration(
              color: const Color(0xFFEAF2FF), borderRadius: BorderRadius.circular(12)),
              child: Icon(subject.icon, color: _blue)),
            const SizedBox(height: 12),
            Text(subject.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Color(0xFF111827))),
            const SizedBox(height: 4),
            Text(subject.description, style: const TextStyle(fontSize: 13, color: _muted)),
            const SizedBox(height: 4),
            Text('실습 ${subject.topics.length}개', style: const TextStyle(fontSize: 13, color: _blue)),
          ]))),
    ),
  );
}

class EngineeringSubjectScreen extends StatelessWidget {
  const EngineeringSubjectScreen({super.key, required this.subject});
  final PracticeSubject subject;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFFF9FAFB),
    appBar: AppBar(title: Text(subject.name), backgroundColor: _navy, foregroundColor: Colors.white),
    body: SafeArea(child: ListView(padding: const EdgeInsets.all(16), children: [
      const Text('실습 메뉴', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: Color(0xFF111827))),
      const SizedBox(height: 12),
      for (final topic in subject.topics)
        if (subject.name == '컴퓨터구조' || subject.name == '알고리즘' || subject.name == '네트워크' || subject.name == '자료구조')
          _ArchitectureTopic(topic: topic)
        else
        Card(color: Colors.white, elevation: 0, margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: _border)),
          child: Padding(padding: const EdgeInsets.all(16), child: Column(
            crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(topic.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Color(0xFF111827))),
              const SizedBox(height: 6),
              Text(topic.purpose, style: const TextStyle(fontSize: 13, color: _muted)),
              if (topic.details != null) ...[const SizedBox(height: 6), Text(topic.details!, style: const TextStyle(fontSize: 13, color: _muted))],
              const SizedBox(height: 8),
              Text(topic.priority || (subject.name == '운영체제' && topic.name == 'CPU 스케줄링') ? '실습 가능' : '준비 중',
                style: const TextStyle(fontSize: 13, color: _blue, fontWeight: FontWeight.w600)),
              if (topic.priority) Align(alignment: Alignment.centerRight,
                child: TextButton.icon(onPressed: () => Navigator.push(context,
                  MaterialPageRoute<void>(builder: (_) => const PageReplacementScreen())),
                  icon: const Icon(Icons.play_arrow), label: const Text('실습 시작'))),
              if (subject.name == '운영체제' && topic.name == 'CPU 스케줄링') Align(alignment: Alignment.centerRight,
                child: TextButton.icon(onPressed: () => Navigator.push(context,
                  MaterialPageRoute<void>(builder: (_) => const CpuSchedulingScreen())),
                  icon: const Icon(Icons.play_arrow), label: const Text('실습 시작'))),
            ]))),
    ])),
  );
}

class _ArchitectureTopic extends StatelessWidget {
  const _ArchitectureTopic({required this.topic});
  final PracticeTopic topic;
  @override
  Widget build(BuildContext context) {
    final (icon, english, description, screen) = switch (topic.name) {
      '진법 변환' => (Icons.calculate_outlined, 'Number System Conversion', '2진수 · 8진수 · 10진수 · 16진수', const NumberConversionScreen()),
      '캐시 메모리' => (Icons.memory_outlined, 'Cache Memory', '직접 사상 · 완전 연관 · 집합 연관', const CacheSimulationScreen()),
      '명령어 파이프라인' => (Icons.account_tree_outlined, 'Instruction Pipeline', '5단계 처리 · 실행 사이클 · 성능 비교', const InstructionPipelineScreen()),
      '정렬 알고리즘' => (Icons.sort, 'Sorting Algorithms', 'Bubble · Selection · Insertion', const SortingPracticeScreen()),
      '탐색 알고리즘' => (Icons.search, 'Searching Algorithms', 'Linear · Binary', const SearchPracticeScreen()),
      '최단 경로' => (Icons.account_tree_outlined, 'Shortest Path', '다익스트라 최단 경로', const ShortestPathScreen()),
      '서브넷 계산' => (Icons.lan_outlined, 'Subnetting', 'IPv4 · CIDR · 호스트 범위', const SubnettingScreen()),
      'CRC 오류 검출' => (Icons.verified_outlined, 'Cyclic Redundancy Check', 'XOR 나눗셈 · 오류 검출', const CrcSimulationScreen()),
      '라우팅 알고리즘' => (Icons.account_tree_outlined, 'Routing Algorithms', 'Link State · Distance Vector', const RoutingSimulationScreen()),
      '스택' => (Icons.layers_outlined, 'Stack', 'LIFO · Push · Pop · Peek', const DataStructureScreen(kind: StructureKind.stack)),
      '큐' => (Icons.view_stream_outlined, 'Queue', '선형 큐 · 원형 큐', const DataStructureScreen(kind: StructureKind.queue)),
      '연결 리스트' => (Icons.link, 'Singly Linked List', '노드 · 연결 · 순차 접근', const DataStructureScreen(kind: StructureKind.linkedList)),
      _ => (Icons.account_tree_outlined, 'Binary Search Tree', '삽입 · 삭제 · 탐색 · 순회', const DataStructureScreen(kind: StructureKind.bst)),
    };
    return Card(color: Colors.white, elevation: 0, margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: _border)),
      child: InkWell(borderRadius: BorderRadius.circular(16), onTap: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => screen)),
        child: Padding(padding: const EdgeInsets.all(16), child: Row(children: [
          Container(width: 48, height: 48, decoration: BoxDecoration(color: const Color(0xFFEAF2FF), borderRadius: BorderRadius.circular(12)), child: Icon(icon, color: _blue)),
          const SizedBox(width: 12), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(topic.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: _navy)),
            Text(english, style: const TextStyle(fontSize: 12, color: _muted)),
            Text(description, style: const TextStyle(fontSize: 13, color: _muted)),
          ])), const Icon(Icons.chevron_right, color: _muted),
        ]))));
  }
}
