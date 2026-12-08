import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../theme/studia_theme.dart';
import '../widgets/studia_components.dart';

class ProfileSetupScreen extends StatefulWidget {
  const ProfileSetupScreen({super.key, this.editUserId, this.initialProfile});

  final String? editUserId;
  final Map<String, dynamic>? initialProfile;

  @override
  State<ProfileSetupScreen> createState() =>
      _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  final nameController = TextEditingController();
  final schoolController = TextEditingController();
  final majorController = TextEditingController();

  String selectedGrade = '1학년';
  String selectedSemester = '1학기';
  String selectedPurpose = '시험 대비';
  
  bool isSaving = false;

  @override
  void initState() {
    super.initState();
    final profile = widget.initialProfile;
    if (widget.editUserId == null || profile == null) return;
    nameController.text = profile['name'] is String ? profile['name'] as String : '';
    schoolController.text = profile['school'] is String ? profile['school'] as String : '';
    majorController.text = profile['major'] is String ? profile['major'] as String : '';
    if (['1학년', '2학년', '3학년', '4학년', '5학년 이상'].contains(profile['grade'])) {
      selectedGrade = profile['grade'] as String;
    }
    if (['1학기', '2학기'].contains(profile['semester'])) {
      selectedSemester = profile['semester'] as String;
    }
    if (profile['purpose'] == '시험 대비') selectedPurpose = '시험 대비';
  }

Future<void> saveProfile() async {
  if (isSaving) return;
  final user = FirebaseAuth.instance.currentUser;

  if (user == null || (widget.editUserId != null && user.uid != widget.editUserId)) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('로그인 정보가 없습니다. 다시 로그인해주세요.')),
    );
    return;
  }

  final name = nameController.text.trim();
  final school = schoolController.text.trim();
  final major = majorController.text.trim();

  if (name.isEmpty || school.isEmpty || major.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('이름, 학교, 전공을 모두 입력해주세요.')),
    );
    return;
  }

  setState(() => isSaving = true);

  try {
    final ref = FirebaseFirestore.instance.collection('users').doc(user.uid);
    final fields = {
          'name': name,
          'school': school,
          'major': major,
          'grade': selectedGrade,
          'semester': selectedSemester,
          'purpose': selectedPurpose,
    };
    if (widget.editUserId != null) {
      await ref.update(fields);
    } else {
      await ref.set({
          ...fields,
          'profileCompleted': true,
          'createdAt': FieldValue.serverTimestamp(),
        });
    }

    if (!mounted) return;

    if (widget.editUserId != null) {
      Navigator.pop(context);
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('학습 프로필이 저장되었습니다!')),
    );

    // 다음 단계에서 홈 화면으로 이동하는 기능 연결
  } on FirebaseException catch (e) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('저장 실패: ${e.code}')),
    );
  } catch (e) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('오류가 발생했습니다: $e')),
    );
  } finally {
    if (mounted) {
      setState(() => isSaving = false);
    }
  }
}
  @override
  void dispose() {
    nameController.dispose();
    schoolController.dispose();
    majorController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      appBar: AppBar(
        title: Text(widget.editUserId == null ? '프로필 등록' : '프로필 수정'),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(
                  Icons.school_rounded,
                  size: 64,
                  color: Color(0xFF2563EB),
                ),

                const SizedBox(height: 16),

                Text(
                  widget.editUserId == null ? '학습 정보를 등록해주세요' : '학습 정보를 수정해주세요',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 8),

                const Text(
                  '나의 학습 환경을 설정해 주세요.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey),
                ),

                const SizedBox(height: 32),
                const Text('이름, 학교, 전공은 필수 입력 항목입니다.', style: TextStyle(color: StudiaColors.textSecondary, fontSize: 13)),
                const SizedBox(height: 16),

                TextField(
                  controller: nameController,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: '이름 또는 닉네임',
                    border: OutlineInputBorder(),
                  ),
                ),

                const SizedBox(height: 16),

                TextField(
                  controller: schoolController,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: '학교',
                    border: OutlineInputBorder(),
                  ),
                ),

                const SizedBox(height: 16),

                TextField(
                  controller: majorController,
                  textInputAction: TextInputAction.done,
                  decoration: const InputDecoration(
                    labelText: '전공(학과)',
                    border: OutlineInputBorder(),
                  ),
                ),

                const SizedBox(height: 16),

                DropdownButtonFormField<String>(
                  initialValue: selectedGrade,
                  decoration: const InputDecoration(
                    labelText: '학년',
                    border: OutlineInputBorder(),
                  ),
                  items: ['1학년', '2학년', '3학년', '4학년', '5학년 이상']
                      .map(
                        (grade) => DropdownMenuItem(
                          value: grade,
                          child: Text(grade),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => selectedGrade = value);
                    }
                  },
                ),

                const SizedBox(height: 16),

                DropdownButtonFormField<String>(
                  initialValue: selectedSemester,
                  decoration: const InputDecoration(
                    labelText: '학기',
                    border: OutlineInputBorder(),
                  ),
                  items: ['1학기', '2학기']
                      .map(
                        (semester) => DropdownMenuItem(
                          value: semester,
                          child: Text(semester),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => selectedSemester = value);
                    }
                  },
                ),

                const SizedBox(height: 16),

                DropdownButtonFormField<String>(
                  initialValue: selectedPurpose,
                  decoration: const InputDecoration(
                    labelText: '학습 목적',
                    border: OutlineInputBorder(),
                  ),
                  items: ['시험 대비']
                      .map(
                        (purpose) => DropdownMenuItem(
                          value: purpose,
                          child: Text(purpose),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => selectedPurpose = value);
                    }
                  },
                ),

                const SizedBox(height: 28),

                SizedBox(
                  child: ElevatedButton(
                    onPressed: isSaving ? null : saveProfile,
                    style: StudiaButtonStyles.primary,
                    child: isSaving ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : Text(
                      widget.editUserId == null ? '학습 시작하기' : '저장하기',
                      style: const TextStyle(fontSize: 17),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
