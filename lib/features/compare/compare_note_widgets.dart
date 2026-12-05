// S07 노트 디자인 조각 — 주인: C (화면 로직은 comparison_screen, 주인 D)
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/strings.dart';
import '../../app/theme.dart';
import '../../data/models/expert_interpretation.dart';
import '../../shared/widgets/lined_note.dart';
import '../../shared/widgets/note_sheet.dart';
import '../../shared/widgets/page_flip_view.dart';

/// 맨 위 — 내가 저장한 해석을 노트 위 파란 손글씨 그대로 (고칠 수 없다).
///
/// 노트 높이는 [linesPerPage]줄로 고정한다. 해석이 그보다 길면 S04처럼
/// 쪽을 나누고 아래에 「< 앞 쪽 · 다음 쪽 >」을 단다 (PageFlipView).
class MyInterpretationNote extends StatelessWidget {
  const MyInterpretationNote({
    super.key,
    required this.interpretation,
    required this.evidenceLines,
    this.linesPerPage = 8,
  });

  final String interpretation;
  final List<int> evidenceLines;
  final int linesPerPage;

  static const _lineH = AppText.noteLineHeight;

  @override
  Widget build(BuildContext context) {
    final textScaler = MediaQuery.textScalerOf(context);
    return NoteSheet(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 10, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(AppStrings.comparisonMineLabel, style: AppText.label),
            const SizedBox(height: 4),
            LayoutBuilder(
              builder: (context, constraints) {
                final lines = splitIntoVisualLines(
                  interpretation,
                  // 그릴 때(Text)처럼 테마 본문 스타일에 얹어서 잰다 — 본문 글자 간격(0.25)을 빼고 재면
                  // 줄 끝 글자가 잘렸음 (레노버 12/04 「feels lik」)
                  DefaultTextStyle.of(context).style.merge(AppText.myHand),
                  constraints.maxWidth,
                  textScaler,
                );
                final pages = <List<String>>[
                  for (var i = 0; i < lines.length; i += linesPerPage)
                    lines.sublist(i, math.min(i + linesPerPage, lines.length)),
                ];
                if (pages.isEmpty) pages.add(const []);
                final pageH = linesPerPage * _lineH;
                return SizedBox(
                  height: pageH +
                      (pages.length > 1 ? PageFlipView.controlsHeight : 0),
                  child: PageFlipView(
                    key: ValueKey('${constraints.maxWidth}/${lines.length}'),
                    pageCount: pages.length,
                    pageBuilder: (context, i) => _MinePage(lines: pages[i]),
                  ),
                );
              },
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

/// 글을 폭 [maxWidth]에서 실제로 줄이 바뀌는 자리대로 나눈다 (빈 줄도 한 줄)
List<String> splitIntoVisualLines(
  String text,
  TextStyle style,
  double maxWidth,
  TextScaler textScaler,
) {
  if (text.isEmpty || maxWidth <= 0) return const [];
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
    textScaler: textScaler,
  )..layout(maxWidth: maxWidth);
  final lines = <String>[];
  var offset = 0;
  while (offset < text.length) {
    if (text[offset] == '\n') {
      // 빈 줄
      lines.add('');
      offset++;
      continue;
    }
    final range = painter.getLineBoundary(TextPosition(offset: offset));
    if (range.end <= offset) {
      lines.add(text.substring(offset));
      break;
    }
    lines.add(text.substring(offset, range.end).trimRight());
    offset = range.end;
    // 줄 끝의 줄바꿈 문자는 건너뛴다 (다음 줄이 빈 줄로 잡히지 않게)
    if (offset < text.length && text[offset] == '\n') offset++;
  }
  painter.dispose();
  return lines;
}

/// 내 해석 한 쪽 — 종이 한 장 위에 줄을 긋고 한 줄씩 쓴다
class _MinePage extends StatelessWidget {
  const _MinePage({required this.lines});

  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          AppImages.pageSingle,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stack) =>
              const ColoredBox(color: AppColors.paper),
        ),
        LinedNote(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final line in lines)
                SizedBox(
                  height: AppText.noteLineHeight,
                  child: Text(
                    line,
                    style: AppText.myHand,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.clip,
                  ),
                ),
            ],
          ),
        ),
      ],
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
