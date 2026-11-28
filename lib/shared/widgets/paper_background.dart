// 주인: C — 노트 디자인 배경 (종이 + 햇빛)
import 'package:flutter/material.dart';

import '../../app/theme.dart';

/// 화면 바탕: 민무늬 종이 위에 햇빛 그림자를 **화면 왼쪽 위에 고정해서** 겹친다.
///
/// 햇빛이 화면마다 다른 자리에 있으면 화면을 넘길 때 빛이 튄다. 그래서 햇빛은
/// 이 위젯의 왼쪽 위(0, 0)에 화면 너비로 붙인다. 화면 맨 위부터 그리려면
/// `Scaffold(extendBodyBehindAppBar: true, backgroundColor: Colors.transparent)`의
/// body로 쓴다 — 그래야 모든 화면에서 빛이 같은 자리에 온다.
///
/// 그림을 못 읽으면 책상 색만 남는다. 햇빛은 터치를 막지 않는다.
class PaperBackground extends StatelessWidget {
  const PaperBackground({
    super.key,
    required this.child,
    this.showSunlight = true,
  });

  final Widget child;

  /// 햇빛 그림자를 겹칠지. 시트 · 창처럼 화면 일부만 덮는 곳에서는 끈다
  final bool showSunlight;

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    return Stack(
      fit: StackFit.expand,
      children: [
        const ColoredBox(color: AppColors.desk),
        Image.asset(
          AppImages.paper,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stack) => const SizedBox.shrink(),
        ),
        if (showSunlight)
          Positioned(
            left: 0,
            top: 0,
            width: screenWidth,
            child: IgnorePointer(
              child: ExcludeSemantics(
                child: Image.asset(
                  AppImages.sunlight,
                  width: screenWidth,
                  fit: BoxFit.fitWidth,
                  alignment: Alignment.topLeft,
                  errorBuilder: (context, error, stack) =>
                      const SizedBox.shrink(),
                ),
              ),
            ),
          ),
        child,
      ],
    );
  }
}
