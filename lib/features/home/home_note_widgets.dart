// S03 홈 — 노트 디자인 조각 (오늘의 시 노트 · 책장). 주인: B, 노트 디자인 C
//
// 시안: claude/여백-노트-디자인.md (홈 시안 · 조립 미리보기)
// 그림 속 자리는 그림 크기에 대한 비율로 적는다 — 화면 너비가 달라도 같은 자리에 온다.
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../../app/strings.dart';
import '../../app/theme.dart';
import '../../data/models/poem.dart';
import '../../shared/widgets/book_open_route.dart';
import '../../shared/widgets/lined_note.dart';

/// 책장에서 책 한 권의 상태 (11/28 결정)
/// - [none]: 아직 안 읽음
/// - [reading]: 첫 낱말을 썼거나 대화 중 — 주황 책갈피 리본
/// - [saved]: 해석까지 저장함 — 리본 + 「읽음」 도장
/// 초기화하면 다시 [none]
enum BookState { none, reading, saved }

/// 오늘의 시 — 펼친 노트 위에 제목 · 시인 · 첫 두 줄, 오른쪽 아래 포스트잇 「혼자 읽기 시작」,
/// 오른쪽 위 모서리에 책 읽는 병아리, 아래로 갈색 책갈피 리본.
class TodayPoemNote extends StatelessWidget {
  const TodayPoemNote({
    super.key,
    required this.poem,
    required this.onStart,
    this.maxHeight,
  });

  final Poem poem;
  final VoidCallback onStart;

  /// 이 노트(병아리 · 리본 포함)가 차지해도 되는 높이 — 홈이 한 화면에 들어가게 홈이 계산해 준다.
  /// 넘치면 노트를 작게 한다 (왼쪽 끝은 화면 왼쪽에 붙인 채로). 비우면 폭에 맞춘 크기 그대로
  final double? maxHeight;

  /// 노트 폭 1에 대한 이 위젯 전체 높이 (병아리가 걸친 위쪽 + 노트 + 아래로 늘어진 리본)
  static const heightPerWidth =
      0.17 * _mascotAspect * 0.8 + 1 / _noteAspect + 0.05 * _ribbonAspect * 0.45;

  // note_home.png 1141 × 1013 — 오른쪽 페이지가 그림의 이 비율 안에 있다
  static const _noteAspect = 1141 / 1013;
  static const _pageLeft = 0.07;
  static const _pageRight = 0.045;
  static const _pageTop = 0.02;
  static const _pageBottom = 0.045;

  static const _mascotAspect = 812 / 615; // 높이 / 너비
  static const _ribbonAspect = 773 / 298;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final full = constraints.maxWidth;
        // 왼쪽 페이지 끝은 화면 왼쪽에 붙이고, 오른쪽은 조금 띄운다 (시안). 태블릿에서는 너무 커지지 않게
        var noteW = math.min(full - 12, 560.0);
        // 화면이 짧으면 노트를 줄여 홈이 한 화면에 들어가게 — 너무 작아지지는 않게(폭의 70%까지)
        final limit = maxHeight;
        if (limit != null) {
          noteW = math.min(noteW, math.max(limit / heightPerWidth, (full - 12) * 0.7));
        }
        // 줄여도 왼쪽 페이지 끝은 화면 왼쪽에 붙인 채로 (시안 — 왼쪽 페이지가 화면 밖으로 이어진다).
        // 오른쪽에 남는 자리(rightGap)에는 만년필 · 펜 꽂이를 둔다
        final width = full;
        final noteH = noteW / _noteAspect;
        final rightGap = width - noteW;

        final mascotW = noteW * 0.17;
        final mascotH = mascotW * _mascotAspect;
        final top = mascotH * 0.8; // 병아리 아랫부분이 노트 위 모서리에 걸쳐 앉는다

        final ribbonW = noteW * 0.05;
        final ribbonH = ribbonW * _ribbonAspect;
        final ribbonHang = ribbonH * 0.45; // 노트 아래로 늘어진 길이

