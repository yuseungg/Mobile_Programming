// 주인: C — 책장의 책을 누르면 책이 커지며 표지가 열리고 읽기 화면(S04)이 된다 (약 0.7초)
//
// 앞 절반: 책이 누른 자리에서 읽기 화면(S04) 노트의 자리 · 크기로 옮겨 가며 커진다
// 뒤 절반: 표지가 왼쪽 가장자리(책등)를 축으로 열리면 그 자리에 S04 노트가 그대로 있고,
//          노트 둘레(제목 줄 · 포스트잇)가 펼쳐져 화면이 된다
// 노트 자리는 S04가 [BookOpenTarget]으로 알려 준다. 모르면 화면 가운데 손에 든 책 크기.
// 뒤로 가면 거꾸로 — 표지가 닫히고 책이 제자리로 줄어든다.
// 모션 줄이기(접근성 설정)면 페이드만.
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/sounds.dart';
import '../../app/theme.dart';

/// 어느 책에서 열렸는지 — `pushNamed(..., arguments: BookOpenArgs(...))`로 넘기면
/// 라우터가 [BookOpenRoute]로 연다.
class BookOpenArgs {
  const BookOpenArgs({required this.from, required this.cover});

  /// 누른 책이 화면에서 차지하던 자리 (전역 좌표)
  final Rect from;

  /// 표지 — 커지고 열리는 동안 앞에 그린다
  final Widget cover;
}

class BookOpenRoute<T> extends PageRoute<T> {
  BookOpenRoute({
    required this.builder,
    required this.args,
    super.settings,
  });

  final WidgetBuilder builder;
  final BookOpenArgs args;

  /// 책이 커져서 갈 자리 — 열린 화면의 [BookOpenTarget]이 첫 프레임 뒤에 채운다
  final ValueNotifier<Rect?> target = ValueNotifier<Rect?>(null);

  @override
  void dispose() {
    target.dispose();
    super.dispose();
  }

  static const duration = Duration(milliseconds: 700);

  /// 열 때 표지가 열리기 시작하는 순간 「샤락」 (lib/app/sounds.dart).
  /// 닫을 때(뒤로 가기)는 내지 않는다.
  ///
  /// [animation]이 아니라 [controller]를 본다 — 라우트의 animation은 첫 프레임에
  /// 화면 밖(offstage)으로 한 번 그려질 때 「다 끝남(1.0)」을 잠깐 가리켜서, 그걸 보면
  /// 누르자마자 소리가 난다.
  @override
  TickerFuture didPush() {
    final opening = super.didPush();
    final progress = controller!;
    void cue() {
      if (progress.value < BookOpenTransition.coverOpensAt) return;
      progress.removeListener(cue);
      appSounds.bookOpen();
    }

    progress.addListener(cue);
    return opening;
  }

  @override
  Duration get transitionDuration => duration;

  @override
  Duration get reverseTransitionDuration => duration;

  @override
  bool get opaque => true;

  @override
  bool get maintainState => true;

  @override
  Color? get barrierColor => null;

  @override
  String? get barrierLabel => null;

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    return builder(context);
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return FadeTransition(opacity: animation, child: child);
    }
    return BookOpenTransition(
      animation: animation,
      from: args.from,
      target: target,
      cover: args.cover,
      child: child,
    );
  }
}

/// [animation] 0 → 1: 책 → 화면. 테스트 · 미리보기에서 따로 쓸 수 있게 공개한다.
class BookOpenTransition extends StatelessWidget {
  const BookOpenTransition({
    super.key,
    required this.animation,
    required this.from,
    required this.cover,
    required this.child,
    this.target,
  });

  final Animation<double> animation;
  final Rect from;

  /// 책이 커져서 갈 자리 (S04 노트). 비어 있으면 화면 가운데 손에 든 책 크기
  final ValueNotifier<Rect?>? target;
  final Widget cover;
  final Widget child;

  /// 앞 절반은 커지기, 뒤 절반은 표지 열기
  static const _growEnd = 0.5;

  /// 표지가 열리기 시작하는 지점 (0~1) — 책 펼치는 소리를 여기서 낸다
  static const coverOpensAt = _growEnd;

