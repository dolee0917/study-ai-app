import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'study_history_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'subject_management_screen.dart';
import 'study_analysis_screen.dart';
import 'exam_management_screen.dart';
import 'exam_date_utils.dart';
import 'profile_setup_screen.dart';
import 'study_session.dart';
import 'subject_detail_screen.dart';
import 'wrong_answer_screen.dart';
import 'studia_tab_shell.dart';
import 'engineering_practice_screen.dart';
import '../services/study_storage.dart';

const _lavender = Color(0xFF2563EB);
const _ink = Color(0xFF0B1F3B);

Map<String, int> countSubjectNotes(
    Iterable<Map<String, dynamic>> notes, String uid, String semesterCode) {
  final counts = <String, int>{};
  for (final note in notes) {
    if (note['userId'] != uid || note['semesterCode'] != semesterCode) continue;
    final id = note['subjectId'];
    if (id is String) counts[id] = (counts[id] ?? 0) + 1;
  }
  return counts;
}

class HomeSubjectGrid extends StatelessWidget {
  const HomeSubjectGrid({super.key, required this.subjects, required this.counts,
    required this.onSelect});
  final Map<String, String> subjects;
  final Map<String, int> counts;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final entries = subjects.entries.toList();
    return GridView.builder(
      shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2, crossAxisSpacing: 12, mainAxisSpacing: 12, mainAxisExtent: 160),
      itemCount: entries.length, itemBuilder: (context, index) {
        final subject = entries[index];
        return Material(color: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: Color(0xFFE2E8F0))),
          child: InkWell(borderRadius: BorderRadius.circular(16),
            onTap: () => onSelect(subject.key),
            child: Padding(padding: const EdgeInsets.all(16), child: Column(
              crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Icon(Icons.folder_rounded, color: _lavender, size: 40),
                const SizedBox(height: 12),
                Text(subject.value, maxLines: 2, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF111827))),
                const SizedBox(height: 4),
                Text('학습 자료 ${counts[subject.key] ?? 0}개',
                  style: const TextStyle(fontSize: 13, color: Color(0xFF64748B))),
              ]))));
      });
  }
}

class HomeExam {
  const HomeExam({required this.id, required this.title, required this.date,
    required this.semesterCode, required this.subjectId});
  final String id;
  final String title;
  final DateTime? date;
  final String? semesterCode;
  final String? subjectId;
}

HomeExam? nearestHomeExam(Iterable<HomeExam> exams, DateTime now) {
  final eligible = exams.where((exam) =>
      exam.date != null && daysUntilExam(exam.date, now: now)! >= 0).toList();
  eligible.sort((a, b) {
    final byDay = daysUntilExam(a.date, now: now)!
        .compareTo(daysUntilExam(b.date, now: now)!);
    return byDay != 0 ? byDay : a.id.compareTo(b.id);
  });
  return eligible.isEmpty ? null : eligible.first;
}

class ExamStatusCard extends StatefulWidget {
  const ExamStatusCard({super.key, required this.uid, this.exams,
    this.subjectLoader, this.statsLoader, this.countLoader});
  final String uid;
  final Stream<List<HomeExam>>? exams;
  final Future<String> Function(String, String)? subjectLoader;
  final Future<Map<String, dynamic>> Function(String, String)? statsLoader;
  final Future<int> Function(String, String)? countLoader;

  @override
  ExamStatusCardState createState() => ExamStatusCardState();
}

