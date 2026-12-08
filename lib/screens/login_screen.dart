import 'package:flutter/material.dart';
import 'signup_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../theme/studia_theme.dart';
import '../widgets/studia_components.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  bool obscurePassword = true;
  bool isLoading = false;

Future<void> login() async {
  if (isLoading) return;
  final email = emailController.text.trim();
  final password = passwordController.text;

  if (email.isEmpty || password.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('이메일과 비밀번호를 입력해주세요.'),
      ),
    );
    return;
  }

  setState(() => isLoading = true);

  try {
    await FirebaseAuth.instance.signInWithEmailAndPassword(
      email: email,
      password: password,
    );

    // 로그인 성공 시 main.dart에서 자동으로 화면 전환
  } on FirebaseAuthException catch (e) {
    if (!mounted) return;

    String message;

    switch (e.code) {
      case 'invalid-email':
        message = '이메일 형식이 올바르지 않습니다.';
        break;
      case 'invalid-credential':
      case 'wrong-password':
      case 'user-not-found':
        message = '이메일 또는 비밀번호가 올바르지 않습니다.';
        break;
      case 'too-many-requests':
        message = '로그인 시도가 너무 많습니다. 잠시 후 다시 시도해주세요.';
        break;
      case 'network-request-failed':
        message = '네트워크 연결을 확인해주세요.';
        break;
      default:
        message = '로그인 중 오류가 발생했습니다: ${e.code}';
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
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9FAFB),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(child: Container(width: 72, height: 72,
                  decoration: BoxDecoration(color: StudiaColors.primary, borderRadius: BorderRadius.circular(20)),
                  child: const Icon(Icons.auto_stories_rounded, size: 40, color: Colors.white))),

                const SizedBox(height: 20),

                const Text(
                  'Studia',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0B1F3B),
                  ),
                ),

                const SizedBox(height: 8),

                const Text(
                  '나만의 AI 학습 파트너',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 15,
                    color: Colors.grey,
                  ),
                ),

                const SizedBox(height: 24),
                const Text('로그인', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: StudiaColors.textPrimary)),
                const SizedBox(height: 16),

                TextField(
                  controller: emailController,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  autocorrect: false,
                  decoration: InputDecoration(
                    labelText: '이메일',
                    prefixIcon: const Icon(Icons.email_outlined),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                TextField(
                  controller: passwordController,
                  obscureText: obscurePassword,
                  autocorrect: false,
                  enableSuggestions: false,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) { if (!isLoading) login(); },
                  decoration: InputDecoration(
                    labelText: '비밀번호',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      tooltip: obscurePassword ? '비밀번호 표시' : '비밀번호 숨기기',
                      icon: Icon(
                        obscurePassword
                            ? Icons.visibility_off
                            : Icons.visibility,
                      ),
                      onPressed: () {
                        setState(() {
                          obscurePassword = !obscurePassword;
                        });
                      },
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),

                const SizedBox(height: 28),

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: isLoading ? null : login,
                    style: StudiaButtonStyles.primary,
                    child: isLoading ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Text('로그인'),
                  ),
                ),

                const SizedBox(height: 16),

                OutlinedButton(
                    onPressed: () {
                        Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (context) => const SignupScreen(),
                        ),
                        );
                    },
                    style: StudiaButtonStyles.secondary.copyWith(backgroundColor: const WidgetStatePropertyAll(Colors.white)),
                    child: const Text('회원가입'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
