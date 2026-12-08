import 'study_session.dart';

import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'dart:convert';
import 'dart:math';
import 'quiz_screen.dart';
import 'study_history_screen.dart';
import '../services/ai_api.dart';
import '../services/study_storage.dart';
import '../services/ai_error.dart';

class StudyNoteScreen extends StatefulWidget {
  final String fileName;
  final String? displayName;
  final String summaryText;
  final String originalText;
  final bool isFromHistory;
  // 선택한 과목 및 학기 정보
  final String? subjectId;
  final String? semesterCode;
  final String? noteId;
  final String? noteUserId;
  final AiApiClient? apiClient;
  final WidgetBuilder? historyScreenBuilder;

  const StudyNoteScreen({
    super.key,
    required this.fileName,
    this.displayName,
    required this.summaryText,
    required this.originalText,
    this.isFromHistory = false,
    this.subjectId,
    this.semesterCode,
    this.noteId,
    this.noteUserId,
    this.apiClient,
    this.historyScreenBuilder,
  });


  @override
  State<StudyNoteScreen> createState() => _StudyNoteScreenState();
}

class _StudyNoteScreenState extends State<StudyNoteScreen> with StudySession<StudyNoteScreen> {
  bool isGeneratingQuiz = false;
  List<dynamic> quizQuestions = [];
  bool isSaving = false;
  bool isSaved = false;
  bool isLoadingQuestions = false;
  bool questionLoadFailed = false;
  late final String? _screenUserId;
  late String? _noteId = widget.isFromHistory && widget.noteUserId != null
      ? widget.noteId
      : '${DateTime.now().microsecondsSinceEpoch}-${Random.secure().nextInt(1 << 32)}';

  @override
  void initState() {
    super.initState();
    _screenUserId = StudyStorage.currentUserId();
    if (widget.isFromHistory) _loadQuestions();
  }

  Future<void> _loadQuestions() async {
    setState(() { isLoadingQuestions = true; questionLoadFailed = false; });
    try {
      final id = _noteId ?? await StudyStorage.findExistingNoteId(
        fileName: widget.fileName, summaryText: widget.summaryText,
        originalText: widget.originalText, subjectId: widget.subjectId,
        semesterCode: widget.semesterCode);
      final notes = await StudyStorage.loadOwnedNotes();
      requireSession();
      final matches = notes.where((note) => note['id'] == id).toList();
      if (matches.length != 1 || matches.single['questions'] is! List) {
        throw StateError('기존 문제 목록을 확인할 수 없습니다.');
      }
      if (!mounted) return;
      setState(() {
        _noteId = id;
        quizQuestions = List<dynamic>.from(matches.single['questions'] as List);
        isLoadingQuestions = false;
      });
    } catch (_) {
      if (mounted && sessionValid) setState(() { isLoadingQuestions = false; questionLoadFailed = true; });
    }
  }

  Future<String> _saveNote(List<dynamic> questions, {bool append = false}) async {
    if (!sessionValid || _screenUserId == null || StudyStorage.currentUserId() != _screenUserId ||
        (widget.isFromHistory && widget.noteUserId != _screenUserId)) {
      throw StateError('학습 노트의 사용자를 확인할 수 없습니다.');
    }
    final id = _noteId ?? await StudyStorage.findExistingNoteId(
      fileName: widget.fileName,
      summaryText: widget.summaryText,
      originalText: widget.originalText,
      subjectId: widget.subjectId,
      semesterCode: widget.semesterCode,
    );
    requireSession();
    final savedId = await StudyStorage.saveNote(
      noteId: id,
      fileName: widget.fileName,
      summaryText: widget.summaryText,
      originalText: widget.originalText,
      questions: questions,
      subjectId: widget.subjectId,
      semesterCode: widget.semesterCode,
      expectedUserId: _screenUserId,
      expectedSession: sessionSnapshot,
      appendQuestions: append,
    );
    requireSession();
    _noteId = savedId;
    return savedId;
  }

