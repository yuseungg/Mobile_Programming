// 주인: C — 줄 노트 (가로줄을 코드로 긋는다)
import 'package:flutter/material.dart';

import '../../app/theme.dart';

/// 줄 노트: [child] 뒤에 가로줄을 긋는다.
///
/// 줄은 그림이 아니라 글씨 줄 높이([lineHeight])에 맞춰 코드로 긋는다 — 그래야
/// 글씨 크기 · 화면 크기가 달라도 글씨가 줄 위에 앉는다. 안의 글씨는
/// `AppText.poemHand` · `AppText.myHand`처럼 줄 높이가 같은 스타일을 쓴다.
///
/// 줄은 [padding] 안쪽 맨 위(+[firstLineTop])에서 시작해 한 줄 높이마다 하나씩,
/// 글씨 줄의 아래에서 [baselineGap]만큼 올라간 자리에 긋는다.
class LinedNote extends StatelessWidget {
  const LinedNote({
    super.key,
    required this.child,
    this.lineHeight = AppText.noteLineHeight,
    this.firstLineTop = 0,
    this.baselineGap = 4,
    this.padding = EdgeInsets.zero,
    this.lineColor = AppColors.noteLine,
    this.lineInset = 0,
  });

  final Widget child;

  /// 한 줄 높이 — 안의 글씨 스타일의 fontSize × height와 같게
  final double lineHeight;

  /// 첫 줄이 시작하는 자리 (padding 위쪽 기준). 제목 아래부터 줄을 그을 때 쓴다
  final double firstLineTop;

  /// 글씨 줄의 아래 끝에서 줄을 얼마나 올려 그을지
  final double baselineGap;

  final EdgeInsets padding;
  final Color lineColor;

  /// 줄 양 끝을 노트 가장자리에서 얼마나 띄울지
  final double lineInset;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: NoteLinesPainter(
        lineHeight: lineHeight,
        top: padding.top + firstLineTop,
        bottom: padding.bottom,
        baselineGap: baselineGap,
        color: lineColor,
        inset: lineInset,
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}

/// 노트 가로줄. 테스트에서 줄 자리를 확인할 수 있게 [lineYs]를 연다.
class NoteLinesPainter extends CustomPainter {
  const NoteLinesPainter({
    required this.lineHeight,
    required this.color,
    this.top = 0,
    this.bottom = 0,
    this.baselineGap = 4,
    this.inset = 0,
  });

  final double lineHeight;
  final Color color;
  final double top;
  final double bottom;
  final double baselineGap;
  final double inset;

  /// 높이 [height] 안에 그을 줄들의 y 좌표
  List<double> lineYs(double height) {
    if (lineHeight <= 0) return const [];
    final ys = <double>[];
    for (var y = top + lineHeight - baselineGap;
        y <= height - bottom;
        y += lineHeight) {
      ys.add(y);
    }
    return ys;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    for (final y in lineYs(size.height)) {
      canvas.drawLine(Offset(inset, y), Offset(size.width - inset, y), paint);
    }
  }

  @override
  bool shouldRepaint(NoteLinesPainter oldDelegate) =>
      oldDelegate.lineHeight != lineHeight ||
      oldDelegate.color != color ||
      oldDelegate.top != top ||
      oldDelegate.bottom != bottom ||
      oldDelegate.baselineGap != baselineGap ||
      oldDelegate.inset != inset;
}
