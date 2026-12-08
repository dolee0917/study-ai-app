import '../models/page_replacement.dart';
import '../models/cpu_scheduling.dart';
import '../models/number_conversion.dart';
import '../models/cache_simulation.dart';
import '../models/instruction_pipeline.dart';
import '../models/sorting_practice.dart';
import '../models/search_practice.dart';
import '../models/shortest_path.dart';
import '../models/subnetting.dart';
import '../models/crc_simulation.dart';
import '../models/routing_simulation.dart';
import '../models/data_structure_practice.dart';

Map<String, Object?> _request(String type, String algorithm, Map<String, Object?> inputs,
    Map<String, Object?> results, List<Object?> steps, [List<Object?> comparison = const []]) {
  const maxSteps = 40;
  final selected = steps.length <= maxSteps ? steps : [...steps.take(20), ...steps.skip(steps.length - 20)];
  return {'practiceType': type, 'algorithm': algorithm, 'inputs': inputs,
    'results': {...results, 'totalSteps': steps.length,
      'stepRanges': steps.length <= maxSteps ? [[1, steps.length]] : [[1, 20], [steps.length - 19, steps.length]]},
    'steps': selected, 'comparison': comparison};
}

Map<String, Object?> pageExplanationRequest(PageResult result, int frames, Iterable<PageResult> comparison) =>
  _request('page_replacement', result.algorithm.name, {'referenceString': [for (final s in result.steps) s.page], 'frameCount': frames},
    {'pageFaults': result.faults, 'pageHits': result.hits, 'faultRate': result.faultRate * 100, 'hitRate': result.hitRate * 100},
    [for (final s in result.steps) {'index': s.index, 'page': s.page, 'before': s.before, 'after': s.after,
      'fault': s.fault, 'loaded': s.loaded, 'evicted': s.evicted, 'changedFrame': s.changedFrame,
      'bitsBefore': s.bitsBefore, 'bitsAfter': s.bitsAfter, 'pointerBefore': s.pointerBefore, 'pointerAfter': s.pointerAfter,
      'clockScan': [for (final c in s.clockScan) {'frame': c.frame, 'bitBefore': c.bitBefore, 'bitAfter': c.bitAfter, 'nextPointer': c.nextPointer, 'selected': c.selected}]}],
    [for (final r in comparison) {'algorithm': r.algorithm.name, 'faults': r.faults, 'hits': r.hits}]);

Map<String, Object?> cpuExplanationRequest(CpuResult result, int quantum, Iterable<CpuResult> comparison,
    {List<({int quantum, CpuResult result})> quantumComparison = const []}) {
  final ids = [for (final m in result.metrics) m.process.id];
  int? id(String? value) => value == null ? null : ids.indexOf(value) + 1;
  return _request('cpu_scheduling', result.algorithm.name,
    {'processes': [for (final m in result.metrics) {'process': id(m.process.id), 'arrival': m.process.arrival, 'burst': m.process.burst}], 'quantum': quantum},
    {'metrics': [for (final m in result.metrics) {'process': id(m.process.id), 'waiting': m.waiting, 'turnaround': m.turnaround, 'response': m.response, 'completion': m.completion}],
      'utilization': result.utilization * 100, 'finish': result.finish},
    [for (final s in result.steps) {'start': s.start, 'end': s.end, 'process': id(s.running)}],
    [for (final r in comparison) {'algorithm': r.algorithm.name, 'waiting': r.averageWaiting, 'turnaround': r.averageTurnaround, 'response': r.averageResponse},
      for (final item in quantumComparison) {'algorithm': 'rr', 'quantum': item.quantum,
        'waiting': item.result.averageWaiting, 'turnaround': item.result.averageTurnaround, 'response': item.result.averageResponse}]);
}

