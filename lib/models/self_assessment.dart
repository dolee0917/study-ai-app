enum SelfAssessment {
  correct,
  // Compatibility for callers holding the old enum; never exposed or saved as partial.
  partial,
  incorrect;

  String get storageValue => switch (this) {
        SelfAssessment.correct => 'correct',
        SelfAssessment.partial => 'incorrect',
        SelfAssessment.incorrect => 'incorrect',
      };

  static SelfAssessment? parse(dynamic value) => switch (value) {
        'correct' => SelfAssessment.correct,
        'partial' => SelfAssessment.incorrect,
        'incorrect' => SelfAssessment.incorrect,
        _ => null,
      };

  double get score => switch (this) {
        SelfAssessment.correct => 1.0,
        SelfAssessment.partial => 0.0,
        SelfAssessment.incorrect => 0.0,
      };

  bool get isFullyCorrect => this == SelfAssessment.correct;

  bool get isWeakAssessment => this != SelfAssessment.correct;

  String get displayName => switch (this) {
        SelfAssessment.correct => '정답',
        SelfAssessment.partial => '오답',
        SelfAssessment.incorrect => '오답',
      };
}
