import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';
import 'screens/study_home_screen.dart';
import 'screens/study_note_screen.dart';
import 'screens/study_session.dart';
import 'services/ai_error.dart';
import 'services/ai_api.dart';
import 'dart:convert';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'screens/login_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'screens/profile_setup_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'theme/studia_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const StudyAiApp());
}

class StudyAiApp extends StatelessWidget {
  const StudyAiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Study AI',
      theme: buildStudiaTheme(),
      home: StudyAuthGate(
        authChanges: FirebaseAuth.instance.authStateChanges(),
        profileStream: (uid) => FirebaseFirestore.instance
            .collection('users').doc(uid).snapshots().map((snapshot) => snapshot.data()),
        homeBuilder: (uid, profile) => StudyHomeScreen(
          key: ValueKey(uid), userId: uid,
          profileName: profile['name'] is String ? profile['name'] as String : null,
          profile: profile,
          uploadScreenBuilder: (context) => const PdfUploadPage(),
          subjectUploadBuilder: (year, semester, subjectId) => PdfUploadPage(
            initialYear: year, initialSemester: semester, initialSubjectId: subjectId),
        ),
      ),
    );
  }
}

class StudyAuthGate extends StatelessWidget {
  const StudyAuthGate({super.key, required this.authChanges, required this.profileStream,
    required this.homeBuilder, this.loginBuilder, this.profileSetupBuilder});

  final Stream<User?> authChanges;
  final Stream<Map<String, dynamic>?> Function(String uid) profileStream;
  final Widget Function(String uid, Map<String, dynamic> profile) homeBuilder;
  final WidgetBuilder? loginBuilder;
  final WidgetBuilder? profileSetupBuilder;

  @override
  Widget build(BuildContext context) => StreamBuilder<User?>(
        stream: authChanges,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }

          if (snapshot.hasError) {
            return const Scaffold(
              body: Center(child: Text('로그인 상태를 확인할 수 없습니다.')),
            );
          }

         if (snapshot.hasData) {
          final user = snapshot.data!;

          return StreamBuilder<Map<String, dynamic>?>(
            key: ValueKey(user.uid),
            stream: profileStream(user.uid),
            builder: (context, profileSnapshot) {
              if (profileSnapshot.connectionState ==
                  ConnectionState.waiting) {
                return const Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                );
              }

              if (profileSnapshot.hasError) {
                return const Scaffold(
                  body: Center(
                    child: Text('학습 프로필을 불러오지 못했습니다.'),
                  ),
                );
              }

              final profile = profileSnapshot.data;

              if (profile?['profileCompleted'] == true) {
                return KeyedSubtree(key: ValueKey(user.uid), child: homeBuilder(user.uid, profile!));
              }
              return profileSetupBuilder?.call(context) ?? const ProfileSetupScreen();
            },
          );
        }

          return loginBuilder?.call(context) ?? const LoginScreen();
        },
      );
}

class PdfSelectionPanel extends StatelessWidget {
  const PdfSelectionPanel({super.key, required this.onPickFile, required this.isPicking});
  final VoidCallback? onPickFile;
  final bool isPicking;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity, padding: const EdgeInsets.all(24),
    decoration: BoxDecoration(color: StudiaColors.paleBlue, borderRadius: BorderRadius.circular(16),
      border: Border.all(color: StudiaColors.conceptBorder)),
    child: Column(children: [
      const Icon(Icons.picture_as_pdf_outlined, size: 48, color: StudiaColors.accent),
      const SizedBox(height: 12),
      const Text('PDF 파일 선택', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
      const SizedBox(height: 8),
      const Text('학습할 강의자료를 선택하세요.', textAlign: TextAlign.center,
        style: TextStyle(fontSize: 14, color: StudiaColors.textSecondary)),
      const SizedBox(height: 16),
      OutlinedButton.icon(
        style: OutlinedButton.styleFrom(backgroundColor: Colors.white, foregroundColor: StudiaColors.accent),
        onPressed: isPicking ? null : onPickFile,
        icon: const Icon(Icons.folder_open),
        label: Text(isPicking ? 'PDF 처리 중...' : '파일 찾아보기'),
      ),
    ]),
  );
}

