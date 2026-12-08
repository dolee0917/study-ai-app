import 'study_session.dart';
import 'package:flutter/material.dart';
import '../services/study_storage.dart';
import '../models/self_assessment.dart';
import '../theme/studia_theme.dart';
import '../widgets/studia_components.dart';
import 'study_note_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'wrong_answer_screen.dart';
import 'quiz_history_detail_screen.dart';

class StudyHistoryScreen extends StatefulWidget {
  const StudyHistoryScreen({super.key, this.initialYear, this.initialSemester, this.initialSubjectId, this.embedded = false, this.refreshRevision = 0, this.onDataChanged});
  final bool embedded;
  final int refreshRevision;
  final VoidCallback? onDataChanged;
  final int? initialYear;
  final String? initialSemester;
  final String? initialSubjectId;

  @override
  State<StudyHistoryScreen> createState() =>
      _StudyHistoryScreenState();
}


class _StudyHistoryScreenState
    extends State<StudyHistoryScreen> with StudySession<StudyHistoryScreen> {
  late Future<List<Map<String, dynamic>>> _notesFuture;
  late Future<List<Map<String, dynamic>>> _quizResultsFuture;

  // 현재 선택한 학년도
  int selectedYear = DateTime.now().year;

  // 현재 선택한 학기
  String selectedSemester =
      DateTime.now().month <= 6 ? '1학기' : '2학기';

  // 학기별 데이터 조회에 사용할 코드
  String get selectedSemesterCode =>
      '$selectedYear-${selectedSemester == '1학기' ? '1' : '2'}';

  // 선택한 과목 ID
  String? selectedSubjectId;


  Stream<QuerySnapshot<Map<String, dynamic>>> get subjectsStream {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Stream.empty();
    }

    return FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('semesters')
        .doc(selectedSemesterCode)
        .collection('subjects')
        .snapshots();
  }
  
