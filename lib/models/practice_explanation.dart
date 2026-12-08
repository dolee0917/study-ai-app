class PracticeExplanation {
  const PracticeExplanation({required this.summary, required this.principle,
    required this.resultExplanation, required this.comparison,
    required this.keyConcepts, required this.caution});

  final String summary, principle, resultExplanation, caution;
  final String? comparison;
  final List<String> keyConcepts;

  factory PracticeExplanation.fromJson(Object? value) {
    if (value is! Map) throw const FormatException('Invalid explanation');
    String requiredText(String key) {
      final text = value[key];
      if (text is! String || text.trim().isEmpty) {
        throw const FormatException('Invalid explanation');
      }
      return text.trim();
    }

    final comparison = value['comparison'];
    if (comparison != null && (comparison is! String || comparison.trim().isEmpty)) {
      throw const FormatException('Invalid explanation');
    }
    final concepts = value['keyConcepts'];
    if (concepts is! List || concepts.isEmpty || concepts.length > 5 ||
        concepts.any((item) => item is! String || item.trim().isEmpty)) {
      throw const FormatException('Invalid explanation');
    }
    return PracticeExplanation(summary: requiredText('summary'),
      principle: requiredText('principle'),
      resultExplanation: requiredText('resultExplanation'),
      comparison: (comparison as String?)?.trim(),
      keyConcepts: List.unmodifiable(concepts.cast<String>().map((e) => e.trim())),
      caution: requiredText('caution'));
  }
}
