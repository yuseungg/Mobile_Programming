// 주인: C — 노트 디자인 버튼 (형광펜 · 포스트잇)
//
// 모양만 노트처럼 바꾸고 속은 FilledButton · OutlinedButton 그대로 둔다.
// 테스트가 버튼을 이 두 타입으로 찾고(find.byType / widgetWithText), 비활성(onPressed null)
// · 포커스 · 접근성 동작도 Material 버튼의 것을 그대로 쓰기 위해서다.
import 'package:flutter/material.dart';

import '../../app/theme.dart';

/// 주 버튼 — 글씨 뒤에 노란 형광펜을 쓱 그은 모양. 속은 [FilledButton].
/// 가로로 꽉 차서 누르는 자리는 넓고, 형광펜은 글씨 뒤에만 칠한다.
class HighlighterButton extends StatelessWidget {
  const HighlighterButton({
    super.key,
    required this.label,
    this.onPressed,
    this.height,
    this.image = AppImages.highlighter,
  });

  final String label;
  final VoidCallback? onPressed;

  /// 글씨 뒤에 깔 자국 — 기본은 노란 형광펜, S01 · S02는 흰 붓 자국(AppImages.brushWhite)
  final String image;

  /// 버튼 높이 — 비우면 테마 기본(52). 작은 화면에서 줄일 때
  final double? height;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return SizedBox(
      width: double.infinity,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: Colors.transparent,
          disabledBackgroundColor: Colors.transparent,
          foregroundColor: AppColors.poemInk,
          disabledForegroundColor: AppColors.textFaint,
          shadowColor: Colors.transparent,
          elevation: 0,
          textStyle: AppText.button,
          minimumSize: height == null ? null : Size.fromHeight(height!),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
        ).copyWith(
          overlayColor: WidgetStatePropertyAll(
            AppColors.highlighter.withValues(alpha: 0.18),
          ),
        ),
        // 형광펜 그림(highlighter.png)을 글씨 뒤에 깐다. 그림을 못 읽으면 코드로 그은 자국
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned.fill(
              child: Opacity(
                opacity: enabled ? 1 : 0.35,
                child: Image.asset(
                  image,
                  fit: BoxFit.fill,
                  errorBuilder: (context, error, stack) => CustomPaint(
                    painter: HighlighterStrokePainter(
                      color: AppColors.highlighter.withValues(alpha: 0.85),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 6),
              child: Text(label, textAlign: TextAlign.center),
            ),
          ],
        ),
      ),
    );
  }
}

/// 보조 버튼 — 노란 포스트잇 한 장. 속은 [OutlinedButton].
class StickyButton extends StatelessWidget {
  const StickyButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final style = OutlinedButton.styleFrom(
      backgroundColor: AppColors.sticky,
      disabledBackgroundColor: AppColors.sticky.withValues(alpha: 0.5),
      foregroundColor: AppColors.poemInk,
      disabledForegroundColor: AppColors.textFaint,
      side: BorderSide.none,
      elevation: 2,
      shadowColor: AppColors.stickyShadow,
      textStyle: AppText.button,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(2)),
    );
    final iconData = icon;
    return SizedBox(
      width: double.infinity,
      child: iconData == null
          ? OutlinedButton(
              onPressed: onPressed,
              style: style,
              child: Text(label),
            )
          : OutlinedButton.icon(
              onPressed: onPressed,
              style: style,
              icon: Icon(iconData, size: 20),
              label: Text(label),
            ),
    );
  }
}

/// 형광펜 자국 — 가운데는 고르고 양 끝은 조금 거칠게, 살짝 기울여 손으로 그은 느낌.
class HighlighterStrokePainter extends CustomPainter {
  const HighlighterStrokePainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final top = h * 0.22;
    final bottom = h * 0.92;
    final path = Path()
      ..moveTo(w * 0.03, top + 3)
      ..lineTo(w * 0.97, top)
      // 오른쪽 끝 — 붓이 떨어지며 들쭉날쭉
      ..lineTo(w, top + (bottom - top) * 0.3)
      ..lineTo(w * 0.975, top + (bottom - top) * 0.55)
      ..lineTo(w * 0.995, bottom - 2)
      ..lineTo(w * 0.02, bottom)
      // 왼쪽 끝
      ..lineTo(0, bottom - (bottom - top) * 0.35)
      ..lineTo(w * 0.02, top + (bottom - top) * 0.45)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(HighlighterStrokePainter oldDelegate) =>
      oldDelegate.color != color;
}
