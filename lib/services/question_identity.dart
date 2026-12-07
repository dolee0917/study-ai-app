import 'dart:convert';

enum IdentityStatus { resolved, ambiguous, invalid }

class IdentityResult {
  const IdentityResult(this.status, [this.key]);
  final IdentityStatus status;
  final String? key;
}

/// An ephemeral index over owned question snapshots. Stored maps are never edited.
class QuestionIdentityIndex {
  QuestionIdentityIndex(List<Map<String, dynamic>> snapshots) {
    for (final item in snapshots) {
      if (!_valid(item)) continue;
      final id = _text(item['questionId']);
      if (id != null) {
        final key = jsonEncode(['id', ..._scope(item), id]);
        _ids.putIfAbsent(key, () => []).add(item);
      } else if (_complete(item)) {
        final key = _legacyKey(item);
        _legacy.putIfAbsent(key, () => []).add(item);
      }
    }
    for (final entry in _ids.entries) {
      for (final a in entry.value) {
        if (entry.value.any((b) => !_compatible(a, b))) _conflicts.add(entry.key);
      }
    }
  }

  final _ids = <String, List<Map<String, dynamic>>>{};
  final _legacy = <String, List<Map<String, dynamic>>>{};
  final _conflicts = <String>{};
  static String? _text(dynamic value) => value is String && value.trim().isNotEmpty ? value : null;
  static List<dynamic> _scope(Map<String, dynamic> item) => [item['userId'], item['semesterCode'],
    item['subjectId'], item['fileName'], item['type']];
  static bool _valid(Map<String, dynamic> item) => _text(item['userId']) != null &&
      _text(item['fileName']) != null && _text(item['question']) != null &&
      (item['type'] == 'multiple_choice' || item['type'] == 'short_answer');
  static bool _complete(Map<String, dynamic> item) => _text(item['correctAnswer']) != null &&
      (item['type'] != 'multiple_choice' || item['options'] is List && (item['options'] as List).isNotEmpty);
  static String _legacyKey(Map<String, dynamic> item) => jsonEncode(['legacy', ..._scope(item),
    item['question'], item['correctAnswer'], item['type'] == 'multiple_choice' ? item['options'] : null,
    _text(item['noteId'])]);
  static bool _compatible(Map<String, dynamic> a, Map<String, dynamic> b) {
    if (jsonEncode(_scope(a)) != jsonEncode(_scope(b))) return false;
    for (final field in ['question', 'noteId', 'correctAnswer']) {
      final x = _text(a[field]);
      final y = _text(b[field]);
      if (x != null && y != null && x != y) return false;
    }
    final x = a['options'];
    final y = b['options'];
    return !(x is List && x.isNotEmpty && y is List && y.isNotEmpty && jsonEncode(x) != jsonEncode(y));
  }

  IdentityResult resolve(Map<String, dynamic> item) {
    if (!_valid(item)) return const IdentityResult(IdentityStatus.invalid);
    final id = _text(item['questionId']);
    if (id != null) {
      final key = jsonEncode(['id', ..._scope(item), id]);
      final group = _ids[key];
      if (_conflicts.contains(key) || group == null || group.any((other) => !_compatible(item, other))) {
        return const IdentityResult(IdentityStatus.ambiguous);
      }
      return IdentityResult(IdentityStatus.resolved, key);
    }
    final matches = _ids.entries.where((entry) => entry.value.any((candidate) => _compatible(item, candidate))).toList();
    if (matches.length > 1 || matches.any((entry) => _conflicts.contains(entry.key))) {
      return const IdentityResult(IdentityStatus.ambiguous);
    }
    final legacy = _legacy.entries.where((entry) =>
        entry.value.any((candidate) => _compatible(item, candidate)) &&
        !_ids.values.any((group) => group.any((candidate) =>
            entry.value.any((other) => _compatible(other, candidate))))).toList();
    legacy.removeWhere((entry) => _text(entry.value.first['noteId']) == null &&
        legacy.any((other) => _text(other.value.first['noteId']) != null &&
          _compatible(entry.value.first, other.value.first)));
    if (matches.length + legacy.length != 1) return const IdentityResult(IdentityStatus.ambiguous);
    return IdentityResult(IdentityStatus.resolved, matches.isNotEmpty ? matches.single.key : legacy.single.key);
  }
}
