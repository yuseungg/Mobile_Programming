// S04 읽기 — 노트 디자인 조각 (주인: B, 노트 디자인 C)
//
// 시안: claude/여백-노트-디자인.md (읽기 시안 · 조립 미리보기)
// - 펼친 노트 위에 제목 · 시인 · 연도, 그 아래 줄 노트에 시 (시 손글씨, 줄 높이 = 노트 줄)
// - 긴 시는 쪽을 넘긴다 (PageFlipView) — 쪽 나누기는 poem_pages.dart
// - 줄을 누르면 주황 밑줄 + 그 줄에 멈춘 사람 수
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/strings.dart';
import '../../app/theme.dart';
import '../../data/models/poem.dart';
import '../../shared/widgets/book_open_route.dart';
import '../../shared/widgets/lined_note.dart';
import '../../shared/widgets/nine_slice_image.dart';
import '../../shared/widgets/page_flip_view.dart';
import 'poem_pages.dart';

/// 읽기 노트 — 노트 그림 위에 머리말(제목 · 시인 · 연도)과 쪽 넘기는 시
class ReadingNote extends StatelessWidget {
  const ReadingNote({
    super.key,
    required this.poem,
    required this.pages,
    required this.linesPerPage,
    required this.markedLines,
    required this.stopCounts,
    required this.onLineTap,
    this.onPageChanged,
    this.compact = false,
  });

  final Poem poem;
  final List<PoemPage> pages;

  /// 작은 태블릿(8인치 · 약 600 × 960)용 — 줄 · 제목 · 병아리를 조금 작게 해서
  /// 포스트잇까지 한 화면에 들어가게 한다 (줄 높이 36 → 30)
  final bool compact;

  /// 노트 한 줄 높이 — 작은 화면이면 30
  static double lineHeightFor({required bool compact}) =>
      compact ? 30.0 : AppText.noteLineHeight;

  /// 한 쪽 줄 수 — 노트 높이가 쪽마다 달라지지 않게 가장 긴 쪽에 맞춘다
  final int linesPerPage;
  final Set<int> markedLines;
  final Map<int, int> stopCounts;
  final ValueChanged<int> onLineTap;
  final ValueChanged<int>? onPageChanged;

  // note_home.png 1141 × 1013 를 9조각으로 늘려 세로 노트로 쓴다
  // (가장자리 — 왼쪽 페이지 끝 · 제본 · 쌓인 종이 두께 — 는 그대로, 가운데만 늘린다)
  static const _imageWidth = 1141.0;
  static const _slice = Rect.fromLTRB(90, 40, 1090, 950);
  static const _pageLeft = 80.0; // 그림에서 오른쪽 페이지가 시작하는 곳
  static const _pageRight = 50.0;
  static const _pageTop = 20.0;
  static const _pageBottom = 60.0;

  static const _mascotAspect = 812 / 615;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final noteW = math.min(width - 8, 600.0);
        final scale = _imageWidth / noteW; // 그림 1px → 화면
        final mascotW = math.min(noteW * 0.16, compact ? 56.0 : 72.0);
        final mascotH = mascotW * _mascotAspect;
        final top = mascotH * 0.75;

        final innerLeft = _pageLeft / scale + 18;
        final innerRight = _pageRight / scale + 16;
        final innerTop = _pageTop / scale + 14;
        final innerBottom = _pageBottom / scale + 10;
        final lineH = lineHeightFor(compact: compact);
        final linesH = lineH * linesPerPage;
        // 여러 쪽이면 쪽 아래에 「< 앞 쪽 · 다음 쪽 >」 줄 — 글씨를 가리지 않게 따로 자리를 잡는다
        final pagesH = linesH +
            (pages.length > 1 ? PageFlipView.controlsHeight : 0);
        final titleStyle = compact
            ? AppText.poemTitleHand.copyWith(fontSize: 32)
            : AppText.poemTitleHand;
        // 제목 + 시인 · 연도 30 + 틈 14
        final headerH = titleStyle.fontSize! * titleStyle.height! + 30 + 14;
        final noteH = innerTop + headerH + pagesH + innerBottom;