        return Align(
          alignment: Alignment.centerLeft,
          child: SizedBox(
          width: width,
          height: top + noteH + ribbonHang,
          child: Stack(
            children: [
              // 노트 아래로 늘어진 갈색 책갈피 리본 — 노트 뒤에 그린다
              Positioned(
                left: noteW * 0.1,
                top: top + noteH + ribbonHang - ribbonH,
                width: ribbonW,
                child: ExcludeSemantics(
                  child: ColorFiltered(
                    colorFilter: tintFilter(AppColors.ribbonBrown),
                    child: Image.asset(
                      AppImages.bookRibbon,
                      errorBuilder: (context, error, stack) =>
                          const SizedBox.shrink(),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                top: top,
                width: noteW,
                height: noteH,
                child: Image.asset(
                  AppImages.noteHome,
                  fit: BoxFit.fill,
                  errorBuilder: (context, error, stack) =>
                      const ColoredBox(color: AppColors.paper),
                ),
              ),
              Positioned(
                left: noteW * _pageLeft + 22,
                right: rightGap + noteW * _pageRight + 18,
                top: top + noteH * _pageTop + 16,
                bottom: ribbonHang + noteH * _pageBottom + 8,
                child: _TodayPoemPage(poem: poem),
              ),
              Positioned(
                right: rightGap + noteW * 0.05,
                bottom: ribbonHang + noteH * 0.07,
                width: noteW * 0.4,
                child: _StickyStartButton(onPressed: onStart),
              ),
              // 노트를 줄여서 오른쪽에 빈자리가 생기면 책상 위 만년필 · 펜 꽂이 (장식 — 누를 수 없음)
              if (rightGap >= _deskItemsMinGap)
                ..._deskItems(
                  left: noteW,
                  gap: rightGap,
                  noteTop: top,
                  noteH: noteH,
                ),
              Positioned(
                right: rightGap + noteW * 0.07,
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
        ),
        );
      },
    );
  }
}

/// 노트 옆 빈자리가 이만큼은 돼야 펜 꽂이 · 만년필을 놓는다
const _deskItemsMinGap = 56.0;

const _penAspect = 124 / 1306; // 너비 / 높이 (똑바로 세운 만년필)
const _standAspect = 604 / 625; // 높이 / 너비

/// 노트 오른쪽 빈자리(폭 [gap]) — 위에 펜 꽂이, 그 아래 똑바로 세운 만년필(노트 높이의 2/3쯤)
List<Widget> _deskItems({
  required double left,
  required double gap,
  required double noteTop,
  required double noteH,
}) {
  final standW = math.min(gap * 0.5, 84.0);
  final standH = standW * _standAspect;
  final standTop = noteTop + noteH * 0.06;
  final penTop = standTop + standH + 18;
  // 만년필은 노트 세로의 2/3 — 노트 아래 끝을 넘지 않게, 빈자리가 좁으면 폭에 맞춰 줄인다
  final penH = math.min(
    math.min(noteH * 2 / 3, noteTop + noteH - penTop),
    gap * 0.4 / _penAspect,
  );
  final penW = penH * _penAspect;
  return [
    Positioned(
      left: left + (gap - standW) / 2,
      top: standTop,
      width: standW,
      height: standH,
      child: const _DeskItem(AppImages.penStand),
    ),
    Positioned(
      left: left + (gap - penW) / 2,
      top: penTop,
      width: penW,
      height: penH,
      child: const _DeskItem(AppImages.fountainPen),
    ),
  ];
}

/// 책상 위 소품 — 아래에 옅은 그림자를 깔아 종이 위에 놓인 것처럼
class _DeskItem extends StatelessWidget {
  const _DeskItem(this.image);

  final String image;

  @override
  Widget build(BuildContext context) {
    Widget picture({ColorFilter? filter}) {
      final img = Image.asset(
        image,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stack) => const SizedBox.shrink(),
      );
      return filter == null ? img : ColorFiltered(colorFilter: filter, child: img);
    }

    return IgnorePointer(
      child: ExcludeSemantics(
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Transform.translate(
              offset: const Offset(2, 3),
              child: ImageFiltered(
                imageFilter: ImageFilter.blur(sigmaX: 2.5, sigmaY: 2.5),
                child: Opacity(
                  opacity: 0.3,
                  child: picture(
                    filter: const ColorFilter.mode(
                        AppColors.stickyShadow, BlendMode.srcIn),
                  ),
                ),
              ),
            ),
            picture(),
          ],
        ),
      ),
    );
  }
}

/// 노트 페이지 안: 「오늘의 시」, 제목, 시인, 그리고 줄 노트 위에 첫 두 줄
class _TodayPoemPage extends StatelessWidget {
  const _TodayPoemPage({required this.poem});

