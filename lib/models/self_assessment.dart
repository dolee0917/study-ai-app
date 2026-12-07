enum SelfAssessment {
  correct,
  partial,
  incorrect;

  String get storageValue => switch (this) {
        SelfAssessment.correct => 'correct',
        SelfAssessment.partial => 'partial',
        SelfAssessment.incorrect => 'incorrect',
      };

  static SelfAssessment? parse(dynamic value) => switch (value) {
        'correct' => SelfAssessment.correct,
        'partial' => SelfAssessment.partial,
        'incorrect' => SelfAssessment.incorrect,
        _ => null,
      };

  double get score => switch (this) {
        SelfAssessment.correct => 1.0,
        SelfAssessment.partial => 0.5,
        SelfAssessment.incorrect => 0.0,
      };

  bool get isFullyCorrect => this == SelfAssessment.correct;

  bool get isWeakAssessment => this != SelfAssessment.correct;

  String get displayName => switch (this) {
        SelfAssessment.correct => '정답',
        SelfAssessment.partial => '부분 정답',
        SelfAssessment.incorrect => '오답',
      };
}
