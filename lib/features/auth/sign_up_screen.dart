// S02 가입 — 주인: C
// 이메일 가입 + 무작위 닉네임 (요건 b). 입력 제약은 auth_input_rules.dart.
// 가입 직후에는 S13을 건너뛰고 바로 홈으로 — 보여 줄 기록이 아직 없다 (PR #27 리뷰).
//
// [isNicknameOnly]: 구글로 처음 로그인한 사람처럼 계정은 있는데 프로필이 없을 때.
// 이메일 · 비밀번호 칸을 숨기고 닉네임만 정한다 (화면을 새로 만들지 않고 S02를 다시 쓴다).
import 'package:flutter/material.dart';

import '../../app/language.dart';
import '../../app/router.dart';
import '../../app/strings.dart';
import '../../app/theme.dart';
import '../../data/nickname_words.dart';
import '../../data/repositories.dart';
import '../../shared/widgets/language_toggle.dart';
import '../../shared/widgets/note_buttons.dart';
import '../../shared/widgets/note_sheet.dart';
import '../../shared/widgets/paper_background.dart';
import 'auth_input_rules.dart';
import 'auth_note_widgets.dart';

class SignUpScreen extends StatefulWidget {
  const SignUpScreen({super.key, this.isNicknameOnly = false});

  final bool isNicknameOnly;

  @override
  State<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends State<SignUpScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _passwordConfirmController = TextEditingController();
  // 닉네임은 화면 언어로 짓는다. 가입 전에 KR / EN을 바꾸면 build에서 그 언어로 다시 짓는다.
  bool _nicknameIsEnglish = isEnglish;
  String _nickname = drawNickname(english: isEnglish);
  bool _isBusy = false;