@override
void initState() {
  super.initState();
  selectedYear = widget.initialYear ?? selectedYear;
  selectedSemester = widget.initialSemester ?? selectedSemester;
  selectedSubjectId = widget.initialSubjectId;
  _refreshNotes();
  _refreshQuizResults();
}


  @override
  void didUpdateWidget(covariant StudyHistoryScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshRevision != widget.refreshRevision) { _refreshNotes(); _refreshQuizResults(); }
  }

  void _refreshNotes() {
    _notesFuture = StudyStorage.loadNotes();
  }

  void _refreshQuizResults() {
    _quizResultsFuture = StudyStorage.loadQuizResults();
  }

  Future<void> _refreshAllRecords() async {
    if (!sessionValid) return;
    setState(() {
      _refreshNotes();
      _refreshQuizResults();
    });

    try {
      await Future.wait([_notesFuture, _quizResultsFuture]);
    } catch (_) {
      // The builders display the error and offer retry.
    }
  }

  Future<void> _openNote(Map<String, dynamic> note) async {
    if (!sessionValid || note['userId'] != sessionUid) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => StudyNoteScreen(
          fileName: note['fileName'] as String,
          summaryText: note['summaryText'] as String,
          originalText: note['originalText'] as String,
          isFromHistory: true,
          subjectId: note['subjectId'] as String?,
          semesterCode: note['semesterCode'] as String?,
          noteId: note['id'] as String?,
          noteUserId: note['userId'] as String?,
        ),
      ),
    );

    if (!sessionValid) return;

    await _refreshAllRecords();
    if (sessionValid) widget.onDataChanged?.call();
  }

  @override
  Widget build(BuildContext context) {
    if (!sessionValid) return sessionExpired();
    final filters = <Widget>[
          if (!widget.embedded) ...[
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<int>(
                    key: ValueKey('year-$selectedYear'),
                    initialValue: selectedYear,
                    decoration: const InputDecoration(
                      labelText: '학년도',
                      border: OutlineInputBorder(),
                    ),
                    items: List.generate(
                      11,
                      (index) => DateTime.now().year - 5 + index,
                    ).map((year) => DropdownMenuItem<int>(
                      value: year,
                      child: Text('$year년'),
                    )).toList(),
                    onChanged: (value) {
                      if (value == null) return;
                      setState(() {
                        selectedYear = value;
                        selectedSubjectId = null;
                      });
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    key: ValueKey('semester-$selectedSemester'),
                    initialValue: selectedSemester,
                    decoration: const InputDecoration(
                      labelText: '학기',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(value: '1학기', child: Text('1학기')),
                      DropdownMenuItem(value: '2학기', child: Text('2학기')),
                    ],
                    onChanged: (value) {
                      if (value == null) return;
                      setState(() {
                        selectedSemester = value;
                        selectedSubjectId = null;
                      });
                    },
                  ),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: subjectsStream,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Text('과목 목록을 불러오지 못했습니다.');
                }

                if (!snapshot.hasData) {
                  return const LinearProgressIndicator();
                }

                final subjects = snapshot.data!.docs;

                if (subjects.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.all(12),
                    child: Text('선택한 학기에 등록된 과목이 없습니다.'),
                  );
                }

                final validSubjectId =
                    subjects.any((subject) => subject.id == selectedSubjectId)
                        ? selectedSubjectId
                        : null;

                return DropdownButtonFormField<String>(
                  key: ValueKey(selectedSemesterCode),
                  initialValue: validSubjectId,
                  decoration: const InputDecoration(
                    labelText: '과목 선택',
                    border: OutlineInputBorder(),
                  ),
                  hint: const Text('과목을 선택해주세요'),
                  isExpanded: true,
                  items: subjects.map((subject) {
                    final name = subject.data()['name']?.toString() ?? '이름 없는 과목';

                    return DropdownMenuItem<String>(
                      value: subject.id,
                      child: Text(
                        name,
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() {
                      selectedSubjectId = value;
                    });
                  },
                );
              },
            ),
          ),
          const SizedBox(height: 12),


          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: selectedSubjectId == null
                    ? null
                    : () {
                        if (!sessionValid) return;
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => WrongAnswerScreen(
                              subjectId: selectedSubjectId,
                              semesterCode: selectedSemesterCode,
                            ),
                          ),
                        );
                      },
                icon: const Icon(Icons.refresh),
                label: const Text('선택한 과목의 오답 노트'),
              ),
            ),
          ),
          const SizedBox(height: 12),

          ],
        ];
    final content = _records(filters);
    if (widget.embedded) return content;
    return Scaffold(
      appBar: AppBar(title: const Text('학습 기록'), actions: [
        IconButton(icon: const Icon(Icons.refresh), tooltip: '학습 기록 새로고침', onPressed: _refreshAllRecords),
      ]),
      body: SafeArea(child: content),
    );
  }

  Widget _records(List<Widget> filters) => FutureBuilder<List<Map<String, dynamic>>>(
    future: _quizResultsFuture,
    builder: (context, results) => FutureBuilder<List<Map<String, dynamic>>>(
      future: _notesFuture,
      builder: (context, notes) {
        bool inScope(Map<String, dynamic> item) =>
            item['userId'] == sessionUid &&
            (selectedSubjectId == null || (item['semesterCode'] == selectedSemesterCode && item['subjectId'] == selectedSubjectId));
        final records = <({Map<String, dynamic> data, bool quiz})>[
          ...?results.data?.where(inScope).map((item) => (data: item, quiz: true)),
          ...?notes.data?.where(inScope).map((item) => (data: item, quiz: false)),
        ]..sort((a, b) => (b.data['createdAt']?.toString() ?? '').compareTo(a.data['createdAt']?.toString() ?? ''));
        return RefreshIndicator(
          onRefresh: _refreshAllRecords,
          child: ListView(physics: const AlwaysScrollableScrollPhysics(), children: [
            ...filters,
            Padding(padding: const EdgeInsets.all(16), child: Column(children: [
              if (results.hasError || notes.hasError)
                StudiaError(message: '학습 기록을 불러오지 못했습니다.', onRetry: _refreshAllRecords)
              else if (!results.hasData || !notes.hasData)
                const StudiaLoading()
              else if (records.isEmpty)
                const Padding(padding: EdgeInsets.only(top: 40), child: StudiaEmpty(message: '저장된 학습 기록이 없습니다.'))
              else for (final record in records)
                Padding(padding: const EdgeInsets.only(bottom: 12), child: record.quiz ? _quizCard(record.data) : _noteCard(record.data)),
            ])),
          ]),
        );
      },
    ),
  );

  String _date(dynamic value) {
    final date = value?.toString() ?? '';
    return date.length >= 10 ? date.substring(0, 10) : (date.isEmpty ? '날짜 정보 없음' : date);
  }

  Widget _noteCard(Map<String, dynamic> note) => Material(
    color: Colors.transparent,
    child: InkWell(borderRadius: BorderRadius.circular(16), onTap: () => _openNote(note),
      child: StudiaCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('${_date(note['createdAt'])} · 학습 노트', style: const TextStyle(fontSize: 13, color: StudiaColors.textSecondary)),
        const SizedBox(height: 6),
        Text(note['fileName']?.toString() ?? '강의자료', maxLines: 2, overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        const SizedBox(height: 12),
        const Text('상세 내용 보기', style: TextStyle(color: StudiaColors.accent, fontSize: 14)),
      ])),
    ),
  );

  Widget _quizCard(Map<String, dynamic> result) {
    final answers = result['answers'];
    final total = result['totalQuestions'];
    // Only count question types when the saved answer list is complete.
    final complete = answers is List && total is int && answers.length == total &&
        answers.every((a) => a is Map && (a['type'] == 'multiple_choice' || a['type'] == 'short_answer'));
    final choiceCount = complete ? (answers).where((a) => a['type'] == 'multiple_choice').length : null;
    final shortAnswers = answers is List ? answers.whereType<Map>().where((a) => a['type'] == 'short_answer').toList() : <Map>[];
    final assessed = shortAnswers.map((a) => SelfAssessment.parse(a['selfAssessment'])).whereType<SelfAssessment>().toList();
    final assessmentText = assessed.isEmpty ? '평가 기록 없음' :
        ['정답 ${assessed.where((a) => a == SelfAssessment.correct).length}',
         '부분 정답 ${assessed.where((a) => a == SelfAssessment.partial).length}',
         '오답 ${assessed.where((a) => a == SelfAssessment.incorrect).length}',
         if (assessed.length < shortAnswers.length) '미평가 ${shortAnswers.length - assessed.length}'].join(' · ');
    return Material(
      color: Colors.transparent,
      child: InkWell(borderRadius: BorderRadius.circular(16),
        onTap: () async {
          if (!sessionValid) return;
          await Navigator.push(context, MaterialPageRoute<void>(builder: (_) => QuizHistoryDetailScreen(result: result)));
          if (sessionValid) {
            await _refreshAllRecords();
            if (sessionValid) widget.onDataChanged?.call();
          }
        },
        child: StudiaCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${_date(result['createdAt'])} · 복습 문제', style: const TextStyle(fontSize: 13, color: StudiaColors.textSecondary)),
          const SizedBox(height: 6),
          Text(result['fileName']?.toString() ?? '복습 문제', maxLines: 2, overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          const SizedBox(height: 12),
          if (result['correctCount'] != null)
            Text('객관식 정답: ${result['correctCount']}${choiceCount == null ? '개' : ' / $choiceCount'}',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: StudiaColors.accent)),
          if (total != null) Text('전체 문제: $total문제'),
          Text('주관식 자기평가: $assessmentText'),
          const SizedBox(height: 12),
          const Text('상세 결과 보기', style: TextStyle(fontSize: 14, color: StudiaColors.accent)),
        ])),
      ),
    );
  }
}