  final Poem poem;

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(AppStrings.homeTodayPoem, style: AppText.label),
          _OneLine(poem.title, style: AppText.poemTitleHand),
          _OneLine(
            poem.author,
            style: AppText.poemHandSmall.copyWith(color: AppColors.textSub),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: LinedNote(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final line in poem.lines.take(2))
                    SizedBox(
                      height: AppText.noteLineHeight,
                      child: _OneLine(line, style: AppText.poemHand),
                    ),
                ],
              ),
            ),
          ),
        ],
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

/// 노트 오른쪽 아래에 붙은 작은 포스트잇 — 「혼자 읽기 시작 →」. 속은 FilledButton
class _StickyStartButton extends StatelessWidget {
  const _StickyStartButton({required this.onPressed});

  static const _aspect = 718 / 1087; // sticky_small.png 높이 / 너비

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: -0.04,
      child: AspectRatio(
        aspectRatio: 1 / _aspect,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ExcludeSemantics(
              child: Image.asset(
                AppImages.stickySmall,
                fit: BoxFit.fill,
                errorBuilder: (context, error, stack) =>
                    const ColoredBox(color: AppColors.sticky),
              ),
            ),
            // 포스트잇 그림의 종이 부분 안쪽에만 버튼을 둔다
            FractionallySizedBox(
              widthFactor: 0.84,
              heightFactor: 0.7,
              alignment: const Alignment(0, -0.3),
              child: FilledButton(
                onPressed: onPressed,
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  foregroundColor: AppColors.poemInk,
                  shadowColor: Colors.transparent,
                  elevation: 0,
                  minimumSize: Size.zero,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  textStyle: AppText.bodyStrong,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(2),
                  ),
                ).copyWith(
                  // 마우스를 올려도 포스트잇 위에 네모가 생기지 않게 — 누르는 순간만 아주 옅게
                  overlayColor: WidgetStateProperty.resolveWith(
                    (states) => states.contains(WidgetState.pressed)
                        ? AppColors.poemInk.withValues(alpha: 0.05)
                        : Colors.transparent,
                  ),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(AppStrings.homeStartReading),
                      const SizedBox(width: 6),
                      const Icon(Icons.arrow_forward, size: 18),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 책장 — 시 한 편이 책 한 권. 누르면 [onOpen]
class Bookshelf extends StatelessWidget {
  const Bookshelf({
    super.key,
    required this.poems,
    required this.stateOf,
    required this.firstWordOf,
    required this.onOpen,
    this.coverKeys = const {},
  });

  final List<Poem> poems;

  /// 시마다 책 표지에 붙일 키 — 책장 밖(오늘의 시 포스트잇)에서 그 책의 자리를 찾을 때 쓴다
  final Map<String, GlobalKey> coverKeys;
  final BookState Function(String poemId) stateOf;

  /// 대화 중인 시의 첫 낱말 — 읽어 주기(스크린 리더)에서 「'○○'에서 시작한 대화」로 알린다
  final String Function(String poemId) firstWordOf;

  /// 책을 누르면 — 그 책의 자리와 표지를 함께 넘겨서 책이 펼쳐지며 S04로 갈 수 있게
  final void Function(String poemId, BookOpenArgs from) onOpen;

  /// 책 표지는 시 순서대로 돌려 쓴다. 빨강 · 자주는 종이 위에서 어두워 보여 조금 밝힌다
  static const _covers = [
    (AppImages.bookOlive, 1.0),
    (AppImages.bookRed, 1.12),
    (AppImages.bookSlate, 1.0),
    (AppImages.bookBurgundy, 1.22),
  ];

  static const _bookAspect = 406 / 303; // 높이 / 너비
  static const _shelfAspect = 137 / 1412;

  /// 폭 [width]일 때 책장 전체 높이 — 홈이 한 화면에 들어가게 노트 크기를 정할 때 쓴다
  static double heightFor(double width) {
    final shelfW = math.min(width - 32, 520.0);
    final gap = shelfW * 0.035;
    final bookW = math.min((shelfW * 0.9 - gap * 3) / 4, 120.0);
    return bookW * 0.12 + bookW * _bookAspect + shelfW * _shelfAspect * 0.45;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final shelfW = math.min(width - 32, 520.0);
        final shelfH = shelfW * _shelfAspect;
        final gap = shelfW * 0.035;
        final bookW = math.min((shelfW * 0.9 - gap * 3) / 4, 120.0);
        final bookH = bookW * _bookAspect;
        final ribbonOver = bookW * 0.12; // 리본이 책 위로 삐져나온 높이
        final rowW = bookW * poems.length + gap * (poems.length - 1);

        return SizedBox(
          width: width,
          height: ribbonOver + bookH + shelfH * 0.45,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: (width - rowW) / 2,
                top: 0,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (var i = 0; i < poems.length; i++) ...[
                      if (i > 0) SizedBox(width: gap),
                      _Book(
                        key: ValueKey('home-book-${poems[i].poemId}'),
                        poem: poems[i],
                        cover: _covers[i % _covers.length],
                        coverKey: coverKeys[poems[i].poemId],
                        width: bookW,
                        height: bookH,
                        ribbonOver: ribbonOver,
                        state: stateOf(poems[i].poemId),
                        firstWord: firstWordOf(poems[i].poemId),
                        onOpen: (from) => onOpen(poems[i].poemId, from),
                      ),
                    ],
                  ],
                ),
              ),
              // 선반 판자가 책 아랫부분을 살짝 가린다 (판자 윗면 = 그림의 51%)
              Positioned(
                left: (width - shelfW) / 2,
                top: ribbonOver + bookH - shelfH * 0.55,
                width: shelfW,
                child: ExcludeSemantics(
                  child: IgnorePointer(
                    child: Image.asset(
                      AppImages.shelf,
                      errorBuilder: (context, error, stack) =>
                          const SizedBox.shrink(),
                    ),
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

/// 표지 위 글씨 그림자 — 표지 그림의 결 · 밝은 얼룩 위에서도 글씨가 묻히지 않게 (A 리뷰 #75)
const _coverTextShadow = [
  Shadow(color: AppColors.bookTextShadow, blurRadius: 2, offset: Offset(0, 1)),
];

class _Book extends StatelessWidget {
  const _Book({
    super.key,
    required this.poem,
    required this.cover,
    required this.width,
    required this.height,
    required this.ribbonOver,
    required this.state,
    required this.firstWord,
    required this.onOpen,
    this.coverKey,
  });

  final Poem poem;
  final (String, double) cover;
  final GlobalKey? coverKey;
  final double width;
  final double height;
  final double ribbonOver;
  final BookState state;
  final String firstWord;
  final ValueChanged<BookOpenArgs> onOpen;

  String get _stateLabel {
    switch (state) {
      case BookState.none:
        return '';
      case BookState.reading:
        return firstWord.isEmpty
            ? AppStrings.homeContinueTitle
            : AppStrings.homeContinueSubtitle(firstWord);
      case BookState.saved:
        return AppStrings.homeReadMark;
    }
  }

  @override
  Widget build(BuildContext context) {
    final (image, brightness) = cover;
    final stateLabel = _stateLabel;
    final ribbonW = width * 0.26;

    // 누른 순간 책 표지의 화면 위 자리를 재서 넘긴다
    void onTap() {
      final box = context.findRenderObject() as RenderBox?;
      final origin = box?.localToGlobal(Offset(0, ribbonOver)) ?? Offset.zero;
      onOpen(BookOpenArgs(
        from: origin & Size(width, height),
        cover: bookCoverImage(image, brightness),
      ));
    }

    return Semantics(
      button: true,
      label: [poem.title, poem.author, if (stateLabel.isNotEmpty) stateLabel]
          .join(', '),
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          width: width,
          height: ribbonOver + height,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: 0,
                top: ribbonOver,
                width: width,
                height: height,
                child: KeyedSubtree(
                  key: coverKey,
                  child: bookCoverImage(image, brightness),
                ),
              ),
              // 표지 글씨 — 왼쪽 책등만큼 오른쪽으로
              Positioned(
                left: width * 0.14,
                right: width * 0.06,
                top: ribbonOver + height * 0.16,
                bottom: height * 0.2,
                child: Column(
                  children: [
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          bookTitleLines(poem.title),
                          textAlign: TextAlign.center,
                          style: AppText.poemHandSmall.copyWith(
                            color: AppColors.bookTitle,
                            height: 1.15,
                            shadows: _coverTextShadow,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        poem.author,
                        style: AppText.caption.copyWith(
                          color: AppColors.bookAuthor,
                          shadows: _coverTextShadow,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (state != BookState.none)
                Positioned(
                  left: width * 0.02,
                  top: 0,
                  width: ribbonW,
                  child: Image.asset(
                    AppImages.bookRibbon,
                    errorBuilder: (context, error, stack) =>
                        const SizedBox.shrink(),
                  ),
                ),
              // 도장은 표지 안 왼쪽 아래에 — 가운데 높이에 찍었더니 두 줄 제목을 가렸음
              // (「봄은 [읽음]양이로다」 「[읽음]ot Taken」, 태블릿 12/04). 시인 이름 밑은 비어 있음
              // 책 밑으로 삐져나오게 두면 레노버(533 × 853)에서 탭바에 잘림
              if (state == BookState.saved)
                Positioned(
                  left: -width * 0.08,
                  top: ribbonOver + height - width * 0.4,
                  child: _ReadStamp(size: width * 0.38),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 책 표지 그림 (리본 · 도장 없이) — 책장에 그리고, 책 펼치기 동안 앞에도 그린다
Widget bookCoverImage(String image, double brightness) {
  return ColorFiltered(
    colorFilter: brightnessFilter(brightness),
    child: Image.asset(
      image,
      fit: BoxFit.fill,
      errorBuilder: (context, error, stack) =>
          const ColoredBox(color: AppColors.bookOlive),
    ),
  );
}

/// 책장 밖(오늘의 시 포스트잇)에서 시를 열 때도 책장의 그 책이 펼쳐지게 —
/// [coverKey]가 붙은 표지의 지금 자리와 그림을 넘긴다.
/// 책장이 아직 그려지지 않았으면(화면 아래 멀리) 화면 아래 가운데에서 책이 올라온다.
BookOpenArgs bookOpenArgsFromShelf(
  BuildContext context, {
  required List<Poem> poems,
  required String poemId,
  GlobalKey? coverKey,
}) {
  final index = math.max(0, poems.indexWhere((p) => p.poemId == poemId));
  final (image, brightness) = Bookshelf._covers[index % Bookshelf._covers.length];
  final cover = bookCoverImage(image, brightness);

  final box = coverKey?.currentContext?.findRenderObject();
  if (box is RenderBox && box.hasSize && box.attached) {
    return BookOpenArgs(
      from: box.localToGlobal(Offset.zero) & box.size,
      cover: cover,
    );
  }
  final screen = MediaQuery.sizeOf(context);
  const w = 80.0;
  final h = w * Bookshelf._bookAspect;
  return BookOpenArgs(
    from: Rect.fromLTWH(screen.width / 2 - w / 2, screen.height, w, h),
    cover: cover,
  );
}

/// 리본 위에 찍힌 둥근 「읽음」 도장
class _ReadStamp extends StatelessWidget {
  const _ReadStamp({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: -0.17,
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.paper.withValues(alpha: 0.92),
          border: Border.all(color: AppColors.pausedUnderline, width: 2),
        ),
        padding: const EdgeInsets.all(3),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            AppStrings.homeReadMark,
            style: AppText.label.copyWith(
              color: AppColors.pausedUnderline,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

/// 표지에 쓸 제목 — 띄어쓰기가 있으면 가운데에 가까운 띄어쓰기에서 두 줄로 나눈다
/// (「봄은 / 고양이로다」, 「The Road / Not Taken」)
String bookTitleLines(String title) {
  final middle = title.length / 2;
  int? best;
  for (var i = 0; i < title.length; i++) {
    if (title[i] != ' ') continue;
    if (best == null || (i - middle).abs() < (best - middle).abs()) best = i;
  }
  if (best == null) return title;
  return '${title.substring(0, best)}\n${title.substring(best + 1)}';
}

/// 그림을 한 색으로 물들인다 (밝기는 살린다). 주황 리본을 갈색 리본으로 쓸 때
ColorFilter tintFilter(Color color, {double gain = 1.6}) {
  final r = color.r * gain;
  final g = color.g * gain;
  final b = color.b * gain;
  return ColorFilter.matrix(<double>[
    0.2126 * r, 0.7152 * r, 0.0722 * r, 0, 0, //
    0.2126 * g, 0.7152 * g, 0.0722 * g, 0, 0, //
    0.2126 * b, 0.7152 * b, 0.0722 * b, 0, 0, //
    0, 0, 0, 1, 0,
  ]);
}

/// 그림을 [factor]배 밝게 (1이면 그대로)
ColorFilter brightnessFilter(double factor) {
  return ColorFilter.matrix(<double>[
    factor, 0, 0, 0, 0, //
    0, factor, 0, 0, 0, //
    0, 0, factor, 0, 0, //
    0, 0, 0, 1, 0,
  ]);
}
