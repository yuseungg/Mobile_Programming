// S07 노트 디자인 조각 — 주인: C (화면 로직은 comparison_screen, 주인 D)
import 'package:flutter/material.dart';

import '../../app/strings.dart';
import '../../app/theme.dart';
import '../../data/models/expert_interpretation.dart';
import '../../shared/widgets/lined_note.dart';
import '../../shared/widgets/note_sheet.dart';

/// 맨 위 — 내가 저장한 해석을 노트 위 파란 손글씨 그대로 (고칠 수 없다)
class MyInterpretationNote extends StatelessWidget {
  const MyInterpretationNote({
    super.key,
    required this.interpretation,
    required this.evidenceLines,
  });

  final String interpretation;
  final List<int> evidenceLines;

  @override
  Widget build(BuildContext context) {
    return NoteSheet(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 10, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(AppStrings.comparisonMineLabel, style: AppText.label),
            const SizedBox(height: 4),
            LinedNote(
              child: Text(interpretation, style: AppText.myHand),
            ),
            const SizedBox(height: 6),
            // 전문가 쪽지의 「같은 줄에서 출발했어요」가 가리킬 곳 — 내가 출발한 줄
            Text(
              AppStrings.comparisonMine(evidenceLines),
              style: AppText.caption,
            ),
          ],
        ),
      ),
    );
  }
}

/// 전문가 해석 한 장 — 노트 종이 한 장을 테이프로 붙인 모양.
/// 테이프는 A는 왼쪽 위, B는 오른쪽 위처럼 번갈아 붙인다 ([tapeOnRight])
class ExpertPaper extends StatelessWidget {
  const ExpertPaper({
    super.key,
    required this.expert,
    required this.relationText,
    required this.comparisonText,
    this.tapeOnRight = false,
  });

  final ExpertInterpretation expert;

  /// 코드가 근거 행을 대조해 계산한 관계 한 줄
  final String relationText;

  /// 비교 문장 (모델이 쓰거나 미리 쓴 것). 없으면 숨긴다
  final String? comparisonText;
  final bool tapeOnRight;

  @override
  Widget build(BuildContext context) {
    final comparison = comparisonText;
    return Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 18),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: double.infinity,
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
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 전문가 라벨 + 관계 한 줄
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(expert.label, style: AppText.label),
                    _RelationTag(text: relationText),
                  ],
                ),
                const SizedBox(height: 10),
                // 입장 — 이 쪽지의 제목
                Text(
                  expert.stance,
                  style: AppText.bodyStrong.copyWith(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (comparison != null) ...[
                  const SizedBox(height: 10),
                  // 비교 문장 — 왼쪽에 가는 세로줄 (인용처럼)
                  Container(
                    padding: const EdgeInsets.only(left: 10),
                    decoration: const BoxDecoration(
                      border: Border(
                        left: BorderSide(color: AppColors.noteLine, width: 2),
                      ),
                    ),
                    child: Text(comparison, style: AppText.bodySub),
                  ),
                ],
                const SizedBox(height: 12),
                // 전문가 해석 본문 — 주장마다 근거 행과 함께
                for (final claim in expert.claims)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // 한 줄로 이어 쓰면 칸을 넘칠 때 한글이 글자 단위로 끊겨
                        // 「8」과 「행」이 갈라진다 (태블릿 점검에서 나왔다).
                        // 행마다 따로 그려서 Wrap이 행 사이에서만 줄을 바꾸게 한다.
                        SizedBox(
                          width: 56,
                          child: Wrap(
                            spacing: 6,
                            runSpacing: 2,
                            children: [
                              for (final lineNo in claim.lines)
                                Text(
                                  AppStrings.lineLabel(lineNo),
                                  style: AppText.caption,
                                ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Text(
                            claim.point,
                            style: AppText.interpretationSmall,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          // 종이테이프 — 왼쪽 위 / 오른쪽 위 번갈아
          Positioned(
            top: -12,
            left: tapeOnRight ? null : 28,
            right: tapeOnRight ? 28 : null,
            child: IgnorePointer(
              child: Image.asset(
                AppImages.tapeShort,
                width: 64,
                errorBuilder: (context, error, stack) => const SizedBox.shrink(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 관계 한 줄 — 가는 테두리 꼬리표. 세 관계 모두 같은 색이다
/// (겹쳤다고 초록을 쓰면 「맞췄다」로 읽힌다 — 기획서 4장: 어느 해석도 정답이 아니다)
class _RelationTag extends StatelessWidget {
  const _RelationTag({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.accent, width: 1.2),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: AppText.caption.copyWith(
          color: AppColors.accent,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}
