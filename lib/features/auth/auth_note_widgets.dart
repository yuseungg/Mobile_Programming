// S01 · S02 노트 디자인 조각 — 주인: C
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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

/// 「또는」 — 양쪽에 가는 줄
class NoteOrDivider extends StatelessWidget {
  const NoteOrDivider({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(child: Divider(color: AppColors.border)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(AppStrings.signInOr, style: AppText.caption),
        ),
        const Expanded(child: Divider(color: AppColors.border)),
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

/// S02 닉네임 — 종이 쪽지에 쓴 이름 + 「다른 닉네임」. 입력칸이 아니다
class NicknameSlip extends StatelessWidget {
  const NicknameSlip({super.key, required this.nickname, required this.onRefresh});

  final String nickname;
  final VoidCallback? onRefresh;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 14,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Container(
          constraints: const BoxConstraints(minWidth: 180),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          decoration: const BoxDecoration(
            color: AppColors.memo,
            boxShadow: [
              BoxShadow(
                color: AppColors.stickyShadow,
                blurRadius: 6,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: Text(nickname, style: AppText.nicknameSlip),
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
    );
  }
}