        return SizedBox(
          width: width,
          height: top + noteH,
          child: Stack(
            children: [
              Positioned(
                left: 0,
                top: top,
                width: noteW,
                height: noteH,
                // 책장에서 책을 눌러 왔으면 책이 이 노트 자리로 커져서 열린다
                // Image(centerSlice:)로 그리면 작은 태블릿(SM-T220)에서 그림이 칸보다 아래로
                // 넘쳐 그려져서 밑의 「마음이 멈춘 줄」 안내를 가렸음 (테스트 화면에선 안 보임).
                // S08 카드처럼 NineSliceImage(C)로 그리면 칸에 딱 맞음. 못 읽으면 종이 색
                child: BookOpenTarget(
                  child: NineSliceImage(
                    asset: AppImages.noteHome,
                    imageWidth: _imageWidth,
                    centerSlice: _slice,
                  ),
                ),
              ),
              Positioned(
                left: innerLeft,
                top: top + innerTop,
                width: noteW - innerLeft - innerRight,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _OneLine(poem.title, style: titleStyle),
                    _OneLine(
                      AppStrings.readingAuthorYear(poem.author, poem.year),
                      style: AppText.poemHandSmall
                          .copyWith(color: AppColors.textSub),
                    ),
                    const SizedBox(height: 14), // headerH의 틈
                    SizedBox(
                      height: pagesH,
                      child: PageFlipView(
                        key: ValueKey(linesPerPage), // 화면 크기가 바뀌어 쪽이 다시 나뉘면 첫 쪽부터
                        pageCount: pages.length,
                        onPageChanged: onPageChanged,
                        pageBuilder: (context, i) => _NotePage(
                          page: pages[i],
                          lineHeight: lineH,
                          markedLines: markedLines,
                          stopCounts: stopCounts,
                          onLineTap: onLineTap,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                right: width - noteW + noteW * 0.06,
                top: 0,
                width: mascotW,
                child: ExcludeSemantics(
                  child: Image.asset(
                    AppImages.mascotReading,
                    errorBuilder: (context, error, stack) =>
                        const SizedBox.shrink(),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// 노트 한 쪽: 종이 한 장(page_single) 위에 줄을 긋고 시를 쓴다.
/// 종이를 깔아야 넘어가는 쪽이 아래 쪽을 가린다.
class _NotePage extends StatelessWidget {
  const _NotePage({
    required this.page,
    required this.lineHeight,
    required this.markedLines,
    required this.stopCounts,
    required this.onLineTap,
  });

  final PoemPage page;
  final double lineHeight;
  final Set<int> markedLines;
  final Map<int, int> stopCounts;
  final ValueChanged<int> onLineTap;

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
          lineHeight: lineHeight,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < page.lines.length; i++)
                NotePoemLine(
                  lineHeight: lineHeight,
                  lineNo: page.lineNoAt(i),
                  text: page.lines[i],
                  isMarked: markedLines.contains(page.lineNoAt(i)),
                  stopCount: stopCounts[page.lineNoAt(i)] ?? 0,
                  onTap: onLineTap,
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// 시 한 줄 — 누르면 멈춘 줄(주황 밑줄). 멈춘 줄에만 그 줄에 멈춘 사람 수를 보여 준다
/// (누르기 전에 남의 선택을 보여 주지 않는다 — 예전 PoemView와 같은 규칙).
/// 빈 줄(연 사이 빈 자리)은 행이 아니라 누를 수 없다.
class NotePoemLine extends StatelessWidget {
  const NotePoemLine({
    super.key,
    required this.lineNo,
    required this.text,
    required this.isMarked,
    required this.stopCount,
    required this.onTap,
    this.lineHeight = AppText.noteLineHeight,
  });

  /// 줄 높이 — 글씨 크기도 이 비율로 (36이면 24, 30이면 20)
  final double lineHeight;
  final int lineNo;
  final String text;
  final bool isMarked;
  final int stopCount;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    if (text.isEmpty) {
      return SizedBox(height: lineHeight);
    }
    return Semantics(
      button: true,
      selected: isMarked,
      child: InkWell(
        onTap: () => onTap(lineNo),
        child: SizedBox(
          height: lineHeight,
          child: Row(
            children: [
              Expanded(
                child: _OneLine(
                  text,
                  style: AppText.poemHand.copyWith(
                    fontSize: 24 * lineHeight / AppText.noteLineHeight,
                    decoration: isMarked ? TextDecoration.underline : null,
                    decorationColor: AppColors.pausedUnderline,
                    decorationThickness: 2,
                  ),
                ),
              ),
              if (isMarked && stopCount > 0)
                Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: Text(
                    AppStrings.stopCount(stopCount),
                    style: AppText.caption
                        .copyWith(color: AppColors.accent),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 한 줄에 다 들어가게 — 넘치면 줄바꿈 대신 글씨를 줄인다 (노트 줄과 어긋나지 않게)
class _OneLine extends StatelessWidget {
  const _OneLine(this.text, {required this.style});

  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Text(text, style: style, maxLines: 1, softWrap: false),
    );
  }
}
