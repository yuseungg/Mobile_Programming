// S06 노트 디자인 조각 — 주인: C (화면 로직은 save_screen, 주인 B)
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/strings.dart';
import '../../app/theme.dart';
import '../../data/models/poem.dart';
import '../../shared/widgets/char_counter.dart';
import '../../shared/widgets/lined_note.dart';
import '../../shared/widgets/note_sheet.dart';
import '../chat/chat_note_widgets.dart';

/// 「대화에서 확인한 줄」 — 종이 한 장에 근거 행만 형광펜으로
class EvidenceSlip extends StatelessWidget {
  const EvidenceSlip({super.key, required this.poem, required this.lines});

  final Poem poem;
  final List<int> lines;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.paper,
        image: DecorationImage(
          image: AssetImage(AppImages.pageSingle),
          fit: BoxFit.cover,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.stickyShadow,
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(AppStrings.saveEvidenceLabel, style: AppText.label),
          const SizedBox(height: 6),
          for (final lineNo in lines)
            PoemSlipLine(
              lineNo: lineNo,
              text: poem.lineAt(lineNo),
              isEvidence: true,
            ),
        ],
      ),
    );
  }
}

/// 노트 위에 손글씨로 고쳐 쓰는 내 해석 — 줄은 글씨 줄 높이에 맞춰 긋고,
/// 글이 길어지면 노트가 같이 길어진다. 오른쪽 아래에 글자 수
class InterpretationNote extends StatelessWidget {
  const InterpretationNote({
    super.key,
    required this.controller,
    required this.readOnly,
    required this.minLines,
    this.maxLength = 500,
    this.onChanged,
  });

  final TextEditingController controller;
  final bool readOnly;

  /// 비어 있어도 이만큼 줄을 보여 준다 (화면 높이에 맞춰 정함)
  final int minLines;
  final int maxLength;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return NoteSheet(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 14, 10, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            LinedNote(
              child: TextField(
                controller: controller,
                readOnly: readOnly,
                minLines: minLines,
                maxLines: null,
                onChanged: onChanged,
                // 웹 기본값은 한글 조합 중엔 제한을 풀어서 500자 넘어감 → 조합 중에도 막는다
                inputFormatters: [
                  LengthLimitingTextInputFormatter(
                    maxLength,
                    maxLengthEnforcement: MaxLengthEnforcement.enforced,
                  ),
                ],
                style: AppText.myHand,
                cursorColor: AppColors.myInk,
                decoration: const InputDecoration(
                  isCollapsed: true,
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  disabledBorder: InputBorder.none,
                  contentPadding: EdgeInsets.zero,
                ),
              ),
            ),
            const SizedBox(height: 4),
            CharCounter(controller: controller, max: maxLength),
          ],
        ),
      ),
    );
  }
}

/// 「□ 모두의 대화에 공개하기」 — 손으로 그린 듯한 네모 칸 (속은 CheckboxListTile)
class PublicCheck extends StatelessWidget {
  const PublicCheck({
    super.key,
    required this.value,
    required this.unsharing,
    required this.onChanged,
  });

  final bool value;

  /// 공개했던 걸 지금 껐는지 — 저장하면 내려간다고 아래에 적는다
  final bool unsharing;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final enabled = onChanged != null;
    return CheckboxListTile(
      value: value,
      onChanged: enabled ? (v) => onChanged!(v ?? false) : null,
      controlAffinity: ListTileControlAffinity.leading,
      contentPadding: EdgeInsets.zero,
      dense: true,
      activeColor: AppColors.poemInk,
      checkColor: AppColors.paper,
      side: BorderSide(
        color: enabled ? AppColors.poemInk : AppColors.textFaint,
        width: 1.6,
      ),
      shape: const RoundedRectangleBorder(),
      checkboxShape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(2)),
      ),
      title: Text(
        AppStrings.savePublicLabel,
        style: AppText.myHand.copyWith(
          color: AppColors.poemInk,
          fontSize: 22,
          height: 1.3,
        ),
      ),
      subtitle: Text(
        unsharing ? AppStrings.savePublicOff : AppStrings.savePublicCaption,
        style: AppText.caption,
      ),
    );
  }
}
