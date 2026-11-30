// 주인: C — 노트 한 장 (note_home을 9조각으로 늘린 것)
import 'package:flutter/material.dart';

import '../../app/theme.dart';

/// 노트 한 장 위에 [child]를 올린다. S05 대화 · S06 내 해석이 같이 쓴다.
///
/// 노트 그림(note_home)을 9조각으로 늘려서 가장자리(왼쪽 제본 · 종이 두께)는
/// 그대로 두고 가운데만 늘어난다. 높이는 바깥이 정해 주면(Expanded) 그 높이,
/// 아니면 [child] 높이를 따른다. 그림을 못 읽으면 종이 색만 남는다.
class NoteSheet extends StatelessWidget {
  const NoteSheet({super.key, required this.child});

  final Widget child;

  // ReadingNote와 같은 9조각 — 가장자리(왼쪽 페이지 끝 · 제본 · 종이 두께)는 그대로
  static const _imageWidth = 1141.0;
  static const _slice = Rect.fromLTRB(90, 40, 1090, 950);

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final noteW = constraints.maxWidth - 8;
        final scale = _imageWidth / noteW;
        return Padding(
          padding: const EdgeInsets.only(right: 8),
          child: Stack(
            children: [
              Positioned.fill(
                child: Image.asset(
                  AppImages.noteHome,
                  scale: scale,
                  centerSlice: _slice,
                  fit: BoxFit.fill,
                  errorBuilder: (context, error, stack) =>
                      const ColoredBox(color: AppColors.paper),
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  80 / scale + 10,
                  20 / scale + 4,
                  50 / scale + 8,
                  60 / scale + 4,
                ),
                child: ClipRect(child: child),
              ),
            ],
          ),
        );
      },
    );
  }
}
