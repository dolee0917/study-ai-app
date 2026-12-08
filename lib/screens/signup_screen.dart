import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../theme/studia_theme.dart';
import '../widgets/studia_components.dart';

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();

  bool isLoading = false;
  bool obscurePassword = true;
  bool obscureConfirm = true;
  String? emailError;
  String? passwordError;
  String? confirmError;

  Future<void> signUp() async {
    if (isLoading) return;
    final email = emailController.text.trim();
    final password = passwordController.text;
    final confirmPassword = confirmPasswordController.text;

    setState(() {
      emailError = email.isEmpty ? '이메일을 입력해주세요.' : null;
      passwordError = password.isEmpty ? '비밀번호를 입력해주세요.' : null;
      confirmError = password != confirmPassword ? '비밀번호가 일치하지 않습니다.' : null;
    });

    if (email.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('이메일과 비밀번호를 입력해주세요.')),
      );
      return;
    }

    if (password != confirmPassword) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('비밀번호가 일치하지 않습니다.')),
      );
      return;
    }

    setState(() => isLoading = true);

    try {
      await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      await FirebaseAuth.instance.signOut();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('회원가입이 완료되었습니다! 학습 정보를 등록해주세요.'),
        ),
        );
        // 로그인 화면으로 돌아가기
    Navigator.of(context).popUntil((route) => route.isFirst);

    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

      setState(() {
        if (e.code == 'email-already-in-use') emailError = '이미 가입된 이메일입니다.';
        if (e.code == 'invalid-email') emailError = '이메일 형식이 올바르지 않습니다.';
        if (e.code == 'weak-password') passwordError = '비밀번호가 너무 약합니다.';
      });

      String message;

      switch (e.code) {
        case 'email-already-in-use':
          message = '이미 가입된 이메일입니다.';
          break;
        case 'invalid-email':
          message = '이메일 형식이 올바르지 않습니다.';
          break;
        case 'weak-password':
          message = '비밀번호가 너무 약합니다.';
          break;
        default:
          message = '회원가입 중 오류가 발생했습니다: ${e.code}';
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('오류가 발생했습니다: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('회원가입')),
      backgroundColor: const Color(0xFFF9FAFB),
      body: SafeArea(child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(
                Icons.person_add_alt_1_rounded,
                size: 65,
                color: Color(0xFF2563EB),
              ),
              const SizedBox(height: 24),

              const Text(
                'Studia 시작하기',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 8),
              const Text('새로운 학습을 시작해 보세요.', textAlign: TextAlign.center, style: TextStyle(color: StudiaColors.textSecondary, fontSize: 14)),
              const SizedBox(height: 24),

              TextField(
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autocorrect: false,
                decoration: InputDecoration(
                  labelText: '이메일',
                  prefixIcon: const Icon(Icons.email_outlined),
                  errorText: emailError,
                ),
              ),

              const SizedBox(height: 16),

              TextField(
                controller: passwordController,
                obscureText: obscurePassword,
                autocorrect: false,
                enableSuggestions: false,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: '비밀번호 (6자 이상)',
                  prefixIcon: const Icon(Icons.lock_outline),
                  errorText: passwordError,
                  suffixIcon: IconButton(tooltip: obscurePassword ? '비밀번호 표시' : '비밀번호 숨기기', onPressed: () => setState(() => obscurePassword = !obscurePassword), icon: Icon(obscurePassword ? Icons.visibility_off : Icons.visibility)),
                ),
              ),

              const SizedBox(height: 16),

              TextField(
                controller: confirmPasswordController,
                obscureText: obscureConfirm,
                autocorrect: false,
                enableSuggestions: false,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) { if (!isLoading) signUp(); },
                decoration: InputDecoration(
                  labelText: '비밀번호 확인',
                  prefixIcon: const Icon(Icons.lock_outline),
                  errorText: confirmError,
                  suffixIcon: IconButton(tooltip: obscureConfirm ? '비밀번호 확인 표시' : '비밀번호 확인 숨기기', onPressed: () => setState(() => obscureConfirm = !obscureConfirm), icon: Icon(obscureConfirm ? Icons.visibility_off : Icons.visibility)),
                ),
              ),

              const SizedBox(height: 28),

              SizedBox(
                child: ElevatedButton(
                  onPressed: isLoading ? null : signUp,
                  style: StudiaButtonStyles.primary,
                  child: isLoading
                      ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Text(
                          '회원가입',
                          style: TextStyle(fontSize: 17),
                        ),
                ),
              ),
              const SizedBox(height: 12),
              TextButton(onPressed: isLoading ? null : () => Navigator.of(context).pop(), child: const Text('로그인으로 돌아가기')),
            ],
          ),
        ),
      )),
    );
  }
}
