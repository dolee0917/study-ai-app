import 'study_test_support.dart';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_ai_app/services/study_storage.dart';

void main() {
  final originalUser = StudyStorage.currentUserId;
  const questions = [
    {'type': 'multiple_choice', 'question': '문제', 'options': ['가', '나'],
      'answer': '가', 'explanation': '해설'},
  ];
  final normalizedQuestions = questions.map((q) => {...q, 'difficulty': 'unspecified', 'keyPoints': <String>[]}).toList();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    StudyStorage.currentUserId = () => 'alice';
    installStudyTestAuth();
  });
  tearDown(() => StudyStorage.currentUserId = originalUser);

  Future<String> save(String id, {String subject = 'math',
      String semester = '2026-1', String original = '본문',
      List<dynamic> items = const []}) => StudyStorage.saveNote(
    noteId: id, fileName: 'same.pdf', summaryText: '요약',
    originalText: original, semesterCode: semester, subjectId: subject,
    questions: items,
  );

  test('추가 생성은 기존 문제와 ID를 보존하고 중복을 제외한다', () async {
    final old = List.generate(8, (i) => {'question': '기존 $i', 'questionId': 'old-$i'});
    await save('note', items: old);
    Future<String> append(List<dynamic> items) => StudyStorage.saveNote(
      noteId: 'note', fileName: 'same.pdf', summaryText: '요약', originalText: '본문',
      semesterCode: '2026-1', subjectId: 'math', questions: items, appendQuestions: true);
    await Future.wait([
      append([{'question': '기존 0', 'questionId': 'duplicate'}, {'question': '새 문제', 'questionId': 'new-1'}]),
      append([{'question': '새 문제', 'questionId': 'new-2'}, {'question': '다른 문제', 'questionId': 'new-3'}]),
    ]);
    final note = (await StudyStorage.loadOwnedNotes()).single;
    final saved = note['questions'] as List;
    expect(note['id'], 'note');
    expect(saved, hasLength(10));
    expect(saved.take(8).map((q) => q['questionId']), List.generate(8, (i) => 'old-$i'));
    expect(saved.where((q) => q['question'] == '새 문제'), hasLength(1));
    expect(saved.every((q) => q['noteId'] == 'note'), isTrue);
  });

  test('추가 저장 실패는 기존 목록을 보존한다', () async {
    await save('note', items: questions);
    final prefs = await SharedPreferences.getInstance();
    final before = prefs.getString('study_notes');
    await expectLater(StudyStorage.saveNote(noteId: 'note', fileName: 'same.pdf',
      summaryText: '요약', originalText: '본문', semesterCode: '2026-1', subjectId: 'math',
      questions: [Object()], appendQuestions: true), throwsA(isA<JsonUnsupportedObjectError>()));
    expect(prefs.getString('study_notes'), before);
  });

  test('노트 저장 후 생성 문제 갱신과 생성 먼저 저장 모두 한 노트를 유지한다', () async {
    await save('first');
    await save('first', items: questions);
    await save('second', items: questions);
    var notes = await StudyStorage.loadNotes();
    expect(notes.length, 2);
    expect(notes.firstWhere((n) => n['id'] == 'first')['questions'], normalizedQuestions);
    expect(notes.firstWhere((n) => n['id'] == 'second')['questions'], normalizedQuestions);
    await save('second', items: questions);
    notes = await StudyStorage.loadNotes();
    expect(notes.length, 2);
  });

  test('같은 파일명의 다른 학기, 과목과 재업로드를 ID로 구분한다', () async {
    await save('a', items: questions);
    await save('b', subject: 'science');
    await save('c', semester: '2026-2');
    await save('d', original: '다른 본문');
    await save('e');
    final notes = await StudyStorage.loadNotes();
    expect(notes.length, 5);
    expect(notes.firstWhere((n) => n['id'] == 'a')['questions'], normalizedQuestions);
    expect(notes.where((n) => n['id'] != 'a').every((n) => (n['questions'] as List).isEmpty), isTrue);
    await expectLater(save('a', original: '다른 본문'), throwsStateError);
  });

  test('기존 노트는 정확히 하나만 일치할 때 갱신하고 중복은 거부한다', () async {
    final id = await StudyStorage.saveNote(fileName: 'same.pdf', summaryText: '요약',
      originalText: '본문', semesterCode: '2026-1', subjectId: 'math');
    Future<String> find() => StudyStorage.findExistingNoteId(fileName: 'same.pdf',
      summaryText: '요약', originalText: '본문', semesterCode: '2026-1', subjectId: 'math');
    expect(await find(), id);
    await save(id, items: questions);
    expect((await StudyStorage.loadNotes()).single['questions'], normalizedQuestions);
    await save('duplicate');
    await expectLater(find(), throwsStateError);
  });

  test('직렬화 실패 또는 손상된 저장 데이터에서 기존 데이터를 변경하지 않는다', () async {
    await save('a', items: questions);
    final prefs = await SharedPreferences.getInstance();
    final before = prefs.getString('study_notes');
    await expectLater(save('a', items: [Object()]), throwsA(isA<JsonUnsupportedObjectError>()));
    expect(prefs.getString('study_notes'), before);
    await prefs.setString('study_notes', '{invalid');
    await expectLater(save('b'), throwsFormatException);
    expect(prefs.getString('study_notes'), '{invalid');
  });

  test('여러 노트를 동시에 저장해도 각각 보존한다', () async {
    await Future.wait([save('one'), save('two'), save('three')]);
    expect((await StudyStorage.loadNotes()).map((note) => note['id']).toSet(),
      {'one', 'two', 'three'});
  });

  test('동시 일반 풀이와 재풀이 저장 시 각 결과와 기존 원본을 보존한다', () async {
    final prefs = await SharedPreferences.getInstance();
    final legacy = {'id': 'old', 'answers': []};
    final other = {'id': 'other', 'userId': 'bob', 'answers': []};
    await prefs.setString('quiz_results', jsonEncode([legacy, other]));
    await Future.wait([
      for (var i = 0; i < 4; i++)
        StudyStorage.saveQuizResult(fileName: '$i.pdf', answers: [], correctCount: 0),
      for (final type in ['wrong_answer_retry', 'recommended_review'])
        StudyStorage.saveRetryResult(question: 'Q', userAnswer: 'A',
          correctAnswer: 'A', isCorrect: true, reviewType: type),
    ]);
    final quizzes = jsonDecode(prefs.getString('quiz_results')!) as List;
    final retries = jsonDecode(prefs.getString('quiz_retry_results')!) as List;
    expect(quizzes.length, 6);
    expect(quizzes.where((q) => q['userId'] == 'alice').length, 4);
    final oldRecords = quizzes.where((q) => q['id'] == 'old');
    final otherRecords = quizzes.where((q) => q['id'] == 'other');
    expect(oldRecords, hasLength(1));
    expect(otherRecords, hasLength(1));
    expect(oldRecords.single, equals(legacy));
    expect(otherRecords.single, equals(other));
    expect(retries, hasLength(2));
    expect(retries.every((result) => result['userId'] == 'alice'), isTrue);
    expect(retries.map((result) => result['reviewType']).toSet(),
        {'wrong_answer_retry', 'recommended_review'});
    final ids = [
      ...quizzes.where((q) => q['userId'] == 'alice').map((q) => q['id']),
      ...retries.map((result) => result['id']),
    ];
    expect(ids.toSet(), hasLength(ids.length));
  });

  test('직렬화 실패 뒤 대기열이 복구되어 다음 저장을 보존한다', () async {
    final bad = save('bad', items: [Object()]);
    final good = save('good');
    await expectLater(bad, throwsA(isA<JsonUnsupportedObjectError>()));
    await good;
    expect((await StudyStorage.loadNotes()).map((n) => n['id']), ['good']);
  });

  test('난이도를 정규화해 읽고 다른 필드와 기존 저장 원본을 보존한다', () async {
    final items = [
      for (final difficulty in ['easy', 'medium', 'hard', 'invalid'])
        {...questions.single, 'difficulty': difficulty},
      questions.single,
    ];
    await save('a', items: items);
    final prefs = await SharedPreferences.getInstance();
    final before = prefs.getString('study_notes');
    final loaded = (await StudyStorage.loadNotes()).single['questions'] as List;
    expect(loaded.map((q) => q['difficulty']),
        ['easy', 'medium', 'hard', 'unspecified', 'unspecified']);
    for (final question in loaded) {
      final otherFields = Map<String, dynamic>.from(question)..remove('difficulty')..remove('keyPoints');
      expect(otherFields, questions.single);
    }
    expect(prefs.getString('study_notes'), before);
    await save('b');
    final raw = jsonDecode(prefs.getString('study_notes')!) as List;
    expect(raw.firstWhere((n) => n['id'] == 'a')['questions'], items);
  });

  test('신규 문제 ID와 개념을 정규화하고 실제 노트 ID와 함께 보존한다', () async {
    final source = [
      {'type': 'multiple_choice', 'question': 'Q', 'answer': 'A', 'options': ['A'],
        'concept': ' 핵심  개념 ', 'subConcept': ' 세부\t개념 '},
      {'type': 'short_answer', 'question': 'Q', 'answer': 'A',
        'concept': 12, 'subConcept': ' 유효 '},
      {'type': 'short_answer', 'question': 'R', 'answer': 'B', 'subConcept': []},
    ];
    final generated = StudyStorage.prepareGeneratedQuestions(source);
    final regenerated = StudyStorage.prepareGeneratedQuestions(source);
    final ids = generated.map((q) => q['questionId'] as String).toSet();
    expect(ids.length, 3);
    expect(ids.every((id) => id.isNotEmpty), isTrue);
    expect(ids.intersection(regenerated.map((q) => q['questionId'] as String).toSet()), isEmpty);
    expect(generated[0]['concept'], '핵심 개념');
    expect(generated[0]['subConcept'], '세부 개념');
    expect(generated[1]['concept'], isNull);
    expect(generated[1]['subConcept'], '유효');
    expect(generated[2]['concept'], isNull);
    expect(generated[2]['subConcept'], isNull);
    final id = await StudyStorage.saveNote(fileName: 'same.pdf', summaryText: '요약',
      originalText: '본문', semesterCode: '2026-1', subjectId: 'math', questions: generated);
    final note = (await StudyStorage.loadOwnedNotes()).single;
    expect(note['id'], id);
    expect(note['userId'], 'alice');
    expect(note['semesterCode'], '2026-1');
    expect(note['subjectId'], 'math');
    final stored = note['questions'] as List;
    expect(stored.map((q) => q['questionId']).toSet(), ids);
    expect(stored.every((q) => q['noteId'] == id), isTrue);
    expect((await StudyStorage.loadNotes()).single['questions'], stored);
    await save(id, items: generated);
    expect((await StudyStorage.loadOwnedNotes()).length, 1);
  });

  test('핵심 정답 요소를 정규화하고 노트와 풀이 기록에 보존한다', () async {
    final points = [' first ', '', null, 1, 'second', 'first', 'third', 'fourth', 'fifth', 'sixth'];
    expect(StudyStorage.normalizeKeyPoints(null), isEmpty);
    expect(StudyStorage.normalizeKeyPoints('invalid'), isEmpty);
    expect(StudyStorage.normalizeKeyPoints(points, type: 'multiple_choice'), isEmpty);
    expect(StudyStorage.normalizeKeyPoints(points), ['first', 'second', 'third', 'fourth', 'fifth']);
    final items = StudyStorage.prepareGeneratedQuestions([
      {'type': 'short_answer', 'question': 'Q', 'answer': 'A', 'keyPoints': points},
    ]);
    await save('points', items: items);
    final stored = ((await StudyStorage.loadNotes()).single['questions'] as List).single;
    expect(stored['keyPoints'], ['first', 'second', 'third', 'fourth', 'fifth']);
    expect(stored['questionId'], items.single['questionId']);
    expect(stored['noteId'], 'points');
    await StudyStorage.saveQuizResult(fileName: 'same.pdf',
      answers: [Map<String, dynamic>.from(stored as Map)], correctCount: 0);
    final answer = ((await StudyStorage.loadQuizResults()).single['answers'] as List).single;
    expect(answer['keyPoints'], stored['keyPoints']);
    StudyStorage.currentUserId = () => 'bob';
    expect(await StudyStorage.loadNotes(), isEmpty);
    expect(await StudyStorage.loadQuizResults(), isEmpty);
  });

  test('소유자 없는 노트와 다른 사용자 노트를 보존하고 본인 노트만 갱신한다', () async {
    final prefs = await SharedPreferences.getInstance();
    final legacy = {'id': 'legacy', 'fileName': 'same.pdf', 'summaryText': '요약',
      'originalText': '본문', 'semesterCode': '2026-1', 'subjectId': 'math',
      'questions': questions};
    await prefs.setString('study_notes', jsonEncode([legacy]));
    await expectLater(save('legacy', items: questions), throwsStateError);
    await save('alice-note', items: questions);
    expect((await StudyStorage.loadOwnedNotes()).single['id'], 'alice-note');
    StudyStorage.currentUserId = () => 'bob';
    await expectLater(save('alice-note'), throwsStateError);
    expect(await StudyStorage.loadOwnedNotes(), isEmpty);
    await save('bob-note');
    StudyStorage.currentUserId = () => 'alice';
    await save('alice-note', items: questions);
    final raw = jsonDecode(prefs.getString('study_notes')!) as List;
    expect(raw.firstWhere((n) => n['id'] == 'legacy'), legacy);
    expect(raw.firstWhere((n) => n['id'] == 'bob-note')['userId'], 'bob');
    expect(raw.where((n) => n['id'] == 'alice-note').length, 1);
  });

  test('예상 사용자와 로그인 사용자가 다르면 노트와 풀이 이력을 변경하지 않는다', () async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('quiz_results', '[]');
    await expectLater(StudyStorage.saveNote(noteId: 'n', fileName: 'same.pdf',
      summaryText: '요약', originalText: '본문', expectedUserId: 'bob'), throwsStateError);
    expect(prefs.getString('study_notes'), isNull);
    expect(prefs.getString('quiz_results'), '[]');
  });

  test('추천 후보에서 다른 사용자와 무소유 노트를 제외하고 원본은 유지한다', () async {
    final prefs = await SharedPreferences.getInstance();
    Map<String, dynamic> note(String id, String text, [String? uid]) => {
      'id': id, 'userId': ?uid, 'fileName': '$id.pdf',
      'semesterCode': '2026-1', 'subjectId': 'math',
      'questions': [{'type': 'multiple_choice', 'question': text,
        'options': ['A', 'B'], 'answer': 'A'}],
    };
    final original = jsonEncode([
      note('own', '내 문제', 'alice'), note('other', '다른 문제', 'bob'),
      note('legacy', '이전 문제'),
    ]);
    await prefs.setString('study_notes', original);
    final candidates = await StudyStorage.getRecommendedReviewQuestions(
      semesterCode: '2026-1', subjectId: 'math', limit: 10);
    expect(candidates.map((q) => q['question']).toSet(), {'내 문제'});
    expect((await StudyStorage.loadOwnedNotes()).single['id'], 'own');
    expect(prefs.getString('study_notes'), original);
  });
}