  /// 계정은 만들었는데 프로필 저장이 실패했을 때, 다시 누르면 계정을 또 만들지 않는다.
  String? _createdUserId;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _passwordConfirmController.dispose();
    super.dispose();
  }

  bool get _isEmailValid => isValidGmail(_emailController.text);
  bool get _isPasswordValid => isValidPassword(_passwordController.text);
  bool get _isPasswordConfirmed =>
      _passwordConfirmController.text == _passwordController.text;

  bool get _canSubmit =>
      !_isBusy &&
      (widget.isNicknameOnly ||
          (_isEmailValid && _isPasswordValid && _isPasswordConfirmed));

  void _refreshNickname() {
    setState(() => _nickname = drawNickname(english: isEnglish, except: _nickname));
  }

  Future<void> _submit() async {
    setState(() => _isBusy = true);
    try {
      final userId = widget.isNicknameOnly
          ? Repositories.auth.currentUserId
          : (_createdUserId ??= await Repositories.auth.signUpWithEmail(
              _emailController.text.trim().toLowerCase(),
              _passwordController.text,
            ));
      if (userId == null) {
        // 닉네임만 정하는 화면인데 로그인이 풀린 경우
        _goToSignIn();
        return;
      }

      final confirmed = await Repositories.user.createProfile(userId, _nickname);
      if (!mounted) return;
      if (confirmed != _nickname) {
        _showMessage(AppStrings.signUpNicknameAdjusted(confirmed));
      }
      Navigator.of(context).pushNamedAndRemoveUntil(AppRoutes.home, (_) => false);
    } on AuthFailure catch (e) {
      _showMessage(authFailureMessage(e.reason));
    } catch (error) {
      debugPrint('[auth] 알 수 없는 오류: $error');
      _showMessage(AppStrings.authErrorUnknown);
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  /// 닉네임만 정하는 화면에서 다른 계정으로 — 로그아웃하고 S01로
  Future<void> _useOtherAccount() async {
    await Repositories.auth.signOut();
    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil(AppRoutes.signIn, (_) => false);
  }

  void _goToSignIn() {
    final navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.pop();
    } else {
      navigator.pushReplacementNamed(AppRoutes.signIn);
    }
  }

  void _showMessage(String message) {
    if (!mounted || message.isEmpty) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    // 가입 전에 KR / EN을 바꾸면 앱 전체가 다시 그려진다 — 그때 닉네임도 그 언어로 새로 짓는다
    if (_nicknameIsEnglish != isEnglish) {
      _nicknameIsEnglish = isEnglish;
      _nickname = drawNickname(english: isEnglish);
    }
    final isNicknameOnly = widget.isNicknameOnly;
    final showEmailError = _emailController.text.isNotEmpty && !_isEmailValid;
    final showPasswordShort = _passwordController.text.isNotEmpty &&
        _passwordController.text.length < minPasswordLength;

    // 노트 디자인 (11/29): 종이 배경을 AppBar 뒤까지 — 노트 한 장에 입력칸
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text(
          isNicknameOnly
              ? AppStrings.nicknameOnlyTitle
              : AppStrings.signUpTitle,
          style: AppText.screenTitle,
        ),
        automaticallyImplyLeading: !isNicknameOnly,
        actions: const [LanguageToggle()],
      ),
      body: PaperBackground(
        child: SafeArea(
          child: Center(
            // 태블릿에서는 가운데 한 폭으로
            child: ConstrainedBox(
              constraints:
                  const BoxConstraints(maxWidth: AppLayout.maxContentWidth),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(12, 12, 16, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    NoteSheet(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 24, 16, 32),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              isNicknameOnly
                                  ? AppStrings.nicknameOnlyHeading
                                  : AppStrings.signUpHeading,
                              style: AppText.poemTitle.copyWith(fontSize: 30),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              isNicknameOnly
                                  ? AppStrings.nicknameOnlySubheading
                                  : AppStrings.signUpSubheading,
                              style: AppText.bodySub,
                            ),
                            const SizedBox(height: 28),
                            if (!isNicknameOnly) ...[
                              NoteInputField(
                                controller: _emailController,
                                label: AppStrings.signInEmailLabel,
                                hintText: AppStrings.signInEmailHint,
                                helperText: AppStrings.signUpEmailHelper,
                                keyboardType: TextInputType.emailAddress,
                                inputFormatters: emailInputFormatters,
                                onChanged: (_) => setState(() {}),
                                below: showEmailError
                                    ? Text(AppStrings.signUpEmailInvalid,
                                        style: AppText.warningNotice)
                                    : null,
                              ),
                              const SizedBox(height: 20),
                              NoteInputField(
                                controller: _passwordController,
                                label: AppStrings.signInPasswordLabel,
                                hintText: AppStrings.signUpPasswordHint,
                                helperText: AppStrings.signUpPasswordRule,
                                obscureText: true,
                                inputFormatters: passwordInputFormatters,
                                onChanged: (_) => setState(() {}),
                                below: showPasswordShort
                                    ? Text(
                                        AppStrings.signUpPasswordTooShort(
                                            minPasswordLength),
                                        style: AppText.warningNotice)
                                    : null,
                              ),
                              const SizedBox(height: 20),
                              NoteInputField(
                                controller: _passwordConfirmController,
                                label: AppStrings.signUpPasswordConfirmLabel,
                                hintText: AppStrings.signUpPasswordConfirmHint,
                                obscureText: true,
                                inputFormatters: passwordInputFormatters,
                                onChanged: (_) => setState(() {}),
                                below: _PasswordMatch(
                                  password: _passwordController,
                                  confirm: _passwordConfirmController,
                                ),
                              ),
                              const SizedBox(height: 26),
                            ],
                            Text(AppStrings.signUpNicknameLabel,
                                style: AppText.label.copyWith(fontSize: 14)),
                            const SizedBox(height: 10),
                            NicknameSlip(
                              nickname: _nickname,
                              onRefresh: _isBusy ? null : _refreshNickname,
                            ),
                            const SizedBox(height: 14),
                            Text(AppStrings.signUpNicknameNotice,
                                style: AppText.caption),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 28),
                    // 형광펜 「가입하기 / 시작하기」 (속은 FilledButton)
                    Center(
                      child: SizedBox(
                        width: 300,
                        child: HighlighterButton(
                          label: isNicknameOnly
                              ? AppStrings.nicknameOnlyButton
                              : AppStrings.signUpButton,
                          height: 56,
                          onPressed: _canSubmit ? _submit : null,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (isNicknameOnly)
                      Center(
                        child: TextButton(
                          onPressed: _isBusy ? null : _useOtherAccount,
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.accent,
                            textStyle: AppText.button,
                          ),
                          child: Text(AppStrings.nicknameOnlyOtherAccount),
                        ),
                      )
                    else
                      NoteLinkRow(
                        text: AppStrings.signUpHaveAccount,
                        link: AppStrings.signUpGoToSignIn,
                        onPressed: _isBusy ? null : _goToSignIn,
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 비밀번호 확인 칸 바로 아래 — 일치 여부 표시
class _PasswordMatch extends StatelessWidget {
  const _PasswordMatch({required this.password, required this.confirm});

  final TextEditingController password;
  final TextEditingController confirm;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([password, confirm]),
      builder: (context, _) {
        if (confirm.text.isEmpty) return const SizedBox.shrink();
        final isMatch = password.text == confirm.text;
        return Row(
          children: [
            Icon(
              isMatch ? Icons.check_circle : Icons.error_outline,
              size: 16,
              color: isMatch ? AppColors.confirmed : AppColors.accent,
            ),
            const SizedBox(width: 6),
            Text(
              isMatch
                  ? AppStrings.signUpPasswordMatch
                  : AppStrings.signUpPasswordMismatch,
              style: isMatch ? AppText.confirmedNotice : AppText.warningNotice,
            ),
          ],
        );
      },
    );
  }
}
