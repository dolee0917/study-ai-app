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
import 'recommended_review_screen.dart';
import '../services/study_storage.dart';
import '../theme/studia_theme.dart';
import '../widgets/studia_components.dart';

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
    return LayoutBuilder(builder: (context, constraints) {
      final columns = constraints.maxWidth < 280 || MediaQuery.textScalerOf(context).scale(16) > 24 ? 1 : 2;
      final width = (constraints.maxWidth - (columns - 1) * 12) / columns;
      return Wrap(spacing: 12, runSpacing: 12, children: [for (final subject in entries)
        SizedBox(width: width, child: StudiaSubjectCard(subjectName: subject.value,
          materialCount: counts[subject.key] ?? 0, onTap: () => onSelect(subject.key)))]);
    });
  }
}

class StudiaSubjectCard extends StatelessWidget {
  const StudiaSubjectCard({super.key, required this.subjectName, required this.materialCount, required this.onTap});
  final String subjectName;
  final int materialCount;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(color: StudiaColors.surface, clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: StudiaColors.border)),
    child: InkWell(onTap: onTap, child: Padding(padding: const EdgeInsets.all(12), child: Column(
      crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        Row(children: [Container(width: 36, height: 36, decoration: BoxDecoration(color: StudiaColors.paleBlue,
          borderRadius: BorderRadius.circular(10)), child: const Icon(Icons.folder_rounded, size: 24, color: StudiaColors.accent)),
          const Spacer(), const Icon(Icons.chevron_right_rounded, size: 18, color: StudiaColors.disabled)]),
        const SizedBox(height: 10), Text(subjectName, maxLines: 2, overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: StudiaColors.textPrimary)),
        const SizedBox(height: 4), Text('학습 자료 $materialCount개', style: const TextStyle(fontSize: 13, color: StudiaColors.textSecondary)),
      ]))));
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
    this.subjectLoader, this.statsLoader, this.countLoader, this.onManageExams, this.onStartReview});
  final String uid;
  final Stream<List<HomeExam>>? exams;
  final Future<String> Function(String, String)? subjectLoader;
  final Future<Map<String, dynamic>> Function(String, String)? statsLoader;
  final Future<int> Function(String, String)? countLoader;
  final VoidCallback? onManageExams;
  final Future<void> Function(HomeExam, int)? onStartReview;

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
  bool _starting = false;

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
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: StudiaColors.paleBlue, borderRadius: BorderRadius.circular(16), border: Border.all(color: StudiaColors.conceptBorder)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('오늘의 학습', style: TextStyle(fontSize: 18,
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
                return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('예정된 시험이 없습니다.'),
                  if (widget.onManageExams != null) TextButton(onPressed: widget.onManageExams, child: const Text('시험 일정 관리'))]);
              }
              _loadDetails(exam);
              final date = exam.date!;
              final days = daysUntilExam(date)!;
              final dateText = '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
              return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [const Icon(Icons.calendar_today_outlined, size: 22, color: StudiaColors.accent), const SizedBox(width: 8),
                  Expanded(child: Text(exam.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600))),
                  Text(examDDayText(days)!, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: _ink))]),
                Text('시험 날짜: $dateText',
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
                      return Row(children: [
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('${s.data!['remainingWeakCount']}개', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: _ink)), const Text('남은 취약 문제', style: TextStyle(fontSize: 13, color: StudiaColors.textSecondary))])),
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('${rate.toStringAsFixed(1)}%', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700, color: _ink)), const Text('취약 문제 해소율', style: TextStyle(fontSize: 13, color: StudiaColors.textSecondary))])),
                      ]);
                    }),
                if (_count == null) const Text('추천 문제 수를 확인할 수 없습니다.') else
                  FutureBuilder<int>(key: ObjectKey(_count), future: _count,
                    builder: (context, s) {
                      if (s.hasError) return const Text('추천 문제를 불러오지 못했습니다.');
                      if (!s.hasData) return const Text('추천 문제를 불러오는 중...');
                      final count = StudyStorage.calculateTodayRecommendedCount(
                        availableQuestionCount: s.data!, daysUntilExam: days);
                      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        Text('오늘의 추천 복습: $count문제'),
                        if (count == 0) const Text('복습할 문제가 없습니다.'),
                        const SizedBox(height: 12),
                        FilledButton(style: StudiaButtonStyles.primary, onPressed: count == 0 || _starting || widget.onStartReview == null ? null : () async {
                          setState(() => _starting = true);
                          try { await widget.onStartReview!(exam, count); } finally { if (mounted) { setState(() => _starting = false); refresh(); } }
                        }, child: const Text('추천 복습 시작하기')),
                      ]);
                    }),
              ]);
            },
          ),
        ]),
    );
  }
}

