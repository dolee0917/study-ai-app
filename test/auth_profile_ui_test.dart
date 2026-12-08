import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:study_ai_app/screens/login_screen.dart';
import 'package:study_ai_app/screens/profile_setup_screen.dart';
import 'package:study_ai_app/screens/signup_screen.dart';
import 'package:study_ai_app/theme/studia_theme.dart';

void main() {
  Widget app(Widget page) => MaterialApp(theme: buildStudiaTheme(), home: page);

  testWidgets('로그인 화면에서 비밀번호 표시를 전환하고 빈 입력을 검증한다', (tester) async {
    await tester.pumpWidget(app(const LoginScreen()));
    expect(find.text('Studia'), findsOneWidget);
    expect(find.text('나만의 AI 학습 파트너'), findsOneWidget);
    final password = find.byType(TextField).at(1);
    expect(tester.widget<TextField>(password).obscureText, isTrue);
    await tester.tap(find.byTooltip('비밀번호 표시'));
    await tester.pump();
    expect(tester.widget<TextField>(password).obscureText, isFalse);
    await tester.tap(find.widgetWithText(ElevatedButton, '로그인'));
    await tester.pump();
    expect(find.text('이메일과 비밀번호를 입력해주세요.'), findsOneWidget);
    expect(find.text('내 정보'), findsNothing);
  });

  testWidgets('회원가입 확인 비밀번호와 오류 및 표시 전환', (tester) async {
    await tester.pumpWidget(app(const SignupScreen()));
    await tester.enterText(find.byType(TextField).at(0), 'student@example.com');
    await tester.enterText(find.byType(TextField).at(1), 'password');
    await tester.enterText(find.byType(TextField).at(2), 'different');
    await tester.ensureVisible(find.widgetWithText(ElevatedButton, '회원가입'));
    await tester.tap(find.widgetWithText(ElevatedButton, '회원가입'));
    await tester.pump();
    expect(find.text('비밀번호가 일치하지 않습니다.'), findsWidgets);
    await tester.ensureVisible(find.byTooltip('비밀번호 확인 표시'));
    await tester.tap(find.byTooltip('비밀번호 확인 표시'));
    await tester.pump();
    expect(tester.widget<TextField>(find.byType(TextField).at(2)).obscureText, isFalse);
    expect(find.text('내 정보'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('320 너비와 확대 글자에서 가입 오류 및 프로필 입력을 스크롤한다', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.view.viewInsets = const FakeViewPadding(bottom: 250);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetViewInsets);
    Widget small(Widget page) => MaterialApp(theme: buildStudiaTheme(),
      builder: (context, child) => MediaQuery(data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.5)), child: child!), home: page);
    await tester.pumpWidget(small(const SignupScreen()));
    await tester.ensureVisible(find.widgetWithText(ElevatedButton, '회원가입'));
    await tester.tap(find.widgetWithText(ElevatedButton, '회원가입'));
    await tester.pumpAndSettle();
    expect(find.text('이메일을 입력해주세요.'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(small(const ProfileSetupScreen()));
    expect(find.text('프로필 등록'), findsOneWidget);
    await tester.ensureVisible(find.widgetWithText(ElevatedButton, '학습 시작하기'));
    expect(find.widgetWithText(ElevatedButton, '학습 시작하기'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('프로필 수정 화면에 기존 필드를 채운다', (tester) async {
    await tester.pumpWidget(app(const ProfileSetupScreen(editUserId: 'alice', initialProfile: {
      'name': '긴 이름', 'school': '긴 학교', 'major': '긴 전공',
      'grade': '3학년', 'semester': '2학기', 'purpose': '시험 대비',
    })));
    expect(find.text('프로필 수정'), findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField).at(0)).controller!.text, '긴 이름');
    expect(tester.widget<TextField>(find.byType(TextField).at(1)).controller!.text, '긴 학교');
    expect(tester.widget<TextField>(find.byType(TextField).at(2)).controller!.text, '긴 전공');
    expect(find.text('3학년'), findsOneWidget);
    expect(find.text('2학기'), findsOneWidget);
    expect(find.text('내 정보'), findsNothing);
  });
}
