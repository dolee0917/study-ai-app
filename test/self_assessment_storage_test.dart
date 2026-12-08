import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_ai_app/models/self_assessment.dart';
import 'package:study_ai_app/services/study_storage.dart';

import 'study_test_support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final originalUser = StudyStorage.currentUserId;
  late String? uid;

  setUp(() {
    uid = 'alice';
    SharedPreferences.setMockInitialValues({});
    StudyStorage.currentUserId = () => uid;
    installStudyTestAuth();
  });
  tearDown(() => StudyStorage.currentUserId = originalUser);

  test('JSON storage and fresh reload preserve assessments and metadata', () async {
    final answers = <Map<String, dynamic>>[
      for (final value in ['correct', 'partial', 'incorrect'])
        {
          'type': 'short_answer', 'questionId': 'q-$value', 'noteId': 'n1',
          'concept': 'concept', 'subConcept': 'sub', 'difficulty': 'hard',
          'keyPoints': ['one', 'two'], 'userAnswer': 'user-$value',
          'correctAnswer': 'answer-$value', 'explanation': 'explanation-$value',
          'isCorrect': null, 'selfAssessment': value,
        },
      {'type': 'multiple_choice', 'questionId': 'mc', 'isCorrect': true,
        'userAnswer': 'A', 'correctAnswer': 'A', 'keyPoints': <String>[]},
      {'type': 'multiple_choice', 'questionId': 'mc2', 'isCorrect': false,
        'userAnswer': 'B', 'correctAnswer': 'A', 'keyPoints': <String>[]},
    ];
    await StudyStorage.saveQuizResult(fileName: 'first', answers: answers,
        correctCount: 1, subjectId: 'math', semesterCode: '2026-1');
    await StudyStorage.saveQuizResult(fileName: 'second', answers: [
      {'type': 'short_answer', 'questionId': 'q-correct', 'isCorrect': null,
        'selfAssessment': 'incorrect'},
    ], correctCount: 0);

    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('quiz_results')!;
    final json = jsonDecode(raw) as List;
    final first = json.singleWhere((r) => r['fileName'] == 'first');
    final expectedAnswers = [for (final answer in answers) {...answer,
      if (answer['selfAssessment'] == 'partial') 'selfAssessment': 'incorrect'}];
    expect(first['answers'], expectedAnswers);
    expect(first['correctCount'], 1);
    expect(first['totalQuestions'], 5);
    expect(first['subjectId'], 'math');
    expect(first['semesterCode'], '2026-1');
    expect(first['userId'], 'alice');
    expect((first['answers'] as List).every((a) => !a.containsKey('score')), isTrue);

    // Recreate both the storage adapter and mock preferences from the JSON bytes.
    await StudyStorage.resetForTesting();
    SharedPreferences.setMockInitialValues({'quiz_results': raw});
    installStudyTestAuth();
    final loaded = await StudyStorage.loadQuizResults();
    final restored = loaded.singleWhere((r) => r['fileName'] == 'first');
    expect(restored['answers'], expectedAnswers);
    for (final key in ['correctCount', 'totalQuestions', 'subjectId', 'semesterCode', 'userId']) {
      expect(restored[key], first[key]);
    }
    final restoredAnswers = restored['answers'] as List;
    expect(restoredAnswers.take(3).map((a) => SelfAssessment.parse(a['selfAssessment'])),
        [SelfAssessment.correct, SelfAssessment.incorrect, SelfAssessment.incorrect]);
    expect(restoredAnswers.take(3).map((a) => SelfAssessment.parse(a['selfAssessment'])!.score),
        [1.0, 0.0, 0.0]);
    expect((loaded.singleWhere((r) => r['fileName'] == 'second')['answers'] as List)
        .single['selfAssessment'], 'incorrect');
  });

  test('legacy and invalid assessments stay unassessed without rewriting data', () async {
    final answers = <Map<String, dynamic>>[
      {'type': 'short_answer', 'isCorrect': null},
      for (final value in [null, 'unknown', 7, true, ['correct'], {'value': 'correct'}])
        {'type': 'short_answer', 'isCorrect': null, 'selfAssessment': value},
    ];
    final raw = jsonEncode([{'id': 'legacy', 'userId': 'alice', 'answers': answers,
      'correctCount': 0, 'totalQuestions': answers.length}]);
    SharedPreferences.setMockInitialValues({'quiz_results': raw});
    final loaded = (await StudyStorage.loadQuizResults()).single;
    final restored = loaded['answers'] as List;
    expect(restored.first.containsKey('selfAssessment'), isFalse);
    for (var i = 0; i < restored.length; i++) {
      expect(SelfAssessment.parse(restored[i]['selfAssessment']), isNull);
      expect(restored[i]['isCorrect'], isNull);
      expect(restored[i].containsKey('score'), isFalse);
      expect(restored[i]['selfAssessment'], answers[i]['selfAssessment']);
    }
    expect(loaded['correctCount'], 0);
    expect(loaded['totalQuestions'], answers.length);
    expect((await SharedPreferences.getInstance()).getString('quiz_results'), raw);
  });

  test('owners remain isolated and ownerless records remain untouched', () async {
    final legacy = {'id': 'legacy', 'answers': [
      {'type': 'short_answer', 'selfAssessment': 'partial', 'isCorrect': null}
    ]};
    SharedPreferences.setMockInitialValues({'quiz_results': jsonEncode([legacy])});
    Future<void> save(String assessment) => StudyStorage.saveQuizResult(
      fileName: uid!, answers: [{'type': 'short_answer', 'isCorrect': null,
        'selfAssessment': assessment}], correctCount: 0);
    await save('correct');
    uid = 'bob';
    await save('incorrect');
    var results = await StudyStorage.loadQuizResults();
    expect(results, hasLength(1));
    expect(results.single['userId'], 'bob');
    expect(results.single['answers'].single['selfAssessment'], 'incorrect');
    uid = 'alice';
    results = await StudyStorage.loadQuizResults();
    expect(results, hasLength(1));
    expect(results.single['userId'], 'alice');
    expect(results.single['answers'].single['selfAssessment'], 'correct');
    uid = null;
    expect(await StudyStorage.loadQuizResults(), isEmpty);
    final raw = jsonDecode((await SharedPreferences.getInstance()).getString('quiz_results')!) as List;
    expect(raw.singleWhere((r) => r['id'] == 'legacy'), legacy);
    expect(raw, hasLength(3));
  });
}