  /// [target] 안에 들어가는 책 — 누른 책과 같은 비율, 노트 높이에 맞추고 왼쪽 위에 붙인다
  Rect _bookInside(Rect target) {
    if (from.width <= 0 || from.height <= 0) return target;
    final aspect = from.width / from.height; // 너비 / 높이
    var w = target.height * aspect;
    var h = target.height;
    if (w > target.width) {
      w = target.width;
      h = w / aspect;
    }
    return Rect.fromLTWH(target.left, target.top, w, h);
  }

  /// 갈 자리를 모를 때: 화면 가운데, 손에 든 책 크기 (책 비율 그대로)
  Rect _heldBook(Rect screen) {
    final bookW = math.min(screen.width * 0.58, 260.0);
    final bookH =
        from.width > 0 ? bookW * from.height / from.width : bookW * 1.34;
    return Rect.fromCenter(
      center: screen.center,
      width: bookW,
      height: math.min(bookH, screen.height * 0.7),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final screen = Offset.zero & constraints.biggest;
        final targetListenable = target;
        return AnimatedBuilder(
          animation: targetListenable == null
              ? animation
              : Listenable.merge([animation, targetListenable]),
          child: child,
          builder: (context, page) {
            final t = animation.value;
            if (t >= 1) return page!;

            final grow = Curves.easeInOutCubic
                .transform((t / _growEnd).clamp(0.0, 1.0).toDouble());
            final open = Curves.easeInOut.transform(
                ((t - _growEnd) / (1 - _growEnd)).clamp(0.0, 1.0).toDouble());
            // 노트 자리 — 화면 밖으로 나가면 보이는 만큼만 (잘린 채로 펼쳐지지 않게)
            final target = (targetListenable?.value ?? _heldBook(screen))
                .intersect(screen);
            // 앞 절반: 책 비율 그대로 커져서 노트 높이에 맞춘 책이 된다 (노트 왼쪽 · 위에 붙여서)
            final asBook = _bookInside(target);
            // 뒤 절반: 표지가 열리며 책 폭이 노트 폭으로 넓어진다 → 다 열리면 노트와 딱 맞는다
            final coverRect = open == 0
                ? Rect.lerp(from, asBook, grow)!
                : Rect.lerp(asBook, target, open)!;
            // 안쪽 화면은 표지 자리만큼 보이다가, 다 열리면 노트 둘레가 펼쳐져 화면 전체가 된다
            final rect = open == 0
                ? coverRect
                : Rect.lerp(coverRect, screen, Curves.easeIn.transform(open))!;

            return Stack(
              children: [
                // 안쪽 화면은 이 자리만큼만 보인다 (나머지는 아래 홈이 그대로 보임)
                Positioned.fromRect(
                  rect: rect,
                  child: ClipRect(
                    child: OverflowBox(
                      alignment: Alignment.topLeft,
                      minWidth: screen.width,
                      maxWidth: screen.width,
                      minHeight: screen.height,
                      maxHeight: screen.height,
                      child: Transform.translate(
                        offset: -rect.topLeft,
                        child: page,
                      ),
                    ),
                  ),
                ),
                // 표지 — 커지는 동안 앞을 가리고, 그다음 책등을 축으로 열린다
                if (open < 1)
                  Positioned.fromRect(
                    rect: coverRect,
                    child: IgnorePointer(
                      child: Transform(
                        alignment: Alignment.centerLeft,
                        transform: Matrix4.identity()
                          ..setEntry(3, 2, 0.001)
                          ..rotateY(math.pi / 2 * open), // 오른쪽 끝이 보는 사람 쪽으로 들리며 열린다
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            cover,
                            ColoredBox(
                              color: AppColors.stickyShadow
                                  .withValues(alpha: 0.5 * open),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        );
      },
    );
  }
}

/// 책이 펼쳐져 도착할 자리를 표시한다 — S04 노트를 이걸로 감싼다.
/// 책장에서 열린 화면이면 첫 프레임 뒤에 자기 자리를 [BookOpenRoute]에 알려서,
/// 책이 이 자리 · 크기로 커진 다음 열린다. 다른 길로 열린 화면이면 아무것도 하지 않는다.
class BookOpenTarget extends StatefulWidget {
  const BookOpenTarget({super.key, required this.child});

  final Widget child;

  @override
  State<BookOpenTarget> createState() => _BookOpenTargetState();
}

class _BookOpenTargetState extends State<BookOpenTarget> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _report());
  }

  void _report() {
    if (!mounted) return;
    final route = ModalRoute.of(context);
    if (route is! BookOpenRoute) return;
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return;
    route.target.value = box.localToGlobal(Offset.zero) & box.size;
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