class PdfUploadPage extends StatefulWidget {
  const PdfUploadPage({super.key, this.initialYear, this.initialSemester, this.initialSubjectId, this.subjectsStreamOverride});
  final int? initialYear;
  final String? initialSemester;
  final String? initialSubjectId;
  final Stream<QuerySnapshot<Map<String, dynamic>>>? subjectsStreamOverride;

  @override
  State<PdfUploadPage> createState() => _PdfUploadPageState();
}

class _PdfUploadPageState extends State<PdfUploadPage> with StudySession<PdfUploadPage> {
  String? selectedFileName;
  String extractedText = '';
  bool isPickingFile = false;
  String summaryText = '';
  bool isSummarizing = false;
  bool isTextExpanded = false;

    // 현재 선택한 학기와 과목 정보
  int selectedYear = DateTime.now().year;
  String selectedSemester =
      DateTime.now().month <= 6 ? '1학기' : '2학기';

  String? selectedSubjectId;
  String? selectedSubjectName;

  @override
  void initState() {
    super.initState();
    selectedYear = widget.initialYear ?? selectedYear;
    selectedSemester = widget.initialSemester ?? selectedSemester;
    selectedSubjectId = widget.initialSubjectId;
  }

  // Firestore 학기 문서 ID (예: 2026-2)
  String get selectedSemesterCode =>
      '$selectedYear-${selectedSemester == '1학기' ? '1' : '2'}';

  Stream<QuerySnapshot<Map<String, dynamic>>> get subjectsStream {
    if (widget.subjectsStreamOverride != null) return widget.subjectsStreamOverride!;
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


  Future<void> pickPdfFile() async {
    if (isPickingFile) return;
    setState(() => isPickingFile = true);
    try {
      final result = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );
      if (!mounted) return;
      if (result.isEmpty) return;
      final file = result.first;
      setState(() {
        selectedFileName = file.name;
        extractedText = '';
        summaryText = '';
        isTextExpanded = false;
      });
      if (file.path == null) {
        throw Exception('PDF 파일 경로를 찾을 수 없습니다.');
      }
      final bytes = await File(file.path!).readAsBytes();
      final document = PdfDocument(inputBytes: bytes);
      String text;
      try {
        text = PdfTextExtractor(document).extractText();
      } finally {
        document.dispose();
      }
      if (!mounted) return;
      setState(() {
        extractedText = text.trim().isEmpty
            ? '추출된 텍스트가 없습니다. 이미지 PDF일 수 있습니다.'
            : text;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('PDF 처리 중 오류가 발생했습니다: $e')),
      );
    } finally {
      if (mounted) setState(() => isPickingFile = false);
    }
  }

