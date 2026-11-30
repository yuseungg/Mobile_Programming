// S10 설정 보기 — 주인: C · 요건 (c) 설정을 기억하는 화면
// 용도별 모델 배정, 말투, 이번 달 사용량. 읽기 전용. 맨 아래에 로그아웃.
// 값은 Repositories.settings에서 읽는다 (Firebase 모드는 기기의 SharedPreferences).
// 탭을 다시 누르거나 S11에서 돌아오면 새로 읽는다 (사용량이 그사이 늘었을 수 있다).
import 'package:flutter/material.dart';

import '../../app/router.dart';
import '../../app/strings.dart';
import '../../app/theme.dart';
import '../../data/models/settings.dart';
import '../../data/repositories.dart';
import '../../data/settings_options.dart';
import '../../shared/widgets/language_toggle.dart';
import '../../shared/widgets/note_buttons.dart';
import '../../shared/widgets/paper_background.dart';
import 'settings_note_widgets.dart';

String toneLabel(Tone tone) => switch (tone) {
      Tone.plain => AppStrings.tonePlain,
      Tone.gentle => AppStrings.toneGentle,
    };

/// 화면 한 번에 필요한 것
typedef _SettingsData = ({
  Settings settings,
  ({int questionCount, int comparisonCount}) usage,
});

Future<_SettingsData> _loadSettingsData() async {
  final repository = Repositories.settings;
  return (
    settings: await repository.load(),
    usage: await repository.usageThisMonth(),
  );
}

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late Future<_SettingsData> _data = _loadSettingsData();

  Future<void> _openEdit() async {
    await Navigator.of(context).pushNamed(AppRoutes.settingsEdit);
    if (!mounted) return;
    // 화살표 함수로 쓰면 대입한 Future가 setState에 돌아가 오류가 난다
    setState(() {
      _data = _loadSettingsData();
    });
  }

  @override
  Widget build(BuildContext context) {
    // 노트 디자인 (11/30): 종이 위에 바로 — 가는 줄로 나눈 표, 노란 붓 자국 버튼
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        centerTitle: true,
        title: Text(AppStrings.settingsTitle, style: settingsTitleStyle),
        actions: const [LanguageToggle()],
      ),
      body: PaperBackground(
        child: SafeArea(
          child: FutureBuilder<_SettingsData>(
            future: _data,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                // 설정을 못 읽어도 로그아웃은 할 수 있어야 한다
                return Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          AppStrings.settingsLoadFailed,
                          style: AppText.bodySub,
                          textAlign: TextAlign.center,
                        ),
                        SizedBox(height: 16),
                        _SignOutButton(),
                      ],
                    ),
                  ),
                );
              }
              final data = snapshot.data;
              if (data == null) {
                return const Center(child: CircularProgressIndicator());
              }
              return _content(data);
            },
          ),
        ),
      ),
    );
  }

  Widget _content(_SettingsData data) {
    final settings = data.settings;

    return Center(
      // 태블릿에서는 가운데 한 폭으로
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: AppLayout.maxContentWidth),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(28, 8, 28, 32),
          children: [
            const Divider(color: AppColors.border, height: 1),
            const SizedBox(height: 26),
            SettingsHeading(AppStrings.settingsModelSection),
            const SizedBox(height: 10),
            Text(AppStrings.settingsModelCaption, style: AppText.caption),
            const SizedBox(height: 18),
            const Divider(color: AppColors.border, height: 1),
            SettingsRow(
              label: AppStrings.settingsQuestionModel,
              child: _ModelValue(model: settings.questionModel),
            ),
            SettingsRow(
              label: AppStrings.settingsComparisonModel,
              child: _ModelValue(model: settings.comparisonModel),
            ),
            SettingsRow(
              label: AppStrings.settingsToneSection,
              child: Text(
                toneLabel(settings.tone),
                style: settingsValueStyle(strong: true),
              ),
            ),
            SettingsRow(
              label: AppStrings.settingsUsageSection,
              child: Text(
                AppStrings.settingsUsage(
                  data.usage.questionCount,
                  data.usage.comparisonCount,
                ),
                style: settingsValueStyle(),
              ),
            ),
            const SizedBox(height: 44),
            // 노란 붓 자국 「설정 바꾸기」 (속은 FilledButton)
            Center(
              child: SizedBox(
                width: 320,
                child: HighlighterButton(
                  label: AppStrings.settingsEditButton,
                  image: AppImages.brushYellow,
                  height: 60,
                  onPressed: _openEdit,
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Center(child: _SignOutButton()),
          ],
        ),
      ),
    );
  }
}

/// S10 · S11 화면 제목 — 가운데 명조
TextStyle get settingsTitleStyle => AppText.screenTitle.copyWith(
      fontFamily: AppFonts.myeongjo,
      fontSize: 22,
    );

/// 로그아웃 — 확인 창을 거쳐 S01로. 이전 화면은 모두 닫는다 (뒤로 가기로 못 돌아오게).
class _SignOutButton extends StatefulWidget {
  const _SignOutButton();

  @override
  State<_SignOutButton> createState() => _SignOutButtonState();
}

class _SignOutButtonState extends State<_SignOutButton> {
  bool _isSigningOut = false;

  Future<void> _signOut() async {
    final isConfirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(AppStrings.settingsSignOutDialogTitle),
        content: Text(
          AppStrings.settingsSignOutDialogBody,
          style: AppText.body,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(AppStrings.settingsSignOutCancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(AppStrings.settingsSignOut),
          ),
        ],
      ),
    );
    if (isConfirmed != true || !mounted) return;

    setState(() {
      _isSigningOut = true;
    });
    try {
      await Repositories.auth.signOut();
      if (!mounted) return;
      Navigator.of(context)
          .pushNamedAndRemoveUntil(AppRoutes.signIn, (_) => false);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isSigningOut = false;
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(AppStrings.settingsSignOutFailed)),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: _isSigningOut ? null : _signOut,
      style: TextButton.styleFrom(
        foregroundColor: AppColors.textSub,
        textStyle: AppText.bodySub.copyWith(
          decoration: TextDecoration.underline,
          decorationColor: AppColors.textSub,
        ),
        minimumSize: const Size(48, 48),
      ),
      child: Text(AppStrings.settingsSignOut),
    );
  }
}

/// 모델 이름(명조) · 짧은 설명
class _ModelValue extends StatelessWidget {
  const _ModelValue({required this.model});

  final String model;

  @override
  Widget build(BuildContext context) {
    final description = modelDescriptionOf(model);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(model, style: settingsValueStyle()),
        if (description.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(description, style: AppText.caption),
        ],
      ],
    );
  }
}