class ExamStatusCardState extends State<ExamStatusCard> with WidgetsBindingObserver {
  late Stream<List<HomeExam>> _exams;
  Timer? _midnight;
  String? _loadedKey;
  Future<String>? _subject;
  Future<Map<String, dynamic>>? _stats;
  Future<int>? _count;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _setStream();
    _scheduleMidnight();
  }

  void _setStream() {
    final uid = widget.uid;
    _exams = widget.exams ?? FirebaseFirestore.instance
        .collection('users').doc(uid).collection('exams').snapshots()
        .map((snapshot) => snapshot.docs.map((doc) {
          final data = doc.data();
          final date = data['examDate'];
          DateTime? localDate;
          if (date is Timestamp) {
            try { localDate = date.toDate().toLocal(); } catch (_) { /* Invalid date. */ }
          }
          return HomeExam(id: doc.id, title: data['title']?.toString() ?? '시험 제목 없음',
            date: localDate,
            semesterCode: data['semesterCode'] is String ? data['semesterCode'] as String : null,
            subjectId: data['subjectId'] is String ? data['subjectId'] as String : null);
        }).toList());
  }

  @override
  void didUpdateWidget(covariant ExamStatusCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.uid != widget.uid || oldWidget.exams != widget.exams) {
      _loadedKey = null;
      _setStream();
    }
  }

  void _scheduleMidnight() {
    _midnight?.cancel();
    final now = DateTime.now();
    final next = DateTime(now.year, now.month, now.day + 1);
    _midnight = Timer(next.difference(now), () {
      if (!mounted) return;
      refresh();
      _scheduleMidnight();
    });
  }

  void refresh() {
    if (!mounted) return;
    setState(() => _loadedKey = null);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      refresh();
      _scheduleMidnight();
    }
  }

  @override
  void dispose() {
    _midnight?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _loadDetails(HomeExam exam) {
    final semester = exam.semesterCode;
    final subject = exam.subjectId;
    final key = '${widget.uid}/${exam.id}/$semester/$subject';
    if (_loadedKey == key) return;
    _loadedKey = key;
    if (semester == null || semester.trim().isEmpty || semester.contains('/') ||
        subject == null || subject.trim().isEmpty || subject.contains('/')) {
      _subject = null;
      _stats = null;
      _count = null;
      return;
    }
    _subject = widget.subjectLoader?.call(semester, subject) ??
        FirebaseFirestore.instance.collection('users').doc(widget.uid)
            .collection('semesters').doc(semester).collection('subjects').doc(subject)
            .get().then((doc) {
              final name = doc.data()?['name'];
              if (name is! String || name.trim().isEmpty) return '과목 정보 없음';
              return name;
            });
    _stats = widget.statsLoader?.call(semester, subject) ??
        StudyStorage.getSubjectWeakQuestionStats(semesterCode: semester, subjectId: subject);
    _count = widget.countLoader?.call(semester, subject) ??
        StudyStorage.getRecommendedReviewQuestionCount(semesterCode: semester, subjectId: subject);
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('시험 대비 현황', style: TextStyle(fontSize: 19,
            fontWeight: FontWeight.bold, color: _ink)),
          const SizedBox(height: 12),
          StreamBuilder<List<HomeExam>>(
            key: ValueKey(widget.uid),
            stream: _exams,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                _loadedKey = null;
                return const Text('시험 일정을 불러오지 못했습니다.');
              }
              if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
              final exam = nearestHomeExam(snapshot.data!, DateTime.now());
              if (exam == null) {
                _loadedKey = null;
                return const Text('예정된 시험이 없습니다.');
              }
              _loadDetails(exam);
              final date = exam.date!;
              final days = daysUntilExam(date)!;
              final dateText = '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
              return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(exam.title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                Text('시험 날짜: $dateText · ${examDDayText(days)}',
                  style: const TextStyle(color: _lavender)),
                if (_subject == null) const Text('과목 정보 없음') else
                  FutureBuilder<String>(key: ObjectKey(_subject), future: _subject,
                    builder: (context, s) => Text('과목: ${s.hasError ? '과목 조회 실패' : s.data ?? '조회 중...'}')),
                if (_stats == null) const Text('취약 문제 통계를 확인할 수 없습니다.') else
                  FutureBuilder<Map<String, dynamic>>(key: ObjectKey(_stats), future: _stats,
                    builder: (context, s) {
                      if (s.hasError) return const Text('취약 문제 통계를 불러오지 못했습니다.');
                      if (!s.hasData) return const Text('취약 문제 분석 중...');
                      final rate = s.data!['resolutionRate'] as num;
                      return Text('남은 취약 문제: ${s.data!['remainingWeakCount']}개\n취약 문제 해소율: ${rate.toStringAsFixed(1)}%');
                    }),
                if (_count == null) const Text('추천 문제 수를 확인할 수 없습니다.') else
                  FutureBuilder<int>(key: ObjectKey(_count), future: _count,
                    builder: (context, s) {
                      if (s.hasError) return const Text('추천 문제를 불러오지 못했습니다.');
                      if (!s.hasData) return const Text('추천 문제를 불러오는 중...');
                      final count = StudyStorage.calculateTodayRecommendedCount(
                        availableQuestionCount: s.data!, daysUntilExam: days);
                      return Text('오늘의 추천 복습: $count문제');
                    }),
              ]);
            },
          ),
        ]),
      ),
    );
  }
}

