// 주인: C — 책장의 책을 누르면 책이 커지며 표지가 열리고 읽기 화면(S04)이 된다 (약 0.7초)
//
// 앞 절반: 책이 누른 자리에서 화면 가운데로 오며 손에 든 책 크기로 커진다
// 뒤 절반: 표지가 왼쪽 가장자리(책등)를 축으로 열리고, 안쪽 화면이 책 크기에서 화면 전체로 펼쳐진다
// 뒤로 가면 거꾸로 — 표지가 닫히고 책이 제자리로 줄어든다.
// 모션 줄이기(접근성 설정)면 페이드만.
import 'dart:math' as math;

import 'package:flutter/material.dart';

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

  static const duration = Duration(milliseconds: 700);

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
  });

  final Animation<double> animation;
  final Rect from;
  final Widget cover;
  final Widget child;

  /// 앞 절반은 커지기, 뒤 절반은 표지 열기
  static const _growEnd = 0.5;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final screen = Offset.zero & constraints.biggest;
        return AnimatedBuilder(
          animation: animation,
          child: child,
          builder: (context, page) {
            final t = animation.value;
            if (t >= 1) return page!;

            final grow = Curves.easeInOutCubic
                .transform((t / _growEnd).clamp(0.0, 1.0).toDouble());
            final open = Curves.easeInOut.transform(
                ((t - _growEnd) / (1 - _growEnd)).clamp(0.0, 1.0).toDouble());
            // 책은 화면 가운데에서 손에 든 책 크기까지만 커진다 (책 비율 그대로)
            final bookW = math.min(screen.width * 0.58, 260.0);
            final bookH = from.width > 0 ? bookW * from.height / from.width : bookW * 1.34;
            final held = Rect.fromCenter(
              center: screen.center,
              width: bookW,
              height: math.min(bookH, screen.height * 0.7),
            );
            final coverRect = Rect.lerp(from, held, grow)!;
            // 표지가 열리는 동안 안쪽 화면이 책 크기에서 화면 전체로 펼쳐진다
            final rect = open == 0 ? coverRect : Rect.lerp(held, screen, open)!;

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