Map<String, Object?> numberExplanationRequest(NumberConversion r) => _request('number_conversion', 'base_conversion',
  {'inputBase': r.inputBase, 'outputBase': r.outputBase, 'input': r.inBase(r.inputBase)},
  {'output': r.inBase(r.outputBase), 'decimal': r.value.toString()},
  [for (final p in r.places) {'digit': p.digit, 'power': p.power, 'product': p.product.toString(), 'sum': p.sum.toString()},
   for (final d in r.divisions) {'value': d.value.toString(), 'quotient': d.quotient.toString(), 'remainder': d.remainder}]);

Map<String, Object?> cacheExplanationRequest(CacheResult r, List<int> blocks, Iterable<CacheResult> comparison) => _request('cache_memory', r.mapping.name,
  {'blocks': blocks, 'lineCount': r.lineCount, 'ways': r.ways},
  {'hits': r.hits, 'misses': r.misses, 'replacements': r.replacements, 'hitRate': r.hitRate * 100},
  [for (final s in r.steps) {'block': s.block, 'hit': s.hit, 'line': s.line, 'set': s.set, 'previous': s.previous,
    'lines': [for (final l in s.lines) {'block': l.block, 'tag': l.tag}]}],
  [for (final c in comparison) {'algorithm': c.mapping.name, 'hits': c.hits, 'misses': c.misses, 'replacements': c.replacements}]);

Map<String, Object?> pipelineExplanationRequest(PipelineResult r) => _request('instruction_pipeline', 'ideal_pipeline',
  {'count': r.count, 'cycleNs': r.cycleNs}, {'nonPipelineCycles': r.nonPipelineCycles, 'pipelineCycles': r.pipelineCycles,
    'nonPipelineTime': r.nonPipelineTime, 'pipelineTime': r.pipelineTime, 'speedup': r.speedup, 'cpi': r.cpi},
  [for (final s in r.steps) {'cycle': s.cycle, 'stages': s.stages, 'completed': s.completed}]);

Map<String, Object?> sortExplanationRequest(SortResult r, Iterable<SortResult> comparison) => _request('sorting', r.algorithm.name,
  {'values': r.original}, {'sorted': r.last.values, 'comparisons': r.last.comparisons, 'swaps': r.last.swaps, 'moves': r.last.moves},
  [for (final s in r.steps) {'values': s.values, 'compared': s.compared, 'changed': s.changed, 'comparisons': s.comparisons, 'swaps': s.swaps, 'moves': s.moves}],
  [for (final c in comparison) {'algorithm': c.algorithm.name, 'comparisons': c.last.comparisons, 'swaps': c.last.swaps, 'moves': c.last.moves}]);

Map<String, Object?> searchExplanationRequest(SearchResult r, [List<SearchResult> comparison = const []]) => _request('search', r.algorithm.name,
  {'values': r.values, 'target': r.target}, {'found': r.index >= 0, 'index': r.index, 'comparisons': r.steps.length},
  [for (final s in r.steps) {'low': s.low, 'mid': s.mid, 'high': s.high, 'nextLow': s.nextLow, 'nextHigh': s.nextHigh, 'relation': s.relation}],
  [for (final c in comparison) {'algorithm': c.algorithm.name, 'comparisons': c.steps.length, 'index': c.index}]);

Map<String, Object?> pathExplanationRequest(PathResult r) => _request('shortest_path', 'dijkstra',
  {'count': r.count, 'start': r.start, 'destination': r.destination,
    'edges': [for (final e in r.edges) {'a': e.a, 'b': e.b, 'weight': e.weight}]},
  {'path': r.path, 'distance': r.last.distances[r.destination], 'distances': r.last.distances},
  [for (final s in r.steps) {'current': s.current, 'updated': s.updated, 'distances': s.distances, 'previous': s.previous}]);

Map<String, Object?> subnetExplanationRequest(SubnetResult r) => _request('subnetting', 'ipv4',
  {'ip': ipv4String(r.ip), 'prefix': r.prefix}, {'mask': ipv4String(r.mask), 'network': ipv4String(r.network),
    'broadcast': r.broadcast == null ? null : ipv4String(r.broadcast!), 'firstHost': r.firstHost == null ? null : ipv4String(r.firstHost!),
    'lastHost': r.lastHost == null ? null : ipv4String(r.lastHost!), 'total': r.total.toString(), 'hosts': r.hosts.toString()}, []);