/// Pass your existing PDF upload widget through [uploadScreenBuilder].
class StudyHomeScreen extends StatefulWidget {
  const StudyHomeScreen({super.key, required this.uploadScreenBuilder,
    required this.userId, this.profileName, this.profile = const {}, this.subjectUploadBuilder,
    this.subjectsStreamLoader, this.currentUidLoader});

  final WidgetBuilder uploadScreenBuilder;
  final String userId;
  final String? profileName;
  final Map<String, dynamic> profile;
  final Widget Function(int year, String semester, String subjectId)? subjectUploadBuilder;
  final Stream<QuerySnapshot<Map<String, dynamic>>> Function(String uid, String semesterCode)? subjectsStreamLoader;
  final String? Function()? currentUidLoader;

  @override
  State<StudyHomeScreen> createState() => _StudyHomeScreenState();
}

class _StudyHomeScreenState extends State<StudyHomeScreen> with StudySession<StudyHomeScreen> {
  int _year = DateTime.now().year;
  int _analysisRevision = 0;
  String _semester = DateTime.now().month <= 6 ? '1학기' : '2학기';
  late Future<List<Map<String, dynamic>>> _notes;
  late Stream<QuerySnapshot<Map<String, dynamic>>> _subjects;
  String get _semesterCode => '$_year-${_semester == '1학기' ? '1' : '2'}';

  @override
  void initState() {
    super.initState();
    _notes = StudyStorage.loadOwnedNotes();
    _updateSubjects();
  }

  void _updateSubjects() {
    _subjects = widget.subjectsStreamLoader?.call(widget.userId, _semesterCode) ??
        FirebaseFirestore.instance.collection('users').doc(widget.userId)
        .collection('semesters').doc(_semesterCode).collection('subjects').snapshots();
  }

  void _refreshHome() {
    if (!mounted) return;
    setState(() { _notes = StudyStorage.loadOwnedNotes(); _analysisRevision++; });
  }

  Future<void> _openPage(Widget page) async {
    await Navigator.push(context, MaterialPageRoute<void>(builder: (_) => page));
    _refreshHome();
  }

