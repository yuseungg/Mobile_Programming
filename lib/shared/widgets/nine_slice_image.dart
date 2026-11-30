// 주인: C — 9조각으로 늘리는 그림 (노트 · 종이 카드)
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../app/theme.dart';

/// 그림을 9조각으로 나눠 가장자리(제본 · 그림자)는 그대로, 가운데만 늘려 칸을 채운다.
///
/// `Image(centerSlice:)`는 칸이 그림보다 작거나, 배율 계산에서 소수점이 조금만
/// 어긋나도 그리는 순간 assert로 멈춘다 (S08 테스트에서 나왔다). 그래서 캔버스의
/// `drawImageNine`으로 직접 그린다. 가장자리 두께는 그림 폭이 칸 폭에 맞도록
/// 줄인 배율([imageWidth] / 칸 폭)을 따른다. 그림을 못 읽으면 종이 색만 칠한다.
class NineSliceImage extends StatefulWidget {
  const NineSliceImage({
    super.key,
    required this.asset,
    required this.imageWidth,
    required this.centerSlice,
  });

  final String asset;

  /// 그림의 실제 폭 (픽셀) — 가장자리를 얼마나 줄일지 정한다
  final double imageWidth;

  /// 늘어나는 가운데 칸 (그림 픽셀 기준)
  final Rect centerSlice;

  @override
  State<NineSliceImage> createState() => _NineSliceImageState();
}

class _NineSliceImageState extends State<NineSliceImage> {
  ImageStream? _stream;
  ImageInfo? _info;
  late final _listener = ImageStreamListener(
    (info, _) {
      if (!mounted) {
        info.dispose();
        return;
      }
      setState(() {
        _info?.dispose();
        _info = info;
      });
    },
    onError: (error, stack) {}, // 못 읽으면 종이 색만
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _resolve();
  }

  @override
  void didUpdateWidget(NineSliceImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.asset != widget.asset) _resolve();
  }

  void _resolve() {
    final stream = AssetImage(widget.asset)
        .resolve(createLocalImageConfiguration(context));
    if (stream.key == _stream?.key) return;
    _stream?.removeListener(_listener);
    _stream = stream..addListener(_listener);
  }

  @override
  void dispose() {
    _stream?.removeListener(_listener);
    _info?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final image = _info?.image;
    if (image == null) return const ColoredBox(color: AppColors.paper);
    return CustomPaint(
      size: Size.infinite,
      painter: _NineSlicePainter(
        image: image,
        imageWidth: widget.imageWidth,
        centerSlice: widget.centerSlice,
      ),
    );
  }
}

class _NineSlicePainter extends CustomPainter {
  const _NineSlicePainter({
    required this.image,
    required this.imageWidth,
    required this.centerSlice,
  });

  final ui.Image image;
  final double imageWidth;
  final Rect centerSlice;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    // 그림 픽셀 → 화면: 그림 폭이 칸 폭이 되는 배율. 실제 그림이 더 크면(고해상도) 맞춰 준다
    final scale = imageWidth / size.width;
    final pixelRatio = image.width / imageWidth;
    final slice = Rect.fromLTRB(
      centerSlice.left * pixelRatio,
      centerSlice.top * pixelRatio,
      centerSlice.right * pixelRatio,
      centerSlice.bottom * pixelRatio,
    );
    final k = scale * pixelRatio; // 캔버스를 이만큼 줄여서 그림 픽셀로 그린다
    final dst = Rect.fromLTWH(0, 0, size.width * k, size.height * k);
    // 칸이 가장자리 두께보다 낮으면 drawImageNine이 그릴 수 없다 — 그냥 늘려 그린다
    final minW = slice.left + (image.width - slice.right);
    final minH = slice.top + (image.height - slice.bottom);
    canvas.save();
    canvas.scale(1 / k);
    final paint = Paint()..filterQuality = FilterQuality.medium;
    if (dst.width < minW || dst.height < minH) {
      canvas.drawImageRect(
        image,
        Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
        dst,
        paint,
      );
    } else {
      canvas.drawImageNine(image, slice, dst, paint);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_NineSlicePainter old) =>
      old.image != image ||
      old.imageWidth != imageWidth ||
      old.centerSlice != centerSlice;
}