  Future<void> summarizePdf() async {
  if (isSummarizing || !sessionValid || extractedText.trim().isEmpty ||
      extractedText.startsWith('추출된 텍스트가 없습니다.')) {
    return;
  }

  setState(() {
    isSummarizing = true;
  });

    try {
      final response = await AiApiClient().summarize(extractedText, sessionSnapshot);
      requireSession();

      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        if (data is! Map<String, dynamic> || data['summary'] is! String ||
            (data['summary'] as String).trim().isEmpty) {
          throw const FormatException('Invalid summary response');
        }

        if (!mounted || !sessionValid) return;

        final generatedSummary = data['summary'] as String;

        setState(() {
          summaryText = generatedSummary;
          isSummarizing = false;
        });

        // AI 요약 완료 후 학습 노트 화면으로 이동
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => StudyNoteScreen(
              fileName: selectedFileName ?? '강의자료',
              summaryText: generatedSummary,
              originalText: extractedText,
              subjectId: selectedSubjectId,
              semesterCode: selectedSemesterCode,
            ),
          ),
        );
      } else {
        throw AiHttpException(response.statusCode, utf8.decode(response.bodyBytes, allowMalformed: true));
      }
    } catch (e) {
      if (!mounted || !sessionValid) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(aiErrorMessage(e))),
      );
    } finally {
      if (mounted) {
        setState(() => isSummarizing = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!sessionValid) return sessionExpired();
    return Scaffold(
      appBar: AppBar(title: const Text('학습 자료 추가')),
      body: SafeArea(child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('학습 과목 선택', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
            const SizedBox(height: 16),
            
            // 학년도 및 학기 선택
            Row(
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
                    ).map((year) {
                      return DropdownMenuItem<int>(
                        value: year,
                        child: Text('$year년'),
                      );
                    }).toList(),
                    onChanged: (value) {
                      if (value == null) return;

                      setState(() {
                        selectedYear = value;
                        selectedSubjectId = null;
                        selectedSubjectName = null;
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
                    items: ['1학기', '2학기'].map((semester) {
                      return DropdownMenuItem<String>(
                        value: semester,
                        child: Text(semester),
                      );
                    }).toList(),
                    onChanged: (value) {
                      if (value == null) return;

                      setState(() {
                        selectedSemester = value;
                        selectedSubjectId = null;
                        selectedSubjectName = null;
                      });
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // 과목 선택
            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: subjectsStream,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Text(
                    '과목 목록을 불러오지 못했습니다.',
                  );
                }

                if (!snapshot.hasData) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                final subjects = snapshot.data!.docs;

                if (subjects.isEmpty) {
                  return const Text(
                    '현재 학기에 등록된 과목이 없습니다. '
                    '수강 과목 관리에서 먼저 과목을 등록해주세요.',
                  );
                }

                final currentSubjectId = subjects.any(
                  (subject) => subject.id == selectedSubjectId,
                )
                    ? selectedSubjectId
                    : null;

                return DropdownButtonFormField<String>(
                  key: ValueKey(
                    '$selectedSemesterCode-$currentSubjectId',
                  ),
                  initialValue: currentSubjectId,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: '수강 과목 선택',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.menu_book),
                  ),
                  hint: const Text('PDF를 저장할 과목을 선택하세요'),
                  items: subjects.map((subject) {
                    final subjectName =
                        subject.data()['name'] as String? ?? '이름 없음';

                    return DropdownMenuItem<String>(
                      value: subject.id,
                      child: Text(subjectName, overflow: TextOverflow.ellipsis),
                    );
                  }).toList(),
                  onChanged: (value) {
                    final selected = subjects.firstWhere(
                      (subject) => subject.id == value,
                    );

                    setState(() {
                      selectedSubjectId = value;
                      selectedSubjectName =
                          selected.data()['name'] as String?;
                    });
                  },
                );
              },
            ),
            const SizedBox(height: 24),
            
            PdfSelectionPanel(onPickFile: selectedSubjectId == null ? null : pickPdfFile, isPicking: isPickingFile),

            const SizedBox(height: 24),
            if (selectedFileName != null) ...[
              Text('선택한 파일: $selectedFileName',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 20),
              const Text('추출된 PDF 텍스트',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column( 
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '추출된 텍스트',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),

                    SelectableText(
                      isTextExpanded || extractedText.length <= 50
                          ? extractedText
                          : '${extractedText.substring(0, 50)}...',
                    ),

                    if (extractedText.length > 50)
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: () {
                            setState(() {
                              isTextExpanded = !isTextExpanded;
                            });
                          },
                          icon: Icon(
                            isTextExpanded
                                ? Icons.expand_less
                                : Icons.expand_more,
                          ),
                          label: Text(
                            isTextExpanded ? '접기' : '더보기',
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

            ],
              // AI 요약하기 버튼
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(backgroundColor: StudiaColors.primary, foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(52), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                onPressed: isSummarizing ||
                        extractedText.trim().length < 10 ||
                        extractedText.startsWith('추출된 텍스트가 없습니다.')
                    ? null
                    : summarizePdf,
                icon: const Icon(Icons.auto_awesome),
                label: Text(
                  isSummarizing ? 'AI 요약 중...' : 'AI 요약하기',
                ),
              ),

              // 요약 중 로딩 표시
              if (isSummarizing) ...[
                const SizedBox(height: 20),
                const Center(
                  child: CircularProgressIndicator(),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Gemini가 강의자료를 분석하고 있습니다...',
                  textAlign: TextAlign.center,
                ),
              ],
          ],
        ),
      )),
    );
  }
}
