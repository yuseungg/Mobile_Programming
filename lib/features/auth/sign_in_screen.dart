// S01 로그인 — 주인: C
// 이메일 · 구글 로그인 (요건 b). 입력 제약은 auth_input_rules.dart.
// 로그인 뒤 프로필이 있으면 S13 안내를 거쳐 홈으로, 없으면(구글 첫 로그인 등) S02 닉네임 정하기로.
// 자동 로그인(앱을 다시 켰을 때)은 S01을 거치지 않으므로 S13도 보이지 않는다 — 로그인 분기(④).
import 'package:flutter/material.dart';

import '../../app/router.dart';
import '../../app/strings.dart';
import '../../app/theme.dart';
import '../../data/repositories.dart';
import '../../shared/widgets/language_toggle.dart';
import '../../shared/widgets/note_buttons.dart';
import '../../shared/widgets/paper_background.dart';
import 'auth_input_rules.dart';
import 'auth_note_widgets.dart';

class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isBusy = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  bool get _canSubmit =>
      !_isBusy &&
      isValidGmail(_emailController.text) &&
      _passwordController.text.isNotEmpty;

  Future<void> _signInWithEmail() => _run(
    () => Repositories.auth.signInWithEmail(
      _emailController.text.trim().toLowerCase(),
      _passwordController.text,
    ),
  );

  Future<void> _signInWithGoogle() => _run(Repositories.auth.signInWithGoogle);

  /// 로그인을 시도하고, 프로필이 있으면 S13 안내로, 없으면 닉네임 정하기로 간다.
  Future<void> _run(Future<String> Function() signIn) async {
    setState(() => _isBusy = true);
    try {
      final userId = await signIn();
      final hasProfile = await Repositories.user.hasProfile(userId);
      if (!mounted) return;
      Navigator.of(context).pushNamedAndRemoveUntil(
        hasProfile ? AppRoutes.intro : AppRoutes.signUpNickname,
        (_) => false,
      );
    } on AuthFailure catch (e) {
      _showMessage(authFailureMessage(e.reason));
    } catch (error) {
      debugPrint('[auth] 알 수 없는 오류: $error');
      _showMessage(AppStrings.authErrorUnknown);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  void _showMessage(String message) {
    if (!mounted || message.isEmpty) return; // 구글 창을 닫은 경우는 조용히
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    // 노트 디자인 (11/30 수정 시안): 종이 위에 바로 — 세로로 쓴 「여백」, 밑줄 입력칸, 흰 붓 자국 로그인
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: PaperBackground(
        child: Stack(
          children: [
            SafeArea(
              child: Center(
                // 태블릿에서는 가운데 한 폭으로
                child: ConstrainedBox(
                  constraints:
                      const BoxConstraints(maxWidth: AppLayout.maxContentWidth),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(36, 72, 36, 32),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(left: 12),
                          child: VerticalTitle(),
                        ),
                        const SizedBox(height: 56),
                        NoteInputField(
                          controller: _emailController,
                          label: AppStrings.signInEmailLabel,
                          hintText: AppStrings.signInEmailHint,
                          // 가입 화면과 같은 안내 — gmail 아니면 버튼만 잠기고 이유가 안 보였음 (12/05)
                          helperText: AppStrings.signUpEmailHelper,
                          keyboardType: TextInputType.emailAddress,
                          inputFormatters: emailInputFormatters,
                          onChanged: (_) => setState(() {}),
                          below: _emailController.text.isNotEmpty && !isValidGmail(_emailController.text)
                              ? Text(AppStrings.signUpEmailInvalid, style: AppText.warningNotice)
                              : null,
                        ),
                        const SizedBox(height: 24),
                        NoteInputField(
                          controller: _passwordController,
                          label: AppStrings.signInPasswordLabel,
                          hintText: AppStrings.signInPasswordHint,
                          obscureText: true,
                          inputFormatters: passwordInputFormatters,
                          onChanged: (_) => setState(() {}),
                        ),
                        const SizedBox(height: 44),
                        // 흰 붓 자국 「로그인」 (속은 FilledButton)
                        Center(
                          child: SizedBox(
                            width: 300,
                            child: HighlighterButton(
                              label: AppStrings.signInButton,
                              image: AppImages.brushWhite,
                              height: 60,
                              onPressed: _canSubmit ? _signInWithEmail : null,
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        Center(
                          child: PillButton(
                            label: AppStrings.signInGoogleButton,
                            onPressed: _isBusy ? null : _signInWithGoogle,
                          ),
                        ),
                        const SizedBox(height: 16),
                        NoteLinkRow(
                          text: AppStrings.signInNoAccount,
                          link: AppStrings.signInGoToSignUp,
                          onPressed: _isBusy
                              ? null
                              : () => Navigator.of(context)
                                  .pushNamed(AppRoutes.signUp),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const LanguageToggleCorner(),
          ],
        ),
      ),
    );
  }
}
