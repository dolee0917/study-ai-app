import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:study_ai_app/models/self_assessment.dart';
import 'package:study_ai_app/screens/wrong_answer_retry_screen.dart';
import 'package:study_ai_app/services/study_storage.dart';

import 'study_test_support.dart';

class _User implements User {
  _User(this.uid);
  @override
  final String uid;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _DelayedPreferences implements StudyPreferences {
  String? raw;
  bool fail = false;
  int writes = 0;
  Completer<void>? gate;
  Completer<void>? started;
  @override
  Future<String?> getString(String key) async => raw;
  @override
  Future<bool> setString(String key, String value) async {
    writes++;
    if (started != null && !started!.isCompleted) started!.complete();
    if (gate != null) await gate!.future;
    if (fail) return false;
    raw = value;
    return true;
  }
}

void main() {
  final originalUser = StudyStorage.currentUserId;
  late String? uid;
  late StreamController<User?> events;
  late _DelayedPreferences delayed;
  const question = <String, dynamic>{
    'type': 'short_answer', 'question': '서술 문제', 'correctAnswer': '모범 답안',
    'keyPoints': ['핵심'], 'explanation': '자세한 해설', 'questionId': 'q1',
    'noteId': 'n1', 'concept': '개념', 'subConcept': '세부', 'difficulty': 'hard',
    'subjectId': 'math', 'semesterCode': '2026-1', 'fileName': 'book',
  };
  setUp(() {
    uid = 'alice';
    delayed = _DelayedPreferences();
    SharedPreferences.setMockInitialValues({});
    StudyStorage.currentUserId = () => uid;
    events = installStudyTestAuth(preferences: delayed);
    addTearDown(() { if (delayed.gate != null && !delayed.gate!.isCompleted) delayed.gate!.complete(); });
  });
  tearDown(() => StudyStorage.currentUserId = originalUser);

  Future<void> open(WidgetTester tester, {VoidCallback? completed}) async {
    await tester.pumpWidget(MaterialApp(home: WrongAnswerRetryScreen(
      question: question, onCompleted: completed ?? () {})));
  }
  Future<void> tap(WidgetTester tester, String text) async {
    final target = find.text(text);
    await tester.ensureVisible(target);
    await tester.tap(target);
    await tester.pumpAndSettle();
  }
  Future<void> submit(WidgetTester tester) async {
    await tester.enterText(find.byType(TextField), '내 답안');
    await tester.pump();
    await tap(tester, '답안 제출');
  }

  testWidgets('제출 전 모범답안 비공개, 제출 후 평가 필수', (tester) async {
    await open(tester);
    expect(find.text('모범 답안'), findsNothing);
    expect(find.text('• 핵심'), findsNothing);
    expect(find.text('자세한 해설'), findsNothing);
    await submit(tester);
    expect(find.text('모범 답안'), findsWidgets);
    expect(find.text('• 핵심'), findsOneWidget);
    expect(find.text('자세한 해설'), findsOneWidget);
    expect(tester.widget<ElevatedButton>(find.widgetWithText(ElevatedButton, '재풀이 완료')).onPressed, isNull);
    expect(delayed.writes, 0);
  });

  for (final entry in [('정답 · 1점', 'correct'), ('오답 · 0점', 'incorrect')]) {
    testWidgets('${entry.$2} 평가 저장과 메타데이터 복원', (tester) async {
      var completed = 0;
      await open(tester, completed: () => completed++);
      await submit(tester);
      await tap(tester, entry.$1);
      await tap(tester, '재풀이 완료');
      expect(completed, 1);
      final raw = (jsonDecode(delayed.raw!) as List).single;
      expect(raw['selfAssessment'], entry.$2);
      expect(raw['isCorrect'], isNull);
      expect(raw['type'], 'short_answer');
      expect(raw['userAnswer'], '내 답안');
      expect(raw['userId'], 'alice');
      expect(raw['reviewType'], 'wrong_answer_retry');
      expect(DateTime.tryParse(raw['createdAt']), isNotNull);
      for (final key in ['questionId', 'noteId', 'concept', 'subConcept', 'difficulty',
        'keyPoints', 'explanation', 'subjectId', 'semesterCode', 'fileName', 'question', 'correctAnswer']) {
        expect(raw[key], question[key]);
      }
      final loaded = (await StudyStorage.loadQuizRetryResults()).single;
      expect(SelfAssessment.parse(loaded['selfAssessment'])!.score,
        SelfAssessment.parse(entry.$2)!.score);
      expect((await StudyStorage.getMultipleChoiceStats())['totalCount'], 0);
      expect((await StudyStorage.questionIdentitySnapshot()).index.resolve(loaded).key, isNotNull);
    });
  }

  testWidgets('저장 전 평가 변경과 저장 중 중복 요청을 차단한다', (tester) async {
    delayed.gate = Completer<void>();
    delayed.started = Completer<void>();
    await open(tester);
    await submit(tester);
    await tap(tester, '정답 · 1점');
    expect(find.text('부분 정답 · 0.5점'), findsNothing);
    await tap(tester, '오답 · 0점');
    final dynamic state = tester.state(find.byType(WrongAnswerRetryScreen));
    await tester.ensureVisible(find.text('재풀이 완료'));
    await tester.tap(find.text('재풀이 완료'));
    await tester.pump();
    expect(delayed.started!.isCompleted, isTrue);
    expect(tester.widget<ElevatedButton>(find.widgetWithText(ElevatedButton, '저장 중...')).onPressed, isNull);
    final group = tester.widget<RadioGroup<SelfAssessment>>(find.byType(RadioGroup<SelfAssessment>));
    group.onChanged(SelfAssessment.correct);
    expect(group.groupValue, SelfAssessment.incorrect);
    expect(delayed.writes, 1);
    delayed.gate!.complete();
    await tester.pumpAndSettle();
    expect((jsonDecode(delayed.raw!) as List).single['selfAssessment'], 'incorrect');
    expect(state.mounted, isTrue);
  });

  testWidgets('저장 실패 후 선택을 변경해 재시도한다', (tester) async {
    delayed.fail = true;
    await open(tester);
    await submit(tester);
    await tap(tester, '정답 · 1점');
    await tap(tester, '재풀이 완료');
    expect(find.text('재풀이 결과를 저장하지 못했습니다.'), findsOneWidget);
    expect(delayed.raw, isNull);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    delayed.fail = false;
    await tap(tester, '오답 · 0점');
    await tap(tester, '재풀이 완료');
    expect(delayed.writes, 2);
    expect((jsonDecode(delayed.raw!) as List).single['selfAssessment'], 'incorrect');
  });

  testWidgets('세션이 변경되면 주관식 재풀이 저장을 차단한다', (tester) async {
    await open(tester);
    await submit(tester);
    await tap(tester, '정답 · 1점');
    uid = 'bob';
    events.add(_User('bob'));
    await tester.pump();
    expect(find.textContaining('로그인 사용자가 변경되었습니다.'), findsOneWidget);
    expect(delayed.raw, isNull);
  });
}
