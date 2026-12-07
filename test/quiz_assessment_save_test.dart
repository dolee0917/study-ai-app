import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_ai_app/models/self_assessment.dart';
import 'package:study_ai_app/screens/quiz_screen.dart';
import 'package:study_ai_app/services/study_storage.dart';

import 'study_test_support.dart';

class DelayedPreferences implements StudyPreferences {
  final gate = Completer<void>();
  final started = Completer<void>();
  String? data;
  int writes = 0;
  bool fail = false;

  @override
  Future<String?> getString(String key) async => data;

  @override
  Future<bool> setString(String key, String value) async {
    writes++;
    if (!started.isCompleted) started.complete();
    await gate.future;
    if (fail) return false;
    data = value;
    return true;
  }
}

void main() {
  final originalUser = StudyStorage.currentUserId;
  late DelayedPreferences preferences;
  setUp(() {
    preferences = DelayedPreferences();
    StudyStorage.currentUserId = () => 'alice';
    installStudyTestAuth(preferences: preferences);
    addTearDown(() {
      if (!preferences.gate.isCompleted) preferences.gate.complete();
    });
  });
  tearDown(() => StudyStorage.currentUserId = originalUser);

  Future<void> prepare(WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: QuizScreen(fileName: 'test', questions: [
      {'type': 'short_answer', 'question': '문제', 'answer': '답', 'explanation': '해설'},
    ])));
    await tester.enterText(find.byType(TextField), '내 답');
    await tester.tap(find.text('정답 확인'));
    await tester.pumpAndSettle();
    final tile = find.text('정답 · 1점');
    await tester.ensureVisible(tile);
    await tester.tap(tile);
    await tester.pumpAndSettle();
  }

  testWidgets('저장 중 중복 실행과 평가 변경을 막고 선택한 스냅샷을 저장한다', (tester) async {
    await prepare(tester);
    final dynamic state = tester.state(find.byType(QuizScreen));
    state.showResult();
    await tester.pumpAndSettle();
    expect(preferences.started.isCompleted, isTrue);
    expect(tester.widget<ElevatedButton>(find.widgetWithText(ElevatedButton, '학습 결과 확인')).onPressed, isNull);
    final tiles = tester.widgetList<RadioListTile<SelfAssessment>>(find.byType(RadioListTile<SelfAssessment>));
    expect(tiles.every((tile) => tile.enabled == false), isTrue);
    final group = tester.widget<RadioGroup<SelfAssessment>>(find.byType(RadioGroup<SelfAssessment>));
    group.onChanged(SelfAssessment.incorrect);
    state.showResult();
    await tester.pump();
    expect(state.selectedSelfAssessment, SelfAssessment.correct);
    expect(preferences.writes, 1);
    await tester.runAsync(() async {
      preferences.gate.complete();
      await Future<void>.delayed(const Duration(milliseconds: 10));
    });
    await tester.pumpAndSettle();
    await tester.pumpAndSettle();
    final results = jsonDecode(preferences.data!) as List;
    expect(results, hasLength(1));
    expect(results.single['answers'].single['selfAssessment'], 'correct');
  });

  testWidgets('저장 실패 후 선택을 변경하고 재시도할 수 있다', (tester) async {
    preferences.fail = true;
    await prepare(tester);
    final dynamic state = tester.state(find.byType(QuizScreen));
    state.showResult();
    await tester.pumpAndSettle();
    expect(preferences.started.isCompleted, isTrue);
    await tester.runAsync(() async {
      preferences.gate.complete();
      await Future<void>.delayed(const Duration(milliseconds: 10));
    });
    await tester.pumpAndSettle();
    await tester.pumpAndSettle();
    expect(find.textContaining('복습 결과 저장에 실패했습니다'), findsOneWidget);
    expect(tester.widget<ElevatedButton>(find.widgetWithText(ElevatedButton, '학습 결과 확인')).onPressed, isNotNull);
    preferences.fail = false;
    final tile = find.text('오답 · 0점');
    await tester.ensureVisible(tile);
    await tester.tap(tile);
    await tester.pump();
    state.showResult();
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    });
    await tester.pumpAndSettle();
    final results = jsonDecode(preferences.data!) as List;
    expect(results.single['answers'].single['selfAssessment'], 'incorrect');
  });
}
