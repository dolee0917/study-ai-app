import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_ai_app/services/study_storage.dart';

import 'study_test_support.dart';

void main() {
  final originalUser = StudyStorage.currentUserId;
  var uid = 'alice';
  setUp(() {
    uid = 'alice';
    SharedPreferences.setMockInitialValues({});
    StudyStorage.currentUserId = () => uid;
    installStudyTestAuth();
  });
  tearDown(() => StudyStorage.currentUserId = originalUser);

  Map<String, dynamic> quiz(String id, List<Map<String, dynamic>> answers,
      {String owner = 'alice', String semester = '2026-1', String subject = 'math'}) => {
    'id': id, 'userId': owner, 'semesterCode': semester, 'subjectId': subject,
    'fileName': 'book', 'answers': answers,
  };
  Map<String, dynamic> mc(bool correct) => {'type': 'multiple_choice', 'isCorrect': correct};
  Map<String, dynamic> short(Object? value) => {'type': 'short_answer', 'selfAssessment': value};
  Future<void> seed(List<Map<String, dynamic>> quizzes, [List<Map<String, dynamic>> retries = const []]) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('quiz_results', jsonEncode(quizzes));
    await prefs.setString('quiz_retry_results', jsonEncode(retries));
  }

  test('평가 없음과 객관식 및 주관식 개별 집계를 구분한다', () async {
    await seed([quiz('empty', [short(null)])]);
    expect((await StudyStorage.getIntegratedAchievementStats())['hasData'], false);
    await seed([quiz('objective', [mc(true), mc(false)])]);
    var stats = await StudyStorage.getIntegratedAchievementStats();
    expect([stats['totalCount'], stats['correctCount'], stats['accuracy']], [2, 1, 50.0]);
    expect(stats['shortAnswer']['hasData'], false);
    await seed([quiz('subjective', [short('correct'), short('partial'), short(null)])]);
    stats = await StudyStorage.getIntegratedAchievementStats();
    expect([stats['totalCount'], stats['correctCount'], stats['accuracy']], [2, 1, 50.0]);
    expect(stats['multipleChoice']['hasData'], false);
  });

  test('최초 풀이와 재풀이를 합산하고 같은 기록만 중복 제거하며 저장값을 보존한다', () async {
    final original = quiz('same', [mc(true), short('partial'), short(null), short('correct')]);
    final retry = {'id': 'retry', 'userId': 'alice', 'semesterCode': '2026-1',
      'subjectId': 'math', 'type': 'short_answer', 'selfAssessment': 'correct'};
    await seed([original, original, quiz('another', [mc(false)])], [retry, retry]);
    final before = (await SharedPreferences.getInstance()).getString('quiz_results');
    final stats = await StudyStorage.getIntegratedAchievementStats();
    expect([stats['totalCount'], stats['correctCount'], stats['wrongCount']], [5, 3, 2]);
    expect(stats['multipleChoice']['totalCount'], 2);
    expect(stats['shortAnswer']['totalCount'], 3);
    expect((await SharedPreferences.getInstance()).getString('quiz_results'), before);
  });

  test('동일 ID라도 다른 기록은 합치지 않고 사용자와 학기 및 과목을 분리한다', () async {
    await seed([
      quiz('collision', [mc(true)]), quiz('collision', [mc(false)]),
      quiz('other', [short('correct')], subject: 'science'),
      quiz('semester', [short('correct')], semester: '2025-2'),
      quiz('bob', [mc(true)], owner: 'bob'),
    ]);
    expect((await StudyStorage.getIntegratedAchievementStats(subjectId: 'math', semesterCode: '2026-1'))['totalCount'], 2);
    expect(await StudyStorage.getSubjectAchievementStats(), hasLength(3));
    uid = 'bob';
    expect((await StudyStorage.getIntegratedAchievementStats())['totalCount'], 1);
  });
}
