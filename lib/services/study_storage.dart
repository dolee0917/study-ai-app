import 'dart:convert';
import 'dart:async';
import 'dart:math';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart';
import 'study_auth_session.dart';
import 'question_identity.dart';
import '../models/self_assessment.dart';

class QuestionIdentitySnapshot {
  QuestionIdentitySnapshot(this.index, this.attempts, this.candidates);
  final QuestionIdentityIndex index;
  final List<Map<String, dynamic>> attempts;
  final List<Map<String, dynamic>> candidates;
}

abstract class StudyPreferences {
  Future<String?> getString(String key);
  Future<bool> setString(String key, String value);
}

class _DeviceStudyPreferences implements StudyPreferences {
  SharedPreferences? _instance;

  @override
  Future<String?> getString(String key) async {
    _instance = await SharedPreferences.getInstance();
    return _instance!.getString(key);
  }

  @override
  Future<bool> setString(String key, String value) =>
      _instance!.setString(key, value);
}

class StudyStorage {
  static const int maxCustomReviewQuestionCount = 20;
  // 테스트에서 Firebase 초기화 없이 계정 격리를 검증하기 위한 조회 지점.
  static String? Function() currentUserId = () =>
      FirebaseAuth.instance.currentUser?.uid;

  static const String _storageKey = 'study_notes';
  static Future<void>? _writes;
  static int _pendingWrites = 0;
  static int _lastResultMicros = 0;
  static StudyAuthSession? _authSession;
  static StudyAuthSession get authSession => _authSession ??= StudyAuthSession(
    () => currentUserId(), FirebaseAuth.instance.authStateChanges(),
  );
  static StudyPreferences _preferences = _DeviceStudyPreferences();

  @visibleForTesting
  static void configureForTesting({required StudyAuthSession session,
      StudyPreferences? preferences}) {
    assert(() {
      if (_authSession != null) throw StateError('Reset the test session first.');
      _authSession = session;
      _preferences = preferences ?? _DeviceStudyPreferences();
      return true;
    }());
  }

  @visibleForTesting
  static Future<void> resetForTesting() async {
    if (kReleaseMode) throw StateError('Test configuration is unavailable.');
    if (_pendingWrites != 0) await _writes!;
    _authSession?.dispose();
    _authSession = null;
    _preferences = _DeviceStudyPreferences();
    _writes = null;
  }

  static Future<T> _serializeWrite<T>(Future<T> Function() write) async {
    final previous = _writes;
    final completed = Completer<void>();
    _writes = completed.future;
    _pendingWrites++;
    try {
      if (previous != null) await previous;
      return await write();
    } finally {
      completed.complete();
      _pendingWrites--;
      if (identical(_writes, completed.future)) _writes = null;
    }
  }

