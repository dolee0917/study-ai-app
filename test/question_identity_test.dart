import 'package:flutter_test/flutter_test.dart';
import 'package:study_ai_app/services/question_identity.dart';

void main() {
  Map<String, dynamic> question({String? id, String? note, String answer = 'A'}) => {
    'userId': 'alice', 'semesterCode': '2026-1', 'subjectId': 'math',
    'fileName': 'book', 'type': 'multiple_choice', 'question': 'Q',
    'correctAnswer': answer, 'options': ['A', 'B'],
    'questionId': ?id, 'noteId': ?note,
  };

  test('IDs distinguish identical questions and repeats stay together', () {
    final a = question(id: 'a', note: 'n');
    final b = question(id: 'b', note: 'n');
    final index = QuestionIdentityIndex([a, b]);
    expect(index.resolve(a).key, isNot(index.resolve(b).key));
    expect(index.resolve({...a}).key, index.resolve(a).key);
    expect(index.resolve(question()).status, IdentityStatus.ambiguous);
  });

  test('same ID with conflicting answer or note is held', () {
    final a = question(id: 'a', note: 'n');
    final b = question(id: 'a', note: 'n', answer: 'B');
    final index = QuestionIdentityIndex([a, b]);
    expect(index.resolve(a).status, IdentityStatus.ambiguous);
    expect(index.resolve(b).status, IdentityStatus.ambiguous);
  });

  test('incomplete legacy matches unique candidate but standalone needs complete evidence', () {
    final candidate = question(id: 'a');
    final old = question()..remove('correctAnswer')..remove('options');
    final index = QuestionIdentityIndex([candidate, old]);
    expect(index.resolve(old).key, index.resolve(candidate).key);
    expect(QuestionIdentityIndex([old]).resolve(old).status, IdentityStatus.ambiguous);
    final full = question();
    expect(QuestionIdentityIndex([full]).resolve(full).status, IdentityStatus.resolved);
  });

  test('scope, kind and conflicting answers remain separate', () {
    final a = question(id: 'a');
    final b = {...question(id: 'a'), 'subjectId': 'other'};
    final c = {...question(id: 'a'), 'type': 'short_answer'};
    final index = QuestionIdentityIndex([a, b, c]);
    expect({index.resolve(a).key, index.resolve(b).key, index.resolve(c).key}, hasLength(3));
  });

  test('incomplete history cannot choose between ID and distinct legacy candidate', () {
    final modern = question(id: 'a');
    final old = question(answer: 'B');
    final unknown = question()..remove('correctAnswer')..remove('options');
    final index = QuestionIdentityIndex([modern, old, unknown]);
    expect(index.resolve(unknown).status, IdentityStatus.ambiguous);
    expect(index.resolve(old).status, IdentityStatus.resolved);
  });

  test('different known legacy notes stay separate and unknown note is ambiguous', () {
    final a = question(note: 'one');
    final b = question(note: 'two');
    final unknown = question();
    final index = QuestionIdentityIndex([a, b, unknown]);
    expect(index.resolve(a).key, isNot(index.resolve(b).key));
    expect(index.resolve(unknown).status, IdentityStatus.ambiguous);
    final single = QuestionIdentityIndex([a, unknown]);
    expect(single.resolve(unknown).key, single.resolve(a).key);
  });
}