/// Pass your existing PDF upload widget through [uploadScreenBuilder].
class StudyHomeScreen extends StatefulWidget {
  const StudyHomeScreen({super.key, required this.uploadScreenBuilder,
    required this.userId, this.profileName, this.profile = const {}, this.subjectUploadBuilder,
    this.subjectsStreamLoader, this.currentUidLoader, this.homeExams});

  final WidgetBuilder uploadScreenBuilder;
  final String userId;
  final String? profileName;
  final Map<String, dynamic> profile;
  final Widget Function(int year, String semester, String subjectId)? subjectUploadBuilder;
  final Stream<QuerySnapshot<Map<String, dynamic>>> Function(String uid, String semesterCode)? subjectsStreamLoader;
  final String? Function()? currentUidLoader;
  final Stream<List<HomeExam>>? homeExams;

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
        (_) => _myPage(),
      ]),
    );
  }
  Widget _myPage() {
    final isCurrentUser = FirebaseAuth.instance.currentUser?.uid == widget.userId;
    String profileValue(String key) {
      final value = isCurrentUser ? widget.profile[key] : null;
      return value is String && value.trim().isNotEmpty ? value.trim() : '정보 없음';
    }

    final email = isCurrentUser ? FirebaseAuth.instance.currentUser?.email : null;
    final name = profileValue('name');
    final school = profileValue('school');
    final major = profileValue('major');
    final rows = <(String, String)>[
      ('이름', name), ('이메일', email?.trim().isNotEmpty == true ? email!.trim() : '정보 없음'),
      ('학교', school), ('전공', major), ('학년', profileValue('grade')),
      ('학기', profileValue('semester')), ('학습 목적', profileValue('purpose')),
    ];
    return SafeArea(bottom: false, child: ListView(
      padding: EdgeInsets.only(bottom: 24 + MediaQuery.paddingOf(context).bottom),
      children: [
        Container(color: StudiaColors.primary, width: double.infinity, padding: const EdgeInsets.all(16),
          child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('내 정보', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: Colors.white)),
            SizedBox(height: 6),
            Text('나의 프로필을 관리하세요.', style: TextStyle(color: Color(0xFFCBD5E1), fontSize: 14)),
          ])),
        Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        StudiaCard(padding: const EdgeInsets.all(20), child: Column(children: [
          const CircleAvatar(radius: 32, backgroundColor: StudiaColors.paleBlue,
            child: Icon(Icons.person, size: 36, color: StudiaColors.accent)),
          const SizedBox(height: 12),
          Text(name, textAlign: TextAlign.center, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: StudiaColors.textPrimary)),
          const SizedBox(height: 6),
          Text('$school · $major', textAlign: TextAlign.center, style: const TextStyle(fontSize: 14, color: StudiaColors.textSecondary)),
        ])),
        const SizedBox(height: 24),
        const Text('프로필 정보', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: StudiaColors.textPrimary)),
        const SizedBox(height: 12),
        StudiaCard(child: Column(children: [for (var i = 0; i < rows.length; i++) ...[
          if (i > 0) const Divider(color: StudiaColors.border, height: 24),
          LayoutBuilder(builder: (context, constraints) {
            final label = Text(rows[i].$1, style: const TextStyle(color: StudiaColors.textSecondary, fontSize: 14));
            final value = Text(rows[i].$2, style: const TextStyle(color: StudiaColors.textPrimary, fontSize: 15));
            if (constraints.maxWidth < 280 || MediaQuery.textScalerOf(context).scale(1) > 1.2) {
              return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [label, const SizedBox(height: 4), value]);
            }
            return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [SizedBox(width: 72, child: label), const SizedBox(width: 12), Expanded(child: value)]);
          }),
        ]])),
        const SizedBox(height: 16),
        ElevatedButton.icon(
          onPressed: !isCurrentUser ? null : () => Navigator.push(
            context, MaterialPageRoute<void>(builder: (_) => ProfileSetupScreen(
              editUserId: widget.userId, initialProfile: widget.profile,
            )),
          ),
          icon: const Icon(Icons.edit_outlined),
          label: const Text('프로필 수정'),
          style: StudiaButtonStyles.primary,
        ),

        const SizedBox(height: 12),

        OutlinedButton.icon(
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
          style: OutlinedButton.styleFrom(foregroundColor: StudiaColors.error,
            backgroundColor: Colors.white, minimumSize: const Size(48, 48),
            side: const BorderSide(color: Color(0xFFFECACA)),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
        ),
        ])),
      ],
    ));
  }

  Widget _home() {
    final currentUid = widget.currentUidLoader != null
        ? widget.currentUidLoader!() : FirebaseAuth.instance.currentUser?.uid;
    final name = currentUid == widget.userId ? widget.profileName?.trim() : null;
    return SafeArea(bottom: false, child: ListView(
      padding: const EdgeInsets.only(bottom: 28),
      children: [
        Container(width: double.infinity, padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20), color: _ink,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Studia', style: TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Text(name == null || name.isEmpty ? '반갑습니다.' : '$name님, 반갑습니다.',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: Colors.white)),
            const SizedBox(height: 6),
            const Text('오늘도 한 걸음 더 성장해 보세요.', style: TextStyle(fontSize: 13, color: Color(0xFFCBD5E1))),
          ])),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const SizedBox(height: 16),
        Row(children: [
          Expanded(child: DropdownButtonFormField<int>(
            key: ValueKey('home-year-$_year'), initialValue: _year, isExpanded: true,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: StudiaColors.textPrimary),
            decoration: const InputDecoration(labelText: '학년도', constraints: BoxConstraints(minHeight: 48)),
            items: List.generate(11, (i) => DateTime.now().year - 5 + i)
              .map((year) => DropdownMenuItem(value: year, child: Text('$year년'))).toList(),
            onChanged: (v) { if (v != null) setState(() { _year = v; _updateSubjects(); }); },
          )),
          const SizedBox(width: 12),
          Expanded(child: DropdownButtonFormField<String>(
            key: ValueKey('home-semester-$_semester'), initialValue: _semester, isExpanded: true,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: StudiaColors.textPrimary),
            decoration: const InputDecoration(labelText: '학기', constraints: BoxConstraints(minHeight: 48)),
            items: const [DropdownMenuItem(value: '1학기', child: Text('1학기')),
              DropdownMenuItem(value: '2학기', child: Text('2학기'))],
            onChanged: (v) { if (v != null) setState(() { _semester = v; _updateSubjects(); }); },
          )),
        ]),
        const SizedBox(height: 24),
        if (currentUid != widget.userId)
          const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('나의 과목', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)), Text('로그인 정보를 확인해 주세요.')])
        else
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            key: ValueKey('${widget.userId}/$_semesterCode'),
            stream: _subjects,
            builder: (context, subjects) {
              final count = subjects.data?.docs.length;
              Widget section(Widget child) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Row(children: [const Expanded(child: Text('나의 과목', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700))),
                  if (count != null) Text('등록 과목 $count개', style: const TextStyle(fontSize: 13, color: StudiaColors.textSecondary)),
                  TextButton.icon(onPressed: _manageSubjects, icon: const Icon(Icons.add, size: 20), label: const Text('과목 추가', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600))),
                ]), child]);
              if (subjects.hasError) { return section(const Text('과목 목록을 불러오지 못했습니다.')); }
              if (!subjects.hasData) return section(const Center(child: CircularProgressIndicator()));
              final docs = subjects.data!.docs;
              if (docs.isEmpty) { return section(StudiaCard(child: Column(children: [
                  const Icon(Icons.folder_outlined, size: 40, color: StudiaColors.accent), const SizedBox(height: 8),
                  const Text('등록된 과목이 없습니다.'),
                  const Text('수강 과목을 추가하고 학습을 시작해 보세요.', textAlign: TextAlign.center),
                  TextButton(onPressed: _manageSubjects, child: const Text('과목 추가')),
                ]))); }
              return section(FutureBuilder<List<Map<String, dynamic>>>(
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
                }));
            }),
        const SizedBox(height: 24),
        if (currentUid == widget.userId) ExamStatusCard(uid: widget.userId, exams: widget.homeExams,
          onManageExams: () => _openPage(const ExamManagementScreen()),
          onStartReview: (exam, recommendedCount) async {
            final semester = exam.semesterCode, subject = exam.subjectId;
            if (!sessionValid || sessionUid != widget.userId || semester == null || subject == null) return;
            final days = daysUntilExam(exam.date);
            if (days == null || days < 0) return;
            int available;
            try {
              available = await StudyStorage.getRecommendedReviewQuestionCount(semesterCode: semester, subjectId: subject);
            } catch (_) {
              if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('추천 문제를 불러오지 못했습니다.')));
              return;
            }
            if (!mounted || !sessionValid || sessionUid != widget.userId) return;
            final currentCount = StudyStorage.calculateTodayRecommendedCount(availableQuestionCount: available, daysUntilExam: days);
            if (currentCount == 0) return;
            await _openPage(RecommendedReviewScreen(semesterCode: semester, subjectId: subject, count: currentCount));
          }),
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