  Future<void> _openQuiz(List<dynamic> questions) async {
    final completed = await Navigator.push<bool>(context, MaterialPageRoute(
      builder: (_) => QuizScreen(questions: questions, fileName: widget.fileName,
        subjectId: widget.subjectId, semesterCode: widget.semesterCode,
        returnToHistory: true)));
    if (!mounted || !sessionValid || completed != true) return;
    final semesterMatch = RegExp(r'^(\d{4})-([12])$').firstMatch(widget.semesterCode ?? '');
    Navigator.pushReplacement(context, MaterialPageRoute<void>(builder: (context) =>
      widget.historyScreenBuilder?.call(context) ?? StudyHistoryScreen(
        initialYear: semesterMatch == null ? null : int.parse(semesterMatch.group(1)!),
        initialSemester: semesterMatch == null ? null : '${semesterMatch.group(2)}학기',
        initialSubjectId: widget.subjectId)));
  }

  
    Future<void> generateQuiz() async {
    if (isGeneratingQuiz || isSaving || isLoadingQuestions || questionLoadFailed) return;

    setState(() {
        isGeneratingQuiz = true;
    });

    try {
        if (!sessionValid || _screenUserId == null || StudyStorage.currentUserId() != _screenUserId ||
            (widget.isFromHistory && widget.noteUserId != _screenUserId)) {
          throw StateError('학습 노트의 사용자를 확인할 수 없습니다.');
        }
        final response = await (widget.apiClient ?? AiApiClient())
            .generateQuiz(widget.originalText, sessionSnapshot);

        requireSession();
        final data = jsonDecode(
        utf8.decode(response.bodyBytes),
        );

        if (data is! Map<String, dynamic> ||
            data['questions'] is! List) {
        throw const FormatException('문제 데이터 형식이 올바르지 않습니다.');
        }

        final responseQuestions = data['questions'] as List<dynamic>;

if (responseQuestions.isEmpty) {
  throw const FormatException('생성된 복습 문제가 없습니다.');
}
if (responseQuestions.any((item) =>
    item is! Map || item['type'] is! String ||
    item['question'] is! String || (item['question'] as String).trim().isEmpty ||
    item['answer'] is! String || (item['answer'] as String).trim().isEmpty ||
    (item['type'] == 'multiple_choice' &&
        (item['options'] is! List || (item['options'] as List).isEmpty)))) {
  throw const FormatException('문제 데이터 형식이 올바르지 않습니다.');
}

final generatedQuestions = StudyStorage.prepareGeneratedQuestions(responseQuestions);
final append = widget.isFromHistory || isSaved;
final savedNoteId = await _saveNote(generatedQuestions, append: append);
if (!sessionValid || StudyStorage.currentUserId() != _screenUserId) {
  throw StateError('로그인 사용자가 변경되었습니다.');
}
for (final question in generatedQuestions) {
  question['noteId'] = savedNoteId;
}
if (!mounted || !sessionValid) return;
if (append) {
  await _loadQuestions();
  if (!mounted || !sessionValid) return;
  if (questionLoadFailed) throw StateError('문제 목록을 불러오지 못했습니다.');
  setState(() => isSaved = true);
  return;
}
setState(() {
  quizQuestions = generatedQuestions;
  isSaved = true;
});

await _openQuiz(generatedQuestions);

    } catch (e) {
        if (!mounted || !sessionValid) return;

        ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(aiErrorMessage(e)),
        ),
        );
    } finally {
        if (mounted) {
        setState(() {
            isGeneratingQuiz = false;
        });
        }
    }
    }

    
    Future<void> saveStudyNote() async {
      if (isSaving || isSaved || isGeneratingQuiz) return;

      setState(() {
        isSaving = true;
      });

      try {
        await _saveNote(quizQuestions);

        if (!mounted || !sessionValid) return;

        setState(() {
          isSaved = true;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('AI 학습 노트가 저장되었습니다.'),
          ),
        );
      } catch (e) {
        if (!mounted || !sessionValid) return;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('학습 노트 저장 중 오류가 발생했습니다: $e'),
          ),
        );
      } finally {
        if (mounted) {
          setState(() {
            isSaving = false;
          });
        }
      }
    }

  @override
  Widget build(BuildContext context) {
    if (!sessionValid || (widget.isFromHistory && widget.noteUserId != sessionUid)) {
      return sessionExpired();
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('AI 학습 노트'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
          child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 강의자료 정보
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color(0xFFEAF2FF),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.menu_book,
                    color: Color(0xFF2563EB),
                    size: 32,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    widget.displayName ?? widget.fileName,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Gemini AI가 생성한 강의자료 요약',
                    style: TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 28),

            const Text(
              '핵심 요약',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Color(0xFF0B1F3B),
              ),
            ),

            const SizedBox(height: 16),

            // Markdown 요약 결과
            MarkdownBody(
              data: widget.summaryText,
              selectable: true,
              styleSheet: MarkdownStyleSheet(
                p: const TextStyle(
                  fontSize: 15,
                  height: 1.7,
                ),
                h1: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0B1F3B),
                ),
                h2: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0B1F3B),
                ),
                h3: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2563EB),
                ),
                strong: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0B1F3B),
                ),
                pPadding: const EdgeInsets.only(bottom: 8),
                h2Padding: const EdgeInsets.only(
                  top: 16,
                  bottom: 8,
                ),
              ),
            ),

            SizedBox(
              height: widget.isFromHistory ? 0 : 32,
            ),
            
            if (!widget.isFromHistory) ...[
              ElevatedButton.icon(
                onPressed: (isSaving || isSaved || isGeneratingQuiz) ? null : saveStudyNote,
                icon: Icon(
                  isSaved ? Icons.check_circle : Icons.save_outlined,
                ),
                label: Text(
                  isSaving
                      ? '학습 노트 저장 중...'
                      : isSaved
                          ? '학습 노트 저장 완료'
                          : 'AI 학습 노트 저장하기',
                ),
              ),
              const SizedBox(height: 16),
            ],

            const SizedBox(height: 16),


            // 향후 복습 문제 기능 연결 예정
            ElevatedButton.icon(
                onPressed: (isGeneratingQuiz || isSaving || isLoadingQuestions || questionLoadFailed) ? null : generateQuiz,
                icon: const Icon(Icons.quiz_outlined),
                label: Text(
                    isGeneratingQuiz
                        ? '복습 문제 생성 중...'
                        : (widget.isFromHistory || quizQuestions.isNotEmpty ? '새 문제 추가 생성' : '복습 문제 생성하기'),
                ),
                ),

                if (isLoadingQuestions) const CircularProgressIndicator(),
                if (questionLoadFailed) TextButton(onPressed: _loadQuestions,
                  child: const Text('문제 목록을 불러오지 못했습니다. 다시 시도')),
                if (quizQuestions.isNotEmpty) ...[
                  Text('저장된 문제 ${quizQuestions.length}개'),
                  ElevatedButton.icon(
                    onPressed: isGeneratingQuiz || isSaving ? null : () => _openQuiz(quizQuestions),
                    icon: const Icon(Icons.play_arrow), label: const Text('문제 풀이 시작')),
                ],
                if (isGeneratingQuiz) ...[
                const SizedBox(height: 20),
                const Center(
                    child: CircularProgressIndicator(),
                ),
                const SizedBox(height: 12),
                const Text(
                    '복습 문제를 생성하고 있습니다...',
                    textAlign: TextAlign.center,
                ),
                ],
          ],
        ),
      ),
      ),
    );
  }
}
