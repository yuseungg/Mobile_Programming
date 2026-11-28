// 주인: C — 포스트잇
import 'package:flutter/material.dart';

import '../../app/theme.dart';

/// 노란 포스트잇. 크기가 내용에 따라 늘어야 하므로 그림이 아니라 색 + 그림자로 그린다.
/// [angle]은 라디안 — 홈의 작은 포스트잇처럼 살짝 기울일 때만 쓴다 (기본 0).
class StickyNote extends StatelessWidget {
  const StickyNote({
    super.key,
    required this.child,
    this.angle = 0,
    this.padding = const EdgeInsets.fromLTRB(20, 18, 20, 18),
    this.color = AppColors.sticky,
    this.image,
  });

  final Widget child;
  final double angle;
  final EdgeInsets padding;
  final Color color;

  /// 포스트잇 종이 그림 (예: AppImages.stickyLarge). 내용에 맞춰 늘어난다. 없으면 [color]만
  final String? image;

  @override
  Widget build(BuildContext context) {
    final note = DecoratedBox(
      decoration: BoxDecoration(
        color: color,
        image: image == null
            ? null
            : DecorationImage(
                image: AssetImage(image!),
                fit: BoxFit.fill,
                onError: (error, stack) {}, // 못 읽으면 색만 남는다
              ),
        borderRadius: BorderRadius.circular(2),
        boxShadow: const [
          BoxShadow(
            color: AppColors.stickyShadow,
            blurRadius: 10,
            offset: Offset(2, 5),
          ),
        ],
      ),
      child: Padding(padding: padding, child: child),
    );
    if (angle == 0) return note;
    return Transform.rotate(angle: angle, child: note);
  }
}