Map<String, Object?> crcExplanationRequest(CrcResult r, String received, String remainder) => _request('crc', 'crc',
  {'data': r.data, 'polynomial': r.polynomial, 'received': received},
  {'remainder': r.remainder, 'codeword': r.codeword, 'receivedRemainder': remainder, 'errorDetected': remainder.contains('1')},
  [for (final s in r.steps) {'index': s.index, 'before': s.before, 'after': s.after, 'applied': s.applied}]);

Map<String, Object?> routingExplanationRequest(PathResult ls, DistanceVectorResult dv,
    bool isLinkState, List<int> path) {
  final costs = isLinkState ? ls.last.distances : dv.last.costs[ls.start];
  return _request('routing', isLinkState ? 'link_state' : 'distance_vector',
    {'count': ls.count, 'start': ls.start, 'destination': ls.destination,
      'edges': [for (final e in ls.edges) {'a': e.a, 'b': e.b, 'weight': e.weight}]},
    {'path': path, 'distance': costs[ls.destination], 'distances': costs,
      if (!isLinkState) 'converged': dv.converged},
    isLinkState ? [for (final s in ls.steps) {'current': s.current, 'updated': s.updated, 'distances': s.distances, 'previous': s.previous}]
      : [for (final r in dv.rounds) {'round': r.round, 'costs': r.costs, 'hops': r.hops,
          'changes': [for (final c in r.changes) {'router': c.router, 'destination': c.destination, 'via': c.via, 'oldCost': c.oldCost, 'newCost': c.newCost}]}],
    [{'algorithm': 'link_state', 'distances': ls.last.distances},
     {'algorithm': 'distance_vector', 'distances': dv.last.costs[ls.start], 'converged': dv.converged}]);
}

Object? _structureState(Object? state) {
  if (state is StackState) { return {'capacity': state.capacity, 'values': state.values, 'top': state.top}; }
  if (state is QueueState) { return {'capacity': state.capacity, 'mode': state.mode.name, 'slots': state.slots,
    'front': state.front, 'rear': state.rear, 'count': state.count}; }
  if (state is LinkedState) { return {'nodes': [for (final n in state.nodes) {'id': n.id, 'value': n.value, 'next': n.nextNodeId}]}; }
  if (state is TreeState) {
    Object? node(TreeNode? n) => n == null ? null : {'value': n.value, 'left': node(n.left), 'right': node(n.right)};
    return {'root': node(state.root), 'count': state.count};
  }
  throw ArgumentError('Unsupported structure');
}

Map<String, Object?> structureExplanationRequest(String type, String action, Object before,
    StructureOperation<dynamic> operation, int? value, int? position) {
  int? deleteCase;
  if (before is TreeState && action == '삭제' && operation.success && value != null) {
    var node = before.root;
    while (node != null && node.value != value) { node = value < node.value ? node.left : node.right; }
    if (node != null) { deleteCase = node.left != null && node.right != null ? 3 : node.left != null || node.right != null ? 2 : 1; }
  }
  return _request(type, action,
  {'before': _structureState(before), 'value': value, 'position': position},
  {'after': _structureState(operation.steps.last.state), 'success': operation.success, 'result': operation.result,
    'path': operation.steps.last.path, 'traversal': operation.steps.last.traversal,
    if (!operation.success && (type == 'stack' || type == 'queue'))
      'outcome': (action == 'Push' || action == 'Enqueue') ? 1 : 2,
    'deleteCase': ?deleteCase,
    if (deleteCase == 3) 'successor': operation.steps.last.active},
  [for (final s in operation.steps) {'state': _structureState(s.state), 'active': s.active,
    'path': s.path, 'traversal': s.traversal}]);
}