  static String _randomId() {
    final random = Random.secure();
    return List.generate(16, (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
  }

  static String createQuestionId() => _randomId();

  static String _createResultId(List<dynamic> records) {
    final existing = records.whereType<Map>().map((record) => record['id']).toSet();
    String id;
    do {
      final now = DateTime.now().microsecondsSinceEpoch;
      _lastResultMicros = now > _lastResultMicros ? now : _lastResultMicros + 1;
      id = '$_lastResultMicros-${_randomId()}';
    } while (existing.contains(id));
    return id;
  }

  static String? normalizeConcept(dynamic value) {
    if (value is! String) return null;
    final normalized = value.trim().replaceAll(RegExp(r'\s+'), ' ');
    return normalized.isEmpty ? null : normalized;
  }

  static List<String> normalizeKeyPoints(dynamic value, {dynamic type}) {
    if (type == 'multiple_choice' || value is! List) return [];
    final points = <String>[];
    for (final item in value) {
      if (item is! String) continue;
      final point = item.trim();
      if (point.isEmpty || points.contains(point)) continue;
      points.add(point);
      if (points.length == 5) break;
    }
    return points;
  }

  static List<Map<String, dynamic>> prepareGeneratedQuestions(List<dynamic> questions) {
    final ids = <String>{};
    return questions.map((item) {
        final question = Map<String, dynamic>.from(item as Map);
        String id;
        do {
          id = createQuestionId();
        } while (!ids.add(id));
        return <String, dynamic>{
          ...question,
          'keyPoints': normalizeKeyPoints(question['keyPoints'], type: question['type']),
          'questionId': id,
          'concept': normalizeConcept(question['concept']),
          'subConcept': normalizeConcept(question['subConcept']),
          'difficulty': normalizeDifficulty(question['difficulty']),
        };
      }).toList();
  }

  static void _checkUser(String? uid) {
    if (currentUserId() != uid) throw StateError('로그인 사용자가 변경되었습니다.');
  }

  static Future<List<Map<String, dynamic>>> loadOwnedNotes() => loadNotes();

  static String noteDisplayName(Map<String, dynamic> note) {
    final name = note['displayName'];
    return name is String && name.trim().isNotEmpty
        ? name : (note['fileName']?.toString() ?? '학습 자료');
  }

  static Future<void> renameNote({required String noteId, required String semesterCode,
      required String subjectId, required String displayName,
      StudyAuthSnapshot? expectedSession}) async {
    final name = displayName.trim();
    if (name.isEmpty) throw ArgumentError('자료명을 입력해주세요.');
    final session = expectedSession ?? authSession.capture();
    authSession.check(session);
    if (session.uid == null) throw StateError('로그인이 필요합니다.');
    await _serializeWrite(() async {
      authSession.check(session);
      final notes = await _loadRawNotes();
      authSession.check(session);
      final matches = notes.where((n) => n['id'] == noteId && n['userId'] == session.uid &&
          n['semesterCode'] == semesterCode && n['subjectId'] == subjectId).toList();
      if (matches.length != 1) throw StateError('학습 자료를 정확히 확인할 수 없습니다.');
      matches.single['displayName'] = name;
      authSession.check(session);
      if (!await _preferences.setString(_storageKey, jsonEncode(notes))) {
        throw StateError('자료명을 저장하지 못했습니다.');
      }
      authSession.check(session);
    });
  }

  // 저장된 학습 노트 목록 불러오기
  static String normalizeDifficulty(dynamic value) =>
      value == 'easy' || value == 'medium' || value == 'hard'
          ? value as String
          : 'unspecified';

  static Future<List<Map<String, dynamic>>> loadNotes() async {
    final uid = currentUserId();
    if (uid == null) return [];
    final notes = await _loadRawNotes();
    _checkUser(uid);
    return notes.where((note) => note['userId'] == uid).map((note) {
      final questions = note['questions'];
      if (questions is! List) return note;
      return <String, dynamic>{
        ...note,
        'questions': questions.map((question) {
          if (question is! Map) return question;
          return <String, dynamic>{...Map<String, dynamic>.from(question), 'difficulty': normalizeDifficulty(question['difficulty']),
            'keyPoints': normalizeKeyPoints(question['keyPoints'], type: question['type'])};
        }).toList(),
      };
    }).toList();
  }

  static Future<List<Map<String, dynamic>>> _loadRawNotes() async {
    final savedData = await _preferences.getString(_storageKey);

    if (savedData == null) {
      return [];
    }

    final decoded = jsonDecode(savedData) as List<dynamic>;

    return decoded
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
  }

  // 새로운 학습 노트 저장하기
  static Future<String> saveNote({
    required String fileName,
    required String summaryText,
    required String originalText,
    List<dynamic> questions = const [],
    String? subjectId,
    String? semesterCode,
    String? noteId,
    String? expectedUserId,
    StudyAuthSnapshot? expectedSession,
    bool appendQuestions = false,
  }) async {
    final session = expectedSession ?? authSession.capture();
    authSession.check(session);
    final uid = session.uid;
    if (uid == null || (expectedUserId != null && expectedUserId != uid)) {
      throw StateError('로그인 사용자를 확인할 수 없습니다.');
    }
    return _serializeWrite(() async {
    authSession.check(session);
    final notes = await _loadRawNotes();

    authSession.check(session);

    final id = noteId ?? DateTime.now().microsecondsSinceEpoch.toString();
    final index = notes.indexWhere((note) => note['id'] == id);
    if (appendQuestions && index == -1) {
      throw StateError('기존 학습 노트를 찾을 수 없습니다.');
    }
    if (index != -1 && notes[index]['userId'] != uid) {
      throw StateError('다른 사용자 또는 소유자가 없는 학습 노트는 변경할 수 없습니다.');
    }
    if (index != -1 &&
        (notes[index]['fileName'] != fileName ||
            notes[index]['semesterCode'] != semesterCode ||
            notes[index]['subjectId'] != subjectId ||
            notes[index]['originalText'] != originalText ||
            notes[index]['summaryText'] != summaryText)) {
      throw StateError('학습 노트 식별 정보가 일치하지 않습니다.');
    }
    final existingQuestions = index == -1 ? null : notes[index]['questions'];
    if (appendQuestions && existingQuestions is! List) {
      throw StateError('기존 문제 목록을 확인할 수 없습니다.');
    }
    final mergedQuestions = <dynamic>[
      if (appendQuestions) ...existingQuestions as List,
    ];
    final seen = <String>{};
    String questionKey(dynamic item) => item is Map
        ? (item['question']?.toString() ?? '').trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase()
        : '';
    if (appendQuestions) {
      for (final item in mergedQuestions) {
        final key = questionKey(item);
        if (key.isNotEmpty) seen.add(key);
      }
    }
    for (final item in questions) {
      final key = questionKey(item);
      if (!appendQuestions || key.isEmpty || seen.add(key)) {
        mergedQuestions.add(item is Map && item['questionId'] is String &&
            (item['questionId'] as String).isNotEmpty ? {...item, 'noteId': id} : item);
      }
    }
    final newNote = {
      if (index != -1) ...notes[index],
      'id': id,
      'userId': uid,
      'fileName': fileName,
      'summaryText': summaryText,
      'originalText': originalText,
      'questions': mergedQuestions,
      'subjectId': subjectId,
      'semesterCode': semesterCode,
      'createdAt': index == -1
          ? DateTime.now().toIso8601String()
          : notes[index]['createdAt'],
    };

    if (index == -1) {
      notes.insert(0, newNote);
    } else {
      notes[index] = newNote;
    }

    authSession.check(session);
    final success = await _preferences.setString(_storageKey, jsonEncode(notes));
    authSession.check(session);

    if (!success) {
      throw Exception('학습 노트를 저장하지 못했습니다.');
    }
    return id;
    });
  }

  static Future<String> findExistingNoteId({
    required String fileName,
    required String summaryText,
    required String originalText,
    String? subjectId,
    String? semesterCode,
  }) async {
    final uid = currentUserId();
    final notes = await loadOwnedNotes();
    _checkUser(uid);
    final matches = notes.where((note) =>
        note['fileName'] == fileName && note['summaryText'] == summaryText &&
        note['originalText'] == originalText && note['subjectId'] == subjectId &&
        note['semesterCode'] == semesterCode).toList();
    if (matches.length != 1 || matches.single['id'] is! String ||
        (matches.single['id'] as String).isEmpty) {
      throw StateError('기존 학습 노트를 정확히 구분할 수 없습니다.');
    }
    return matches.single['id'] as String;
  }
  

  // 복습문제 풀이 결과 저장
  static Future<void> saveQuizResult({
    required String fileName,
    required List<Map<String, dynamic>> answers,
    required int correctCount,
    String? subjectId,
    String? semesterCode,
    String? expectedUserId,
    StudyAuthSnapshot? expectedSession,
  }) async {
    final session = expectedSession ?? authSession.capture();
    authSession.check(session);
    final uid = session.uid;
    if (uid == null) throw StateError('로그인이 필요합니다.');
    if (expectedUserId != null && expectedUserId != uid) {
      throw StateError('풀이 중 로그인 사용자가 변경되었습니다.');
    }
    await _serializeWrite(() async {
    authSession.check(session);
    // 기존 복습 결과 불러오기
    final savedData = await _preferences.getString('quiz_results');
    authSession.check(session);

    List<dynamic> results = [];

    if (savedData != null) {
      results = jsonDecode(savedData) as List<dynamic>;
    }

    // 새로운 복습 결과
    final newResult = {
      'userId': uid,
      'id': _createResultId(results),
      'fileName': fileName,
      'answers': answers.map((answer) => {...answer,
        if (answer['type'] == 'short_answer' && answer['selfAssessment'] == 'partial') 'selfAssessment': 'incorrect',
        'keyPoints': normalizeKeyPoints(answer['keyPoints'], type: answer['type'])}).toList(),
      'correctCount': correctCount,
      'totalQuestions': answers.length,
      'subjectId': subjectId,
      'semesterCode': semesterCode,
      'createdAt': DateTime.now().toIso8601String(),
    };

    // 최신 결과가 맨 위에 표시되도록 저장
    results.insert(0, newResult);

    authSession.check(session);
    final success = await _preferences.setString('quiz_results', jsonEncode(results));
    authSession.check(session);

    if (!success) {
      throw Exception('복습 결과를 저장하지 못했습니다.');
    }
    });
  }

  // 저장된 복습 결과 목록 불러오기
  static Future<List<Map<String, dynamic>>> loadQuizResults() async {
    final results = await _owned('quiz_results');
    return results.map((result) {
      final answers = result['answers'];
      if (answers is! List) return result;
      return <String, dynamic>{...result, 'answers': answers.map((answer) {
        if (answer is! Map) return answer;
        return {...answer, 'keyPoints': normalizeKeyPoints(answer['keyPoints'], type: answer['type'])};
      }).toList()};
    }).toList();
  }

  /// Returns only the current user's retry records without changing them.
  static Future<List<Map<String, dynamic>>> loadQuizRetryResults() =>
      _owned('quiz_retry_results');

  static Future<void> saveRetryResult({
    required String question,
    required String userAnswer,
    required String correctAnswer,
    required bool? isCorrect,
    SelfAssessment? selfAssessment,
    String? subjectId,
    String? semesterCode,
    String? fileName,
    String reviewType = 'wrong_answer_retry',
    Map<String, dynamic>? questionMetadata,
    String? expectedUserId,
    StudyAuthSnapshot? expectedSession,
  }) async {
    final isShortAnswer = questionMetadata?['type'] == 'short_answer';
    if (isShortAnswer ? (isCorrect != null || selfAssessment == null)
        : (isCorrect == null || selfAssessment != null)) {
      throw ArgumentError('문제 유형과 평가 결과가 일치하지 않습니다.');
    }
    final session = expectedSession ?? authSession.capture();
    authSession.check(session);
    final uid = session.uid;
    if (uid == null) throw StateError('로그인이 필요합니다.');
    if (expectedUserId != null && expectedUserId != uid) {
      throw StateError('풀이 중 로그인 사용자가 변경되었습니다.');
    }
    await _serializeWrite(() async {
    authSession.check(session);
    const storageKey = 'quiz_retry_results';

    final savedData = await _preferences.getString(storageKey);
    authSession.check(session);

    final List<dynamic> results = savedData == null
        ? []
        : jsonDecode(savedData) as List<dynamic>;

    final newResult = {
      'userId': uid,
      'id': _createResultId(results),
      'question': question,
      'userAnswer': userAnswer,
      'correctAnswer': correctAnswer,
      'isCorrect': isCorrect,
      if (selfAssessment != null) 'selfAssessment': selfAssessment.storageValue,
      'reviewType': reviewType,
      'subjectId': subjectId,
      'semesterCode': semesterCode,
      'fileName': fileName,
      'createdAt': DateTime.now().toIso8601String(),
      for (final key in ['questionId', 'noteId', 'concept', 'subConcept',
        'difficulty', 'type', 'options', 'explanation'])
        if (questionMetadata != null && questionMetadata.containsKey(key))
          key: questionMetadata[key],
      if (questionMetadata != null && questionMetadata.containsKey('keyPoints'))
        'keyPoints': normalizeKeyPoints(questionMetadata['keyPoints'], type: questionMetadata['type']),
    };

    results.insert(0, newResult);

    authSession.check(session);
    final success = await _preferences.setString(storageKey, jsonEncode(results));
    authSession.check(session);

    if (!success) {
      throw Exception('재풀이 결과를 저장하지 못했습니다.');
    }
    });
  }

  // 동일 문제의 연속 정답 횟수 계산
  static Future<List<Map<String, dynamic>>> _owned(String key) async {
    final uid = currentUserId();
    if (uid == null) return [];
    final raw = await _preferences.getString(key);
    _checkUser(uid);
    if (raw == null) return [];
    final decoded = jsonDecode(raw);
    if (decoded is! List) throw FormatException('$key: 목록 형식 오류');
    return decoded
        .map((a) => Map<String, dynamic>.from(a as Map))
        .where((a) => a['userId'] == uid)
        .toList();
  }

  // 오답 노트와 동일한 식별 기준. 구분자가 들어간 문자열도 안전하다.
  static String _key(Map<String, dynamic> a) => jsonEncode([
    a['semesterCode'],
    a['subjectId'],
    a['fileName'],
    a['question'],
  ]);

  static Future<List<Map<String, dynamic>>> _attempts() async {
    final uid = currentUserId();
    if (uid == null) return [];
    final quizzes = await loadQuizResults();
    _checkUser(uid);
    final retries = await _owned('quiz_retry_results');
    _checkUser(uid);
    return [
      for (final q in quizzes)
        for (final a in (q['answers'] as List<dynamic>? ?? []))
          {...q, ...Map<String, dynamic>.from(a as Map), 'isRetry': false},
      // 기존 재풀이는 객관식만 지원하며 type을 저장하지 않았다.
      for (final r in retries)
        {...r, 'reviewType': r['reviewType'] ?? 'wrong_answer_retry',
          'type': r['type'] ?? 'multiple_choice', 'isRetry': true},
        ].where((a) {
      final subjectId = a['subjectId']?.toString().trim();
      final semesterCode = a['semesterCode']?.toString().trim();

      return a['type'] == 'multiple_choice' &&
          subjectId != null &&
          subjectId.isNotEmpty &&
          semesterCode != null &&
          semesterCode.isNotEmpty;
    }).toList();
  }

  static Future<QuestionIdentitySnapshot> questionIdentitySnapshot() async {
    final uid = currentUserId();
    if (uid == null) return QuestionIdentitySnapshot(QuestionIdentityIndex([]), [], []);
    final notes = await loadOwnedNotes();
    _checkUser(uid);
    final quizzes = await loadQuizResults();
    _checkUser(uid);
    final retries = await loadQuizRetryResults();
    _checkUser(uid);
    final attempts = <Map<String, dynamic>>[
      for (final result in quizzes)
        for (final answer in (result['answers'] as List<dynamic>? ?? []))
          {...result, ...Map<String, dynamic>.from(answer as Map), 'isRetry': false},
      for (final retry in retries)
        {...retry, 'type': retry['type'] ?? 'multiple_choice',
          'reviewType': retry['reviewType'] ?? 'wrong_answer_retry', 'isRetry': true},
    ];
    final candidates = <Map<String, dynamic>>[
      for (final note in notes)
        for (final item in (note['questions'] is List ? note['questions'] as List : []))
          if (item is Map)
            {...Map<String, dynamic>.from(item), 'userId': uid,
              'semesterCode': note['semesterCode'], 'subjectId': note['subjectId'],
              'fileName': note['fileName'], 'noteId': item['noteId'] ?? note['id'],
              'correctAnswer': item['answer'] ?? item['correctAnswer']},
    ];
    _checkUser(uid);
    return QuestionIdentitySnapshot(QuestionIdentityIndex([...candidates, ...attempts]), attempts, candidates);
  }

  static Map<String, dynamic> _stats(List<Map<String, dynamic>> data) {
    final correct = data.where((a) => a['isCorrect'] == true).length;
    return {
      'totalCount': data.length,
      'correctCount': correct,
      'wrongCount': data.length - correct,
      'hasData': data.isNotEmpty,
      'accuracy': data.isEmpty ? 0.0 : correct / data.length * 100,
    };
  }

  // Keep the legacy objective statistics unchanged; this view counts only
  // evaluated attempts and recognizes exact duplicate stored records.
  static Future<List<Map<String, dynamic>>> _achievementAttempts() async {
    final uid = currentUserId();
    if (uid == null) return [];
    final quizzes = await loadQuizResults();
    _checkUser(uid);
    final retries = await loadQuizRetryResults();
    _checkUser(uid);
    final seen = <String>{};
    final attempts = <Map<String, dynamic>>[];
    void add(Map<String, dynamic> record, String source, int index,
        Map<String, dynamic> answer) {
      final id = record['id']?.toString() ?? '';
      if (id.isNotEmpty && !seen.add(jsonEncode([source, id, index, record]))) return;
      final attempt = {...record, ...answer};
      final type = attempt['type'] ?? (source == 'retry' ? 'multiple_choice' : null);
      final subject = attempt['subjectId']?.toString().trim() ?? '';
      final semester = attempt['semesterCode']?.toString().trim() ?? '';
      if (subject.isEmpty || semester.isEmpty) return;
      final bool? correct;
      if (type == 'multiple_choice') {
        correct = attempt['isCorrect'] is bool ? attempt['isCorrect'] as bool : null;
      } else if (type == 'short_answer') {
        correct = SelfAssessment.parse(attempt['selfAssessment'])?.isFullyCorrect;
      } else {
        return;
      }
      if (correct != null) attempts.add({...attempt, 'type': type, 'isCorrect': correct});
    }
    for (final quiz in quizzes) {
      final answers = quiz['answers'];
      if (answers is! List) continue;
      for (var i = 0; i < answers.length; i++) {
        if (answers[i] is Map) add(quiz, 'quiz', i, Map<String, dynamic>.from(answers[i] as Map));
      }
    }
    for (final retry in retries) {
      add(retry, 'retry', 0, retry);
    }
    return attempts;
  }

  static Map<String, dynamic> _achievementStats(List<Map<String, dynamic>> attempts) => {
    ..._stats(attempts),
    'multipleChoice': _stats(attempts.where((a) => a['type'] == 'multiple_choice').toList()),
    'shortAnswer': _stats(attempts.where((a) => a['type'] == 'short_answer').toList()),
  };

  static Future<Map<String, dynamic>> getIntegratedAchievementStats({
    String? subjectId, String? semesterCode,
  }) async {
    final uid = currentUserId();
    final attempts = await _achievementAttempts();
    _checkUser(uid);
    return _achievementStats(attempts.where((a) =>
      (subjectId == null || a['subjectId'] == subjectId) &&
      (semesterCode == null || a['semesterCode'] == semesterCode)).toList());
  }

  static Future<List<Map<String, dynamic>>> getSubjectAchievementStats() async {
    final uid = currentUserId();
    final attempts = await _achievementAttempts();
    _checkUser(uid);
    final groups = <String, List<Map<String, dynamic>>>{};
    for (final attempt in attempts) {
      groups.putIfAbsent(jsonEncode([attempt['semesterCode'], attempt['subjectId']]), () => []).add(attempt);
    }
    return [for (final group in groups.values) {
      'subjectId': group.first['subjectId'], 'semesterCode': group.first['semesterCode'],
      ..._achievementStats(group),
    }];
  }

  static Future<Map<String, dynamic>> getMultipleChoiceStats({
    String? subjectId,
    String? semesterCode,
  }) async {
    final uid = currentUserId();
    final attempts = await _attempts();
    _checkUser(uid);
    return _stats(
    attempts
        .where(
          (a) =>
              (subjectId == null || a['subjectId'] == subjectId) &&
              (semesterCode == null || a['semesterCode'] == semesterCode),
        )
        .toList(),
    );
  }

  static Future<double> getMultipleChoiceAccuracy({
    String? subjectId,
    String? semesterCode,
  }) async {
    final uid = currentUserId();
    final stats = await getMultipleChoiceStats(
            subjectId: subjectId,
            semesterCode: semesterCode,
          );
    _checkUser(uid);
    return stats['accuracy'] as double;
  }

  static Future<List<Map<String, dynamic>>> getSubjectAccuracyStats() async {
    final uid = currentUserId();
    final groups = <String, List<Map<String, dynamic>>>{};
    final attempts = await _attempts();
    _checkUser(uid);
    for (final a in attempts) {
      groups
          .putIfAbsent(
            jsonEncode([a['semesterCode'], a['subjectId']]),
            () => [],
          )
          .add(a);
    }
    return [
      for (final g in groups.values)
        {
          'subjectId': g.first['subjectId'],
          'semesterCode': g.first['semesterCode'],
          ..._stats(g),
        },
    ];
  }

  static Future<List<Map<String, dynamic>>> getQuestionAnalysis() async {
    final uid = currentUserId();
    final groups = <String, List<Map<String, dynamic>>>{};
    final snapshot = await questionIdentitySnapshot();
    _checkUser(uid);
    for (final a in snapshot.attempts) {
      if ((a['type'] != 'multiple_choice' && a['type'] != 'short_answer') || a['subjectId'] is! String ||
          (a['subjectId'] as String).trim().isEmpty || a['semesterCode'] is! String ||
          (a['semesterCode'] as String).trim().isEmpty) {
        continue;
      }
      final file = a['fileName'];
      final question = a['question'];
      if (file is! String || file.trim().isEmpty ||
          question is! String || question.trim().isEmpty) {
        continue;
      }
      final result = snapshot.index.resolve(a);
      if (result.status != IdentityStatus.resolved) continue;
      groups.putIfAbsent(result.key!, () => []).add(a);
    }
    if (currentUserId() != uid) throw StateError('로그인 사용자가 변경되었습니다.');
    return groups.entries.map((entry) {
      final g = entry.value;
      bool? outcome(Map<String, dynamic> a) {
        if (a['type'] == 'short_answer') {
          return SelfAssessment.parse(a['selfAssessment'])?.isFullyCorrect;
        }
        return a['isCorrect'] is bool ? a['isCorrect'] as bool : null;
      }
      final wrong = g.where((a) => outcome(a) == false).length;
      final sorted = g.asMap().entries.toList()
        ..sort((a, b) {
          final at = DateTime.tryParse(a.value['createdAt']?.toString() ?? '');
          final bt = DateTime.tryParse(b.value['createdAt']?.toString() ?? '');
          if (at == null && bt != null) return -1;
          if (at != null && bt == null) return 1;
          final order = at == null ? 0 : at.compareTo(bt!);
          if (order != 0) return order;
          final source = (a.value['isRetry'] == true ? 1 : 0)
              .compareTo(b.value['isRetry'] == true ? 1 : 0);
          if (source != 0) return source;
          final idOrder = (a.value['id']?.toString() ?? '')
              .compareTo(b.value['id']?.toString() ?? '');
          return idOrder != 0 ? idOrder : b.key.compareTo(a.key);
        });
      var streak = 0;
      var hasWrong = false;
      for (final a in sorted) {
        if (outcome(a.value) == false) {
          hasWrong = true;
          streak = 0;
        } else if (outcome(a.value) == true && hasWrong) {
          streak++;
        }
      }
      final status = hasWrong && streak >= 2
          ? '해제'
          : wrong > 0 && streak == 1
          ? '개선 중'
          : wrong >= 2
          ? '취약'
          : wrong == 1
          ? '복습 필요'
          : '정상';
      return <String, dynamic>{
        ...g.first,
        'identityKey': entry.key,
        'wrongCount': wrong,
        'assessedCount': g.where((a) => outcome(a) != null).length,
        'consecutiveCorrect': streak,
        'status': status,
      };
    }).toList();
  }

    // 취약 문제 해소율 계산
  static Future<Map<String, dynamic>> getWeakQuestionResolutionStats() async {
    final uid = currentUserId();
    final questions = await getQuestionAnalysis();
    _checkUser(uid);

    // 한 번이라도 오답이 발생한 고유 문제
    final weakQuestions = questions
        .where((q) => (q['wrongCount'] as int) > 0)
        .toList();

    // 현재 취약 상태가 해제된 문제
    final resolvedCount = weakQuestions
        .where((q) => q['status'] == '해제')
        .length;

    final totalWeakCount = weakQuestions.length;

    final resolutionRate = totalWeakCount == 0
        ? 0.0
        : resolvedCount / totalWeakCount * 100;

    return {
      'totalWeakCount': totalWeakCount,
      'resolvedCount': resolvedCount,
      'remainingWeakCount': totalWeakCount - resolvedCount,
      'resolutionRate': resolutionRate,
    };
  }

  static Future<Map<String, dynamic>> getSubjectWeakQuestionStats({
    required String semesterCode,
    required String subjectId,
  }) async {
    final uid = currentUserId();
    final questions = await getQuestionAnalysis();
    _checkUser(uid);
    final weakQuestions = questions.where(
      (question) =>
          question['semesterCode'] == semesterCode &&
          question['subjectId'] == subjectId &&
          (question['wrongCount'] as int) > 0,
    );
    final totalWeakCount = weakQuestions.length;
    final resolvedCount =
        weakQuestions.where((question) => question['status'] == '해제').length;

    return {
      'totalWeakCount': totalWeakCount,
      'resolvedCount': resolvedCount,
      'remainingWeakCount': totalWeakCount - resolvedCount,
      'resolutionRate': totalWeakCount == 0
          ? 0.0
          : resolvedCount / totalWeakCount * 100,
    };
  }



  static Future<List<Map<String, dynamic>>> getRecommendedReviewQuestions({
    required String semesterCode,
    required String subjectId,
    required int limit,
    String? difficulty,
  }) => _getRecommendedReviewQuestions(
    semesterCode: semesterCode, subjectId: subjectId, limit: limit,
    difficulty: difficulty,
  );

  static Future<int> getRecommendedReviewQuestionCount({
    required String semesterCode,
    required String subjectId,
    String? difficulty,
  }) async {
    final uid = currentUserId();
    final questions = await _getRecommendedReviewQuestions(
    semesterCode: semesterCode, subjectId: subjectId, difficulty: difficulty,
    );
    _checkUser(uid);
    return questions.length;
  }

  static Future<List<Map<String, dynamic>>> _getRecommendedReviewQuestions({
    required String semesterCode,
    required String subjectId,
    int? limit,
    String? difficulty,
  }) async {
    final uid = currentUserId();
    if (difficulty != null && difficulty != 'all' &&
        difficulty != 'easy' && difficulty != 'medium' && difficulty != 'hard') {
      throw ArgumentError.value(difficulty, 'difficulty');
    }
    if (limit != null && limit <= 0) return [];
    if (uid == null) return [];
    final notes = await loadOwnedNotes();
    _checkUser(uid);
    final candidates = <String, List<Map<String, dynamic>>>{};
    final snapshot = await questionIdentitySnapshot();
    _checkUser(uid);
    for (var index = 0; index < notes.length; index++) {
      final note = notes[index];
      final fileName = note['fileName'];
      final questions = note['questions'];
      if (note['semesterCode'] != semesterCode || note['subjectId'] != subjectId ||
          fileName is! String || fileName.trim().isEmpty || questions is! List) {
        continue;
      }
      for (final item in questions) {
        if (item is! Map || (item['type'] != 'multiple_choice' && item['type'] != 'short_answer')) continue;
        final question = item['question'];
        if (question is! String || question.trim().isEmpty) continue;
        final historyKey = _key({'semesterCode': semesterCode, 'subjectId': subjectId,
          'fileName': fileName, 'question': question});
        final options = item['type'] == 'short_answer' ? <dynamic>[] : item['options'];
        final answer = item['answer'];
        final correct = answer is String && answer.trim().isNotEmpty
            ? answer
            : item['correctAnswer'];
        if (options is! List || correct is! String || correct.trim().isEmpty ||
            (item['type'] == 'multiple_choice' && (options.isEmpty ||
            options.any((option) => option is! String || option.trim().isEmpty) ||
            !options.any((option) => (option as String).trim() == correct.trim())))) {
          continue;
        }
        final noteKey = jsonEncode([historyKey, item['type'], options, correct]);
        final origin = jsonEncode([note['id']?.toString() ?? '', index]);
        final normalizedDifficulty = normalizeDifficulty(item['difficulty']);
        if (difficulty != null && difficulty != 'all' && normalizedDifficulty != difficulty) continue;
        candidates.putIfAbsent(noteKey, () => []).add({
          'question': question,
          'options': List<dynamic>.from(options),
          'correctAnswer': correct,
          'explanation': item['explanation'] is String ? item['explanation'] : '',
          'keyPoints': normalizeKeyPoints(item['keyPoints'], type: item['type']),
          'difficulty': normalizedDifficulty,
          'type': item['type'], 'userId': uid, '_origin': origin,
          'fileName': fileName,
          'semesterCode': semesterCode,
          'subjectId': subjectId,
          if (item.containsKey('questionId')) 'questionId': item['questionId'],
          if (item.containsKey('noteId')) 'noteId': item['noteId']
          else if (note['id'] is String) 'noteId': note['id'],
          if (item.containsKey('concept')) 'concept': item['concept'],
          if (item.containsKey('subConcept')) 'subConcept': item['subConcept'],
          });
      }
    }

    final histories = <String, Map<String, dynamic>>{
      for (final item in await getQuestionAnalysis()) item['identityKey'] as String: item,
    };
    if (currentUserId() != uid) throw StateError('로그인 사용자가 변경되었습니다.');
    Map<String, dynamic>? history(Map<String, dynamic> candidate) {
      final result = snapshot.index.resolve(candidate);
      return result.status == IdentityStatus.resolved ? histories[result.key] : null;
    }
    int priority(Map<String, dynamic>? item) {
      if (item == null || item['assessedCount'] == 0) return 0;
      if (item['status'] == '해제') return 3;
      if ((item['wrongCount'] as int) > 0) return 1;
      return 2;
    }
    int compareCandidates(Map<String, dynamic> a, Map<String, dynamic> b) {
      final ah = history(a);
      final bh = history(b);
      final order = priority(ah).compareTo(priority(bh));
      if (order != 0) return order;
      final wrong = ((bh?['wrongCount'] as int?) ?? 0).compareTo((ah?['wrongCount'] as int?) ?? 0);
      if (wrong != 0) return wrong;
      final streak = ((ah?['consecutiveCorrect'] as int?) ?? 0).compareTo((bh?['consecutiveCorrect'] as int?) ?? 0);
      return streak != 0 ? streak : (a['_origin'] as String).compareTo(b['_origin'] as String);
    }
    final ranked = candidates.entries.map((entry) {
      entry.value.sort(compareCandidates);
      return MapEntry(entry.key, entry.value.first);
    }).toList();
    ranked.sort((a, b) {
      final ah = history(a.value);
      final bh = history(b.value);
      final order = priority(ah).compareTo(priority(bh));
      if (order != 0) return order;
      final wrong = ((bh?['wrongCount'] as int?) ?? 0)
          .compareTo((ah?['wrongCount'] as int?) ?? 0);
      if (wrong != 0) return wrong;
      final streak = ((ah?['consecutiveCorrect'] as int?) ?? 0)
          .compareTo((bh?['consecutiveCorrect'] as int?) ?? 0);
      return streak != 0 ? streak : a.key.compareTo(b.key);
    });
    final selected = limit == null ? ranked : ranked.take(limit);
    return selected.map((entry) => {...entry.value}..remove('_origin')).toList();
  }

  static int calculateTodayReviewCount({
    required int remainingWeakCount,
    required int daysUntilExam,
  }) {
    if (remainingWeakCount <= 0 || daysUntilExam < 0) return 0;

    final count = daysUntilExam <= 1
        ? remainingWeakCount
        : remainingWeakCount ~/ daysUntilExam +
            (remainingWeakCount % daysUntilExam == 0 ? 0 : 1);
    return count > 10 ? 10 : count;
  }

  static int calculateTodayRecommendedCount({
    required int availableQuestionCount,
    required int daysUntilExam,
  }) => calculateTodayReviewCount(
    remainingWeakCount: availableQuestionCount,
    daysUntilExam: daysUntilExam,
  );

  static Future<Map<String, dynamic>> _find({
    required String question,
    String? subjectId,
    String? semesterCode,
    String? fileName,
    String? questionId,
    String? noteId,
    String? correctAnswer,
    List<dynamic>? options,
  }) async {
    final uid = currentUserId();
    final key = _key({
      'question': question,
      'subjectId': subjectId,
      'semesterCode': semesterCode,
      'fileName': fileName,
    });
    final snapshot = await questionIdentitySnapshot();
    _checkUser(uid);
    final identity = snapshot.index.resolve({'userId': uid, 'question': question,
      'subjectId': subjectId, 'semesterCode': semesterCode, 'fileName': fileName,
      'type': 'multiple_choice', 'questionId': questionId, 'noteId': noteId,
      'correctAnswer': correctAnswer, 'options': options});
    if (identity.status != IdentityStatus.resolved) {
      final exists = [...snapshot.attempts, ...snapshot.candidates]
          .any((a) => a['type'] == 'multiple_choice' && _key(a) == key);
      return {'wrongCount': 0, 'consecutiveCorrect': 0,
        'status': exists ? '판정 보류' : '정상'};
    }
    final matches = (await getQuestionAnalysis()).where((a) => a['identityKey'] == identity.key);
    _checkUser(uid);
    if (matches.isNotEmpty) return matches.first;
    return {'wrongCount': 0, 'consecutiveCorrect': 0, 'status': '정상'};
  }

  static Future<int> getQuestionWrongCount({
    required String question,
    String? subjectId,
    String? semesterCode,
    String? fileName,
  }) async {
    final uid = currentUserId();
    final result = await _find(
            question: question,
            subjectId: subjectId,
            semesterCode: semesterCode,
            fileName: fileName,
          );
    _checkUser(uid);
    return result['wrongCount'] as int;
  }

  static Future<int> getConsecutiveCorrectCount({
    required String question,
    String? subjectId,
    String? semesterCode,
    String? fileName,
    String? questionId,
    String? noteId,
    String? correctAnswer,
    List<dynamic>? options,
  }) async {
    final uid = currentUserId();
    final result = await _find(
            question: question,
            subjectId: subjectId,
            semesterCode: semesterCode,
            fileName: fileName,
            questionId: questionId, noteId: noteId, correctAnswer: correctAnswer, options: options,
          );
    _checkUser(uid);
    return result['consecutiveCorrect'] as int;
  }

  static Future<String> getQuestionLearningStatus({
    required String question,
    String? subjectId,
    String? semesterCode,
    String? fileName,
  }) async {
    final uid = currentUserId();
    final result = await _find(
            question: question,
            subjectId: subjectId,
            semesterCode: semesterCode,
            fileName: fileName,
          );
    _checkUser(uid);
    return result['status'] as String;
  }
}
