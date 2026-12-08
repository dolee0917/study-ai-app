import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_ai_app/models/cache_simulation.dart';
import 'package:study_ai_app/models/cpu_scheduling.dart';
import 'package:study_ai_app/models/data_structure_practice.dart';
import 'package:study_ai_app/models/page_replacement.dart';
import 'package:study_ai_app/models/practice_explanation.dart';
import 'package:study_ai_app/models/search_practice.dart';
import 'package:study_ai_app/models/shortest_path.dart';
import 'package:study_ai_app/models/sorting_practice.dart';
import 'package:study_ai_app/services/bst_practice_engine.dart';
import 'package:study_ai_app/services/cache_simulation_engine.dart';
import 'package:study_ai_app/services/cpu_scheduling_engine.dart';
import 'package:study_ai_app/services/crc_simulation_engine.dart';
import 'package:study_ai_app/services/instruction_pipeline_engine.dart';
import 'package:study_ai_app/services/linked_list_practice_engine.dart';
import 'package:study_ai_app/services/number_conversion_engine.dart';
import 'package:study_ai_app/services/page_replacement_engine.dart';
import 'package:study_ai_app/services/practice_explanation_requests.dart';
import 'package:study_ai_app/services/queue_practice_engine.dart';
import 'package:study_ai_app/services/routing_simulation_engine.dart';
import 'package:study_ai_app/services/search_engine.dart';
import 'package:study_ai_app/services/shortest_path_engine.dart';
import 'package:study_ai_app/services/sorting_engine.dart';
import 'package:study_ai_app/services/stack_practice_engine.dart';
import 'package:study_ai_app/services/study_auth_session.dart';
import 'package:study_ai_app/services/subnetting_engine.dart';
import 'package:study_ai_app/widgets/practice_explanation_card.dart';

