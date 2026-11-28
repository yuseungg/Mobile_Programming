// S01 로그인 — 주인: C
// 이메일 · 구글 로그인 (요건 b). 입력 제약은 auth_input_rules.dart.
// 로그인 뒤 프로필이 있으면 S13 안내를 거쳐 홈으로, 없으면(구글 첫 로그인 등) S02 닉네임 정하기로.
// 자동 로그인(앱을 다시 켰을 때)은 S01을 거치지 않으므로 S13도 보이지 않는다 — 로그인 분기(④).
import 'package:flutter/material.dart';

import '../../app/router.dart';
import '../../app/strings.dart';
import '../../app/theme.dart';
import '../../data/fakes/fake_data.dart';
import '../../data/repositories.dart';
import '../../shared/widgets/language_toggle.dart';
import '../../shared/widgets/note_buttons.dart';
import '../../shared/widgets/note_sheet.dart';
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
    // 앱 이름 아래 한 줄 — 서시 9행 (마지막 행)
    final seosi = FakeData.poemById('seosi');
    final quote = seosi.lineAt(9);

    // 노트 디자인 (11/29): 종이 배경 위 노트 한 장 — 노트 위에 책 읽는 마스코트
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
                    padding: const EdgeInsets.fromLTRB(12, 96, 16, 32),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            NoteSheet(
                              child: Padding(
                                padding:
                                    const EdgeInsets.fromLTRB(16, 28, 16, 28),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    Text(
                                      AppStrings.appName,
                                      style: AppText.appName
                                          .copyWith(fontSize: 56),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(AppStrings.appSubtitle,
                                        style: AppText.bodySub),
                                    const SizedBox(height: 18),
                                    Wrap(
                                      spacing: 10,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.end,
                                      children: [
                                        Text(
                                          quote,
                                          style: AppText.myHand.copyWith(
                                            color: AppColors.poemInk,
                                            fontSize: 22,
                                            height: 1.4,
                                          ),
                                        ),
                                        Text('— ${seosi.author}',
                                            style: AppText.caption),
                                      ],
                                    ),
                                    const SizedBox(height: 32),
                                    NoteInputField(
                                      controller: _emailController,
                                      label: AppStrings.signInEmailLabel,
                                      hintText: AppStrings.signInEmailHint,
                                      keyboardType: TextInputType.emailAddress,
                                      inputFormatters: emailInputFormatters,
                                      onChanged: (_) => setState(() {}),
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
                                  ],
                                ),
                              ),
                            ),
                            // 노트 윗변에 걸터앉은 마스코트 (장식 — 누를 수 없음)
                            Positioned(
                              top: -88,
                              right: 72,
                              child: IgnorePointer(
                                child: Image.asset(
                                  AppImages.mascotReading,
                                  width: 96,
                                  errorBuilder: (context, error, stack) =>
                                      const SizedBox.shrink(),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 28),
                        // 형광펜 「로그인」 (속은 FilledButton)
                        Center(
                          child: SizedBox(
                            width: 300,
                            child: HighlighterButton(
                              label: AppStrings.signInButton,
                              height: 56,
                              onPressed: _canSubmit ? _signInWithEmail : null,
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        const NoteOrDivider(),
                        const SizedBox(height: 18),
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
