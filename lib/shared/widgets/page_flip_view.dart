// 주인: C — 노트 쪽 넘기기 (앱의 대표 모션, claude/여백-노트-디자인.md)
//
// - 쪽 아래 「다음 쪽 >」을 누르거나 왼쪽으로 밀면 다음 쪽, 「< 앞 쪽」 · 오른쪽으로 밀면 앞 쪽
//   (단추는 글씨를 가리지 않게 쪽 아래 따로 둔 줄에 — [controlsHeight])
// - 쪽은 왼쪽 가장자리(제본 선)를 축으로 돌며 넘어간다 — 약 0.35초
// - 모션 줄이기(접근성 설정)면 돌리지 않고 페이드
// - 쪽이 하나면 넘기기 장치를 아예 두지 않는다
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/sounds.dart';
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

  /// 쪽이 여럿일 때 쪽 아래에 붙는 넘기기 단추 줄의 높이 — 이만큼 자리를 더 잡아야 한다
  static const controlsHeight = 40.0;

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
    appSounds.pageTurn(); // 쪽이 돌기 시작하는 순간 「샤락」 (lib/app/sounds.dart)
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: reduced
                ? AnimatedSwitcher(
                    duration: const Duration(milliseconds: 150),
                    child: KeyedSubtree(
                      key: ValueKey(_page),
                      child: widget.pageBuilder(context, _page),
                    ),
                  )
                : _flipping(context),
          ),
          if (widget.pageCount > 1)
            SizedBox(
              height: PageFlipView.controlsHeight,
              child: Row(
                children: [
                  if (canGoPrevious)
                    _PageButton(
                      label: AppStrings.pagePrevious,
                      icon: Icons.chevron_left,
                      iconFirst: true,
                      onTap: previous,
                    ),
                  const Spacer(),
                  if (canGoNext)
                    _PageButton(
                      label: AppStrings.pageNext,
                      icon: Icons.chevron_right,
                      iconFirst: false,
                      onTap: next,
                    ),
                ],
              ),
            ),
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
}

/// 쪽 아래 작은 글씨 단추 — 「< 앞 쪽」 · 「다음 쪽 >」. 누르는 자리는 높이 40
class _PageButton extends StatelessWidget {
  const _PageButton({
    required this.label,
    required this.icon,
    required this.iconFirst,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool iconFirst;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final arrow = Icon(icon, size: 18, color: AppColors.textSub);
    final text = Text(label, style: AppText.caption.copyWith(color: AppColors.textSub));
    return Tooltip(
      message: label,
      excludeFromSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(4),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: iconFirst ? [arrow, text] : [text, arrow],
          ),
        ),
      ),
    );
  }
}