void main() {
  test('15개 실습의 요청이 실제 엔진 결과를 보존하고 프로세스 이름을 제외한다', () {
    final page = simulatePages(PageAlgorithm.fifo, [1, 2, 1], 2);
    final cpu = simulateCpu(CpuAlgorithm.fcfs, [const CpuProcess('private-name', 0, 3)]);
    final cache = simulateCache([0, 1, 0], CacheMapping.direct, 2);
    final sort = simulateSort([3, 1, 2], SortAlgorithm.bubble);
    final search = simulateSearch([1, 2, 3], 2, SearchAlgorithm.binary);
    final edges = [const GraphEdge(0, 1, 3)];
    final path = simulateDijkstra(2, edges, 0, 1);
    final dv = simulateDistanceVector(2, edges);
    final crc = generateCrc('1101', '101');
    final stack = createStack(2), queue = createQueue(2, QueueMode.circular);
    final linked = LinkedState([], 0), tree = const TreeState(null, 0);
    final requests = [
      pageExplanationRequest(page, 2, [page]), cpuExplanationRequest(cpu, 2, [cpu]),
      numberExplanationRequest(convertNumber('13', 10, 2)), cacheExplanationRequest(cache, [0, 1, 0], [cache]),
      pipelineExplanationRequest(simulatePipeline(3, 1)), sortExplanationRequest(sort, [sort]),
      searchExplanationRequest(search), pathExplanationRequest(path), subnetExplanationRequest(calculateSubnet('192.168.1.1', 31)),
      crcExplanationRequest(crc, crc.codeword, divideCrc(crc.codeword, crc.polynomial).$1),
      routingExplanationRequest(path, dv, false, [0, 1]),
      structureExplanationRequest('stack', 'Push', stack, stackOperation(stack, 'Push', value: 5), 5, null),
      structureExplanationRequest('queue', 'Enqueue', queue, queueOperation(queue, 'Enqueue', value: 5), 5, null),
      structureExplanationRequest('linked_list', '뒤 삽입', linked, linkedOperation(linked, '뒤 삽입', value: 5), 5, null),
      structureExplanationRequest('bst', '삽입', tree, treeOperation(tree, '삽입', value: 5), 5, null),
    ];
    expect(requests.map((r) => r['practiceType']).toSet().length, 15);
    expect((requests.first['results'] as Map)['pageFaults'], page.faults);
    expect((requests[5]['results'] as Map)['sorted'], sort.last.values);
    expect(requests[1].toString(), isNot(contains('private-name')));
    expect((requests[10]['results'] as Map)['distance'], dv.last.costs[0][1]);
  });

  test('잘못된 AI 응답을 거부한다', () {
    expect(() => PracticeExplanation.fromJson({'summary': ''}), throwsFormatException);
  });

  test('긴 실행은 결과를 유지하고 전달된 단계 범위를 기록한다', () {
    final result = simulatePages(PageAlgorithm.fifo, List.generate(100, (i) => i), 3);
    final request = pageExplanationRequest(result, 3, [result]);
    final summary = request['results'] as Map;
    expect(summary['pageFaults'], result.faults);
    expect(summary['totalSteps'], 100);
    expect(summary['stepRanges'], [[1, 20], [81, 100]]);
    expect((request['steps'] as List).length, 40);
  });

  testWidgets('중복 요청 방지와 결과 변경 후 오래된 응답 무시', (tester) async {
    final changes = StreamController<User?>.broadcast();
    var uid = 'user';
    final session = StudyAuthSession(() => uid, changes.stream);
    addTearDown(() async { session.dispose(); await changes.close(); });
    final pending = Completer<PracticeExplanation>();
    var calls = 0;
    Map<String, Object?> request(int value) => {'practiceType': 'search', 'comparison': [], 'value': value};
    Widget card(int value) => MaterialApp(home: Scaffold(body: SingleChildScrollView(child: PracticeExplanationCard(
      request: request(value), session: session, explain: (r, s) { calls++; return pending.future; }))));
    await tester.pumpWidget(card(1));
    await tester.tap(find.text('AI 해설 생성'));
    await tester.pump();
    expect(find.text('AI가 실습 결과를 분석하고 있습니다.'), findsOneWidget);
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed, isNull);
    expect(calls, 1);
    await tester.pumpWidget(card(2));
    pending.complete(const PracticeExplanation(summary: '이전 결과', principle: '원리', resultExplanation: '이유', comparison: null, keyConcepts: ['개념'], caution: '주의'));
    await tester.pump();
    expect(find.text('이전 결과'), findsNothing);
    uid = 'other';
  });

  testWidgets('실패 후 재시도하고 같은 결과를 화면에서 재사용한다', (tester) async {
    final changes = StreamController<User?>.broadcast();
    final session = StudyAuthSession(() => 'user', changes.stream);
    addTearDown(() async { session.dispose(); await changes.close(); });
    final store = PracticeExplanationStore();
    var calls = 0;
    const explanation = PracticeExplanation(summary: '완료된 해설', principle: '원리', resultExplanation: '이유', comparison: null, keyConcepts: ['개념'], caution: '주의');
    Widget build(bool show) => MaterialApp(home: Scaffold(body: SingleChildScrollView(child: PracticeExplanationScope(
      store: store, child: show ? PracticeExplanationCard(request: const {'comparison': []}, session: session,
        explain: (_, _) async { calls++; if (calls == 1) throw const FormatException(); return explanation; }) : const SizedBox()))));
    await tester.pumpWidget(build(true));
    await tester.tap(find.text('AI 해설 생성'));
    await tester.pump();
    expect(find.text('다시 시도'), findsOneWidget);
    await tester.tap(find.text('다시 시도'));
    await tester.pump();
    expect(find.text('완료된 해설'), findsOneWidget);
    expect(find.text('알고리즘 비교'), findsNothing);
    await tester.pumpWidget(build(false));
    await tester.pumpWidget(build(true));
    expect(find.text('완료된 해설'), findsOneWidget);
    expect(calls, 2);
  });

  testWidgets('계정 변경과 화면 이탈 후 이전 응답을 표시하지 않는다', (tester) async {
    final changes = StreamController<User?>.broadcast();
    var uid = 'user';
    final session = StudyAuthSession(() => uid, changes.stream);
    addTearDown(() async { session.dispose(); await changes.close(); });
    final pending = Completer<PracticeExplanation>();
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: PracticeExplanationCard(
      request: const {'comparison': []}, session: session, explain: (_, _) => pending.future))));
    await tester.tap(find.text('AI 해설 생성'));
    await tester.pump();
    uid = 'other';
    await tester.pumpWidget(const MaterialApp(home: Scaffold()));
    pending.complete(const PracticeExplanation(summary: '이전 사용자', principle: '원리', resultExplanation: '이유', comparison: null, keyConcepts: ['개념'], caution: '주의'));
    await tester.pump();
    expect(find.text('이전 사용자'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('계정이 변경된 뒤 도착한 응답은 표시하지 않는다', (tester) async {
    final changes = StreamController<User?>.broadcast();
    var uid = 'user';
    final session = StudyAuthSession(() => uid, changes.stream);
    addTearDown(() async { session.dispose(); await changes.close(); });
    final pending = Completer<PracticeExplanation>();
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: PracticeExplanationCard(
      request: const {'comparison': []}, session: session, explain: (_, _) => pending.future))));
    await tester.tap(find.text('AI 해설 생성'));
    await tester.pump();
    uid = 'other';
    pending.complete(const PracticeExplanation(summary: '이전 사용자', principle: '원리', resultExplanation: '이유', comparison: null, keyConcepts: ['개념'], caution: '주의'));
    await tester.pump();
    expect(find.text('이전 사용자'), findsNothing);
    expect(find.text('AI 해설 생성'), findsOneWidget);
  });

  testWidgets('좁은 화면과 확대 글자에서 긴 해설을 스크롤한다', (tester) async {
    final changes = StreamController<User?>.broadcast();
    final session = StudyAuthSession(() => 'user', changes.stream);
    addTearDown(() async { session.dispose(); await changes.close(); });
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final explanation = PracticeExplanation(summary: '해설 ' * 150, principle: '원리', resultExplanation: '이유', comparison: null, keyConcepts: const ['개념'], caution: '주의');
    await tester.pumpWidget(MaterialApp(home: MediaQuery(data: const MediaQueryData(size: Size(320, 640), textScaler: TextScaler.linear(1.5)), child: Scaffold(
      body: SingleChildScrollView(child: PracticeExplanationCard(request: const {'comparison': []}, session: session, explain: (_, _) async => explanation))))));
    await tester.tap(find.text('AI 해설 생성'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -2000));
    await tester.pumpAndSettle();
    expect(find.textContaining('AI 해설에는 오류'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
