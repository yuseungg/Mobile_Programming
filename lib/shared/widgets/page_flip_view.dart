// 주인: C — 노트 쪽 넘기기 (앱의 대표 모션, claude/여백-노트-디자인.md)
//
// - 오른쪽 아래 모서리를 누르거나 왼쪽으로 밀면 다음 쪽, 왼쪽 아래 모서리 · 오른쪽으로 밀면 앞 쪽
// - 쪽은 왼쪽 가장자리(제본 선)를 축으로 돌며 넘어간다 — 약 0.35초
// - 모션 줄이기(접근성 설정)면 돌리지 않고 페이드
// - 쪽이 하나면 넘기기 장치를 아예 두지 않는다
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/strings.dart';
import '../../app/theme.dart';

class PageFlipView extends StatefulWidget {
  const PageFlipView({
    super.key,
    required this.pageCount,
    required this.pageBuilder,
    this.initialPage = 0,
    this.onPageChanged,
    this.duration = const Duration(milliseconds: 350),
  });

  final int pageCount;

  /// 쪽 하나를 그린다. 쪽 배경(종이)까지 그려야 넘길 때 뒤쪽이 비쳐 보이지 않는다
  final IndexedWidgetBuilder pageBuilder;
  final int initialPage;
  final ValueChanged<int>? onPageChanged;
  final Duration duration;

  @override
  State<PageFlipView> createState() => PageFlipViewState();
}

class PageFlipViewState extends State<PageFlipView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: widget.duration);
  late int _page = math.min(math.max(widget.initialPage, 0), _lastPage);

  /// 넘기는 중인 방향: 1 = 다음 쪽, -1 = 앞 쪽, 0 = 멈춤
  int _direction = 0;

  int get page => _page;
  int get _lastPage => math.max(0, widget.pageCount - 1);
  bool get canGoNext => _page < _lastPage;
  bool get canGoPrevious => _page > 0;

  @override
  void didUpdateWidget(PageFlipView oldWidget) {
    super.didUpdateWidget(oldWidget);
    // 화면 크기가 바뀌어 쪽 수가 줄면 마지막 쪽으로
    if (_page > _lastPage) {
      _page = _lastPage;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> next() => _flip(1);
  Future<void> previous() => _flip(-1);

  Future<void> _flip(int direction) async {
    if (_direction != 0) return;
    if (direction > 0 && !canGoNext) return;
    if (direction < 0 && !canGoPrevious) return;

    setState(() => _direction = direction);
    // 모션 줄이기면 돌리지 않고 짧게 페이드 (AnimatedSwitcher가 맡는다)
    if (!MediaQuery.disableAnimationsOf(context)) {
      await _controller.forward(from: 0);
    }
    if (!mounted) return;
    setState(() {
      _page += direction;
      _direction = 0;
    });
    _controller.reset();
    widget.onPageChanged?.call(_page);
  }

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    return GestureDetector(
      // 세로 스크롤은 막지 않게 가로 끌기만 본다
      onHorizontalDragEnd: widget.pageCount < 2
          ? null
          : (details) {
              final v = details.primaryVelocity ?? 0;
              if (v < -150) next();
              if (v > 150) previous();
            },
      child: Stack(
        children: [
          if (reduced)
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 150),
              child: KeyedSubtree(
                key: ValueKey(_page),
                child: widget.pageBuilder(context, _page),
              ),
            )
          else
            _flipping(context),
          if (widget.pageCount > 1) ..._cornerButtons(),
        ],
      ),
    );
  }

  /// 넘기는 동안: 다음 쪽은 아래에 깔고, 지금 쪽이 왼쪽 가장자리를 축으로 돈다.
  /// 앞 쪽으로 갈 때는 거꾸로 — 앞 쪽이 돌아 들어와 덮는다.
  Widget _flipping(BuildContext context) {
    if (_direction == 0) {
      return KeyedSubtree(
        key: ValueKey(_page),
        child: widget.pageBuilder(context, _page),
      );
    }
    final forward = _direction > 0;
    final under = forward ? _page + 1 : _page;
    final turning = forward ? _page : _page - 1;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = Curves.easeInOut.transform(_controller.value);
        // 다음 쪽: 0 → 90도로 넘어감 / 앞 쪽: 90 → 0도로 돌아옴
        final turn = forward ? t : 1 - t;
        return Stack(
          children: [
            widget.pageBuilder(context, under),
            Transform(
              alignment: Alignment.centerLeft,
              transform: Matrix4.identity()
                ..setEntry(3, 2, 0.0012) // 원근
                ..rotateY(math.pi / 2 * turn), // 쪽 끝이 보는 사람 쪽으로 들리며 넘어간다
              child: Stack(
                children: [
                  widget.pageBuilder(context, turning),
                  // 돌수록 그늘이 진다
                  Positioned.fill(
                    child: IgnorePointer(
                      child: ColoredBox(
                        color: AppColors.stickyShadow
                            .withValues(alpha: 0.35 * turn),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  List<Widget> _cornerButtons() {
    return [
      if (canGoPrevious)
        Positioned(
          left: 0,
          bottom: 0,
          child: _Corner(
            label: AppStrings.pagePrevious,
            icon: Icons.chevron_left,
            onTap: previous,
          ),
        ),
      if (canGoNext)
        Positioned(
          right: 0,
          bottom: 0,
          child: _Corner(
            label: AppStrings.pageNext,
            icon: Icons.chevron_right,
            onTap: next,
          ),
        ),
    ];
  }
}

/// 모서리 넘기기 단추 — 누르는 자리는 48 × 48
class _Corner extends StatelessWidget {
  const _Corner({required this.label, required this.icon, required this.onTap});

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: Tooltip(
        message: label,
        child: InkResponse(
          onTap: onTap,
          radius: 28,
          child: SizedBox(
            width: 48,
            height: 48,
            child: Icon(icon, color: AppColors.textSub),
          ),
        ),
      ),
    );
  }
}
