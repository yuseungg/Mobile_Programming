// S01 · S02 노트 디자인 조각 — 주인: C
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/language.dart';
import '../../app/strings.dart';
import '../../app/theme.dart';

/// 노트 위 입력칸 — 위에 라벨, 밑줄 한 줄, 쓴 글씨는 파란 손글씨.
/// 비밀번호는 파란 점(●)으로 가린다. 아래에 도움말 · 안내([below])
class NoteInputField extends StatelessWidget {
  const NoteInputField({
    super.key,
    required this.controller,
    required this.label,
    this.hintText,
    this.helperText,
    this.obscureText = false,
    this.keyboardType,
    this.inputFormatters,
    this.onChanged,
    this.below,
  });

  final TextEditingController controller;
  final String label;
  final String? hintText;
  final String? helperText;
  final bool obscureText;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onChanged;
  final Widget? below;

  static const _line = UnderlineInputBorder(
    borderSide: BorderSide(color: AppColors.textSub, width: 1.2),
  );

  @override
  Widget build(BuildContext context) {
    final ink = AppText.myHand.copyWith(height: 1.3);
    final helper = helperText;
    final belowWidget = below;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(label, style: AppText.label.copyWith(fontSize: 14)),
        TextField(
          controller: controller,
          obscureText: obscureText,
          obscuringCharacter: '●',
          keyboardType: keyboardType,
          inputFormatters: inputFormatters,
          onChanged: onChanged,
          cursorColor: AppColors.myInk,
          style: obscureText
              ? ink.copyWith(fontSize: 18, letterSpacing: 3)
              : ink,
          decoration: InputDecoration(
            hintText: hintText,
            hintStyle: ink.copyWith(color: AppColors.textFaint),
            filled: false,
            isDense: true,
            contentPadding: const EdgeInsets.fromLTRB(4, 10, 4, 8),
            border: _line,
            enabledBorder: _line,
            disabledBorder: _line,
            focusedBorder: const UnderlineInputBorder(
              borderSide: BorderSide(color: AppColors.myInk, width: 2),
            ),
          ),
        ),
        if (helper != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(helper, style: AppText.caption),
          ),
        if (belowWidget != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: belowWidget,
          ),
      ],
    );
  }
}

/// 「구글로 시작하기」 — 종이색 알약에 잉크 테두리 (속은 OutlinedButton)
class PillButton extends StatelessWidget {
  const PillButton({super.key, required this.label, this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        backgroundColor: AppColors.input,
        foregroundColor: AppColors.poemInk,
        disabledForegroundColor: AppColors.textFaint,
        textStyle: AppText.button.copyWith(fontSize: 16),
        minimumSize: const Size(260, 52),
        side: const BorderSide(color: AppColors.poemInk, width: 1.4),
        shape: const StadiumBorder(),
      ),
      child: Text(label),
    );
  }
}

/// 「계정이 없다면 가입하기」 — 안내 + 밑줄 친 글씨 단추
class NoteLinkRow extends StatelessWidget {
  const NoteLinkRow({
    super.key,
    required this.text,
    required this.link,
    required this.onPressed,
  });

  final String text;
  final String link;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(text, style: AppText.bodySub),
        TextButton(
          onPressed: onPressed,
          style: TextButton.styleFrom(
            foregroundColor: AppColors.accent,
            textStyle: AppText.button.copyWith(
              decoration: TextDecoration.underline,
              decorationColor: AppColors.accent,
            ),
            minimumSize: const Size(48, 48),
          ),
          child: Text(link),
        ),
      ],
    );
  }
}

/// S02 닉네임 — 밑줄 위에 앱이 정해 준 이름 + 오른쪽 「다른 닉네임」, 아래 안내.
/// 입력칸이 아니다 (새로고침으로만 바뀐다)
class NicknameSlip extends StatelessWidget {
  const NicknameSlip({super.key, required this.nickname, required this.onRefresh});

  final String nickname;
  final VoidCallback? onRefresh;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(AppStrings.signUpNicknameLabel,
            style: AppText.label.copyWith(fontSize: 14)),
        Container(
          padding: const EdgeInsets.only(left: 4, top: 4, bottom: 2),
          decoration: const BoxDecoration(
            border: Border(
              bottom: BorderSide(color: AppColors.textSub, width: 1.2),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  nickname,
                  style: AppText.nicknameSlip,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Tooltip(
                message: AppStrings.signUpNicknameRefresh,
                excludeFromSemantics: true,
                child: TextButton.icon(
                  onPressed: onRefresh,
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.poemInk,
                    textStyle: AppText.button,
                    minimumSize: const Size(48, 48),
                  ),
                  icon: const Icon(Icons.refresh_rounded, size: 22),
                  label: Text(AppStrings.signUpNicknameRefresh),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(AppStrings.signUpNicknameNotice, style: AppText.caption),
      ],
    );
  }
}

/// S01 세로로 쓴 「여백」 — 오른쪽에 가는 세로선, 그 옆에 부제.
///
/// 제목 「여백」은 앱 이름이라 언어와 상관없이 한글 그대로, 로고처럼 쓴다 (11/30 B안).
/// 부제는 KR이면 한 글자씩 세로로, EN이면 90도 돌려(RotatedBox) 위에서 아래로 읽힌다.
/// 세로선은 부제 길이에 맞춘다
class VerticalTitle extends StatelessWidget {
  const VerticalTitle({super.key});

  /// 앱 이름 — 번역하지 않는다 (strings.dart의 appName을 쓰지 않는 이유)
  static const name = '여백';

  /// 가는 세로선 — 테스트가 길이를 잰다
  static const lineKey = ValueKey('vertical-title-line');

  @override
  Widget build(BuildContext context) {
    final subtitle = AppStrings.appVerticalSubtitle;
    final nameStyle =
        AppText.appName.copyWith(fontSize: 60, letterSpacing: 0, height: 1.25);
    final subStyle = AppText.bodySub.copyWith(height: 1.55);

    final Widget sub = isEnglish
        ? RotatedBox(
            quarterTurns: 1,
            child: Text(subtitle, style: subStyle, softWrap: false),
          )
        : Column(
            children: [
              for (final ch in subtitle.characters)
                ch == ' '
                    ? const SizedBox(height: 12)
                    : Text(ch, style: subStyle),
            ],
          );

    return Semantics(
      label: '$name, $subtitle',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min, // S13에서는 가운데에 둔다
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(name.characters.join('\n'), style: nameStyle),
          const SizedBox(width: 22),
          // 세로선 길이 = 부제 길이 (IntrinsicHeight로 부제 높이에 맞춘다)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(key: lineKey, width: 1.2, color: AppColors.textSub),
                const SizedBox(width: 16),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: sub,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