  void _openUpload() {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: widget.uploadScreenBuilder,
    )).then((_) => _refreshHome());
  }

  @override
  Widget build(BuildContext context) {
    if (!sessionValid || sessionUid != widget.userId) return sessionExpired();
    return Theme(
      data: Theme.of(context).copyWith(
        scaffoldBackgroundColor: const Color(0xFFF9FAFB),
        appBarTheme: const AppBarTheme(backgroundColor: _ink, foregroundColor: Colors.white),
      ),
      child: StudiaTabShell(pages: [
        (_) => _home(),
        (_) => _studyMenu(),
        (_) => const EngineeringPracticeScreen(),
        (_) => StudyAnalysisScreen(key: ValueKey(_analysisRevision)),
        (_) => SafeArea(child: _myPage()),
      ]),
    );
  }
  Widget _myPage() {
    final isCurrentUser = FirebaseAuth.instance.currentUser?.uid == widget.userId;
    String profileValue(String key) {
      final value = isCurrentUser ? widget.profile[key] : null;
      return value is String && value.trim().isNotEmpty ? value.trim() : '정보 없음';
    }

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const SizedBox(height: 20),

        const CircleAvatar(
          radius: 38,
          backgroundColor: Color(0xFFE9E4FF),
          child: Icon(
            Icons.person,
            size: 42,
            color: _lavender,
          ),
        ),

        const SizedBox(height: 20),

        const Text(
          '내 정보',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 23,
            fontWeight: FontWeight.bold,
            color: _ink,
          ),
        ),

        const SizedBox(height: 12),

        for (final entry in [('학교', 'school'), ('학과', 'major'), ('학년', 'grade')])
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text('${entry.$1}: ${profileValue(entry.$2)}',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 15, color: Color(0xFF66708F))),
          ),

        const SizedBox(height: 16),
        ElevatedButton.icon(
          onPressed: !isCurrentUser ? null : () => Navigator.push(
            context, MaterialPageRoute<void>(builder: (_) => ProfileSetupScreen(
              editUserId: widget.userId, initialProfile: widget.profile,
            )),
          ),
          icon: const Icon(Icons.edit_outlined),
          label: const Text('수정하기'),
          style: ElevatedButton.styleFrom(foregroundColor: _lavender),
        ),

        const SizedBox(height: 40),

        TextButton.icon(
          onPressed: () async {
            final shouldLogout = await showDialog<bool>(
              context: context,
              builder: (dialogContext) => AlertDialog(
                title: const Text('로그아웃'),
                content: const Text('정말 로그아웃하시겠습니까?'),
                actions: [
                  TextButton(
                    onPressed: () =>
                        Navigator.pop(dialogContext, false),
                    child: const Text('취소'),
                  ),
                  TextButton(
                    onPressed: () =>
                        Navigator.pop(dialogContext, true),
                    child: const Text('로그아웃'),
                  ),
                ],
              ),
            );

            if (shouldLogout != true || !mounted) return;

            try {
              await FirebaseAuth.instance.signOut();
              // main.dart에서 로그인 상태를 감지하여
              // 로그인 화면으로 자동 전환합니다.
            } catch (e) {
              if (!mounted) return;

              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('로그아웃 실패: $e')),
              );
            }
          },
          icon: const Icon(Icons.logout),
          label: const Text('로그아웃'),
          style: TextButton.styleFrom(
            foregroundColor: const Color(0xFF77809B),
            textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.normal),
            padding: const EdgeInsets.symmetric(vertical: 16),
          ),
        ),
      ],
    );
  }

  Widget _home() {
    final currentUid = widget.currentUidLoader != null
        ? widget.currentUidLoader!() : FirebaseAuth.instance.currentUser?.uid;
    final name = currentUid == widget.userId ? widget.profileName?.trim() : null;
    return SafeArea(bottom: false, child: ListView(
      padding: const EdgeInsets.only(bottom: 28),
      children: [
        Container(padding: const EdgeInsets.fromLTRB(20, 20, 20, 24), color: _ink,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Studia', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Text(name == null || name.isEmpty ? '반갑습니다' : '$name님, 반갑습니다',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
          ])),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const SizedBox(height: 16),
        Row(children: [
          Expanded(child: DropdownButtonFormField<int>(
            key: ValueKey('home-year-$_year'), initialValue: _year, isExpanded: true,
            decoration: InputDecoration(labelText: '학년도', isDense: true, filled: true, fillColor: Colors.white,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE2E8F0)))),
            items: List.generate(11, (i) => DateTime.now().year - 5 + i)
              .map((year) => DropdownMenuItem(value: year, child: Text('$year년'))).toList(),
            onChanged: (v) { if (v != null) setState(() { _year = v; _updateSubjects(); }); },
          )),
          const SizedBox(width: 12),
          Expanded(child: DropdownButtonFormField<String>(
            key: ValueKey('home-semester-$_semester'), initialValue: _semester, isExpanded: true,
            decoration: InputDecoration(labelText: '학기', isDense: true, filled: true, fillColor: Colors.white,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFE2E8F0)))),
            items: const [DropdownMenuItem(value: '1학기', child: Text('1학기')),
              DropdownMenuItem(value: '2학기', child: Text('2학기'))],
            onChanged: (v) { if (v != null) setState(() { _semester = v; _updateSubjects(); }); },
          )),
        ]),
        const SizedBox(height: 24),
        Row(children: [
          const Expanded(child: Text('나의 과목', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600))),
          TextButton.icon(onPressed: _manageSubjects, icon: const Icon(Icons.add), label: const Text('과목 추가')),
        ]),
        if (currentUid != widget.userId)
          const Text('로그인 정보를 확인해 주세요.')
        else
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            key: ValueKey('${widget.userId}/$_semesterCode'),
            stream: _subjects,
            builder: (context, subjects) {
              if (subjects.hasError) { return const Text('과목 목록을 불러오지 못했습니다.'); }
              if (!subjects.hasData) return const Center(child: CircularProgressIndicator());
              final docs = subjects.data!.docs;
              if (docs.isEmpty) { return Card(child: Padding(
                padding: const EdgeInsets.all(24), child: Column(children: [
                  const Text('이 학기에 등록된 과목이 없습니다.'),
                  TextButton(onPressed: _manageSubjects, child: const Text('과목 추가')),
                ]))); }
              return FutureBuilder<List<Map<String, dynamic>>>(
                future: _notes, builder: (context, notes) {
                  if (notes.hasError) { return Column(children: [
                    const Text('학습 자료를 불러오지 못했습니다.'),
                    TextButton(onPressed: _refreshHome, child: const Text('다시 시도'))]); }
                  if (!notes.hasData) return const Center(child: CircularProgressIndicator());
                  final counts = countSubjectNotes(notes.data!, widget.userId, _semesterCode);
                  return HomeSubjectGrid(
                    subjects: {for (final doc in docs) doc.id: doc.data()['name']?.toString() ?? '이름 없는 과목'},
                    counts: counts,
                    onSelect: (id) => _openPage(SubjectDetailScreen(
                      year: _year, semester: _semester, subjectId: id,
                      subjectName: docs.firstWhere((doc) => doc.id == id).data()['name']?.toString() ?? '이름 없는 과목',
                      uploadBuilder: widget.subjectUploadBuilder == null
                          ? widget.uploadScreenBuilder
                          : (_) => widget.subjectUploadBuilder!(_year, _semester, id))),
                  );
                });
            }),
        const SizedBox(height: 24),
        Material(color: const Color(0xFFEAF2FF), borderRadius: BorderRadius.circular(14),
          child: ListTile(contentPadding: const EdgeInsets.all(16),
            leading: const Icon(Icons.track_changes, color: _lavender),
            title: const Text('오늘의 학습', style: TextStyle(fontWeight: FontWeight.w600)),
            subtitle: const Text('시험 일정과 추천 복습을 확인하세요.'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _openPage(const ExamManagementScreen()))),
        ])),
      ],
    ));
  }

  void _manageSubjects() => _openPage(SubjectManagementScreen(initialYear: _year, initialSemester: _semester));

  Widget _studyMenu() => SafeArea(child: ListView(padding: const EdgeInsets.all(20), children: [
    const Text('학습', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
    const SizedBox(height: 20),
    const Text('시험 대비', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
    const SizedBox(height: 12),
    _menu('시험 대비 및 복습', '시험 일정 관리 · 추천 복습 · 맞춤 복습', Icons.event,
      () => _openPage(const ExamManagementScreen())),
    const SizedBox(height: 12),
    const Text('복습 관리', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
    const SizedBox(height: 12),
    _menu('오답노트', '틀린 문제를 다시 확인해요', Icons.refresh, () => _openPage(const WrongAnswerScreen())),
    _menu('전체 학습 기록', '저장된 학습 내용을 확인해요', Icons.history, () => _openPage(const StudyHistoryScreen())),
    _menu('강의자료 업로드', 'PDF로 학습 자료를 만들어요', Icons.upload_file, _openUpload),
    _menu('과목 관리', '학기별 과목을 관리해요', Icons.folder_outlined, _manageSubjects),
  ]));

  Widget _menu(String title, String subtitle, IconData icon, VoidCallback action) => Card(
    color: Colors.white, elevation: 0, margin: const EdgeInsets.only(bottom: 12),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    child: ListTile(contentPadding: const EdgeInsets.all(16),
      leading: Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(
        color: const Color(0xFFEAF2FF), borderRadius: BorderRadius.circular(12)), child: Icon(icon, color: _lavender)),
      title: Text(title), subtitle: Text(subtitle),
      trailing: const Icon(Icons.chevron_right), onTap: action),
  );
}
