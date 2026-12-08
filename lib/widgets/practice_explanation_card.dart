import 'dart:convert';

import 'package:flutter/material.dart';

import '../models/practice_explanation.dart';
import '../services/ai_error.dart';
import '../services/practice_explanation_service.dart';
import '../services/study_auth_session.dart';
import '../services/study_storage.dart';

typedef PracticeExplain = Future<PracticeExplanation> Function(
    Map<String, Object?> request, StudyAuthSnapshot snapshot);

class PracticeExplanationStore {
  String? key;
  String? uid;
  int? sessionVersion;
  PracticeExplanation? result;
  void clear() { key = null; uid = null; sessionVersion = null; result = null; }
}

class PracticeExplanationScope extends InheritedWidget {
  const PracticeExplanationScope({super.key, required this.store, required super.child});
  final PracticeExplanationStore store;
  static PracticeExplanationStore? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PracticeExplanationScope>()?.store;
  @override
  bool updateShouldNotify(PracticeExplanationScope oldWidget) => store != oldWidget.store;
}

class PracticeExplanationCard extends StatefulWidget {
  const PracticeExplanationCard({super.key, required this.request,
    this.explain, this.session});
  final Map<String, Object?> request;
  final PracticeExplain? explain;
  final StudyAuthSession? session;

  @override
  State<PracticeExplanationCard> createState() => _PracticeExplanationCardState();
}

class _PracticeExplanationCardState extends State<PracticeExplanationCard> with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;
  StudyAuthSession? session;
  late String requestKey;
  int revision = 0;
  bool loading = false;
  String? error;
  PracticeExplanation? explanation;
  PracticeExplanationStore? store;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    store = PracticeExplanationScope.maybeOf(context);
    if (store?.key != null && store!.key != requestKey) store!.clear();
    if (store?.key == requestKey && store?.result != null) {
      try {
        final active = session ??= StudyStorage.authSession..addListener(_sessionChanged);
        final snapshot = active.capture();
        if (snapshot.uid == store!.uid && snapshot.version == store!.sessionVersion && active.isValid(snapshot)) {
          explanation = store!.result;
        } else { store!.clear(); }
      } catch (_) { store!.clear(); }
    }
  }

  @override
  void initState() {
    super.initState();
    session = widget.session;
    requestKey = jsonEncode(widget.request);
    session?.addListener(_sessionChanged);
  }

  void _sessionChanged() {
    if (!mounted) return;
    store?.clear();
    setState(_clear);
  }

  void _clear() {
    revision++;
    loading = false;
    error = null;
    explanation = null;
  }

  @override
  void didUpdateWidget(covariant PracticeExplanationCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.session != widget.session) {
      session?.removeListener(_sessionChanged);
      session = widget.session;
      session?.addListener(_sessionChanged);
      store?.clear();
      _clear();
    }
    final next = jsonEncode(widget.request);
    if (next != requestKey) {
      requestKey = next;
      store?.clear();
      _clear();
    }
  }

  @override
  void dispose() {
    revision++;
    session?.removeListener(_sessionChanged);
    super.dispose();
  }

  Future<void> generate() async {
    if (loading || explanation != null) return;
    final current = ++revision;
    setState(() { loading = true; error = null; });
    StudyAuthSnapshot? snapshot;
    StudyAuthSession? activeSession;
    try {
      activeSession = session ??= StudyStorage.authSession..addListener(_sessionChanged);
      snapshot = activeSession.capture();
      final result = await (widget.explain ?? PracticeExplanationService().explain)(
          widget.request, snapshot);
      if (!mounted || current != revision) return;
      if (!activeSession.isValid(snapshot)) { setState(_clear); return; }
      store?..key = requestKey..uid = snapshot.uid..sessionVersion = snapshot.version..result = result;
      setState(() { explanation = result; loading = false; });
    } catch (exception) {
      if (!mounted || current != revision) return;
      if (snapshot != null && activeSession != null && !activeSession.isValid(snapshot)) {
        setState(_clear);
        return;
      }
      setState(() { error = aiErrorMessage(exception); loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final result = explanation;
    final box = BoxDecoration(color: result == null ? const Color(0xFFEAF2FF) : Colors.white,
      borderRadius: BorderRadius.circular(16), border: Border.all(
        color: result == null ? const Color(0xFFBFDBFE) : const Color(0xFFE2E8F0)));
    Widget section(String title, String body) => Padding(
      padding: const EdgeInsets.only(top: 16), child: Column(
        crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6), Text(body, style: const TextStyle(fontSize: 15, height: 1.65)),
        ]));
    return Container(width: double.infinity, padding: const EdgeInsets.all(16), decoration: box,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [const Icon(Icons.auto_awesome, color: Color(0xFF2563EB)),
          const SizedBox(width: 8), Expanded(child: Text(result == null ? 'AI 맞춤 해설' : 'AI 해설',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)))]),
        if (result == null) ...[
          const SizedBox(height: 8),
          const Text('실습 결과를 바탕으로 알고리즘의 동작 원리와 핵심 개념을 설명합니다.', style: TextStyle(fontSize: 14)),
          if (loading) const Padding(padding: EdgeInsets.only(top: 16), child: Row(children: [
            SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)),
            SizedBox(width: 12), Expanded(child: Text('AI가 실습 결과를 분석하고 있습니다.'))])),
          if (error != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(error!, style: const TextStyle(color: Color(0xFFB91C1C)))),
          const SizedBox(height: 16), SizedBox(width: double.infinity, child: FilledButton(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFF0B1F3B), foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(52), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
            onPressed: loading ? null : generate, child: Text(error == null ? 'AI 해설 생성' : '다시 시도'))),
        ] else ...[
          section('결과 요약', result.summary), section('알고리즘 동작 원리', result.principle),
          section('결과가 발생한 이유', result.resultExplanation),
          if (result.comparison != null && (widget.request['comparison'] as List?)?.isNotEmpty == true)
            section('알고리즘 비교', result.comparison!),
          const SizedBox(height: 16), Container(width: double.infinity, padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: const Color(0xFFEAF2FF), borderRadius: BorderRadius.circular(12)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('핵심 학습 개념', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              for (final concept in result.keyConcepts) Text('• $concept', style: const TextStyle(fontSize: 15, height: 1.65)),
            ])),
          section('학습 시 주의사항', result.caution),
          const SizedBox(height: 16), const Text('AI 해설에는 오류가 포함될 수 있습니다. 계산 결과는 실습 엔진의 결과를 기준으로 확인하세요.',
            style: TextStyle(fontSize: 13, color: Color(0xFF64748B))),
        ]
      ]));
  }
}
