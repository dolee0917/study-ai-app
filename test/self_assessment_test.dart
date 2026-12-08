import 'package:flutter_test/flutter_test.dart';
import 'package:study_ai_app/models/self_assessment.dart';

void main() {
  test('정답과 오답만 저장하고 기존 부분 정답은 오답으로 읽는다', () {
    final values = {
      SelfAssessment.correct: 'correct',
      SelfAssessment.incorrect: 'incorrect',
    };
    for (final entry in values.entries) {
      expect(entry.key.storageValue, entry.value);
      expect(SelfAssessment.parse(entry.value), entry.key);
      expect(SelfAssessment.parse(entry.key.storageValue), entry.key);
    }
    expect(SelfAssessment.parse('partial'), SelfAssessment.incorrect);
    expect(SelfAssessment.partial.storageValue, 'incorrect');
  });

  test('지원하지 않는 입력은 미평가로 처리한다', () {
    for (final value in [null, '', 'unknown', 'Correct', ' correct ', 1, true, [], {}]) {
      expect(SelfAssessment.parse(value), isNull);
    }
  });

  test('점수와 완전 정답, 취약 평가 및 표시명을 제공한다', () {
    final expected = {
      SelfAssessment.correct: (1.0, true, false, '정답'),
      SelfAssessment.partial: (0.0, false, true, '오답'),
      SelfAssessment.incorrect: (0.0, false, true, '오답'),
    };
    for (final entry in expected.entries) {
      expect(entry.key.score, entry.value.$1);
      expect(entry.key.isFullyCorrect, entry.value.$2);
      expect(entry.key.isWeakAssessment, entry.value.$3);
      expect(entry.key.displayName, entry.value.$4);
    }
  });

  test('미평가는 0점인 오답과 구분된다', () {
    final unassessed = SelfAssessment.parse(null);
    expect(unassessed, isNull);
    expect(unassessed?.score, isNull);
    expect(SelfAssessment.parse('incorrect')?.score, 0.0);
  });
}
