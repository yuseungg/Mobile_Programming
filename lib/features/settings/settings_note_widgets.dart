// S10 · S11 노트 디자인 조각 — 주인: C
import 'package:flutter/material.dart';

import '../../app/theme.dart';

/// 명조로 쓴 값 — 모델 이름 · 말투 · 사용량
TextStyle settingsValueStyle({bool strong = false, Color? color}) =>
    AppText.bodyStrong.copyWith(
      fontFamily: AppFonts.myeongjo,
      fontSize: strong ? 20 : 17,
      fontWeight: strong ? FontWeight.w700 : FontWeight.w400,
      color: color ?? AppColors.poemInk,
    );

/// 명조 소제목 — 「AI 모델」, 「질문을 만들 때 쓸 모델」
class SettingsHeading extends StatelessWidget {
  const SettingsHeading(this.text, {super.key, this.strong = false});

  final String text;
  final bool strong;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: AppText.bodyStrong.copyWith(
        fontFamily: AppFonts.myeongjo,
        fontSize: 19,
        fontWeight: strong ? FontWeight.w700 : FontWeight.w400,
        color: AppColors.poemInk,
      ),
    );
  }
}

/// S10 한 줄 — 왼쪽 굵은 라벨, 오른쪽 값 (아래 가는 줄)
class SettingsRow extends StatelessWidget {
  const SettingsRow({super.key, required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 18),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          // 좁은 폰에서는 라벨 칸을 줄인다
          final labelW = constraints.maxWidth < 380 ? 104.0 : 160.0;
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: labelW,
                child: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    label,
                    style: AppText.bodyStrong.copyWith(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.poemInk,
                    ),
                  ),
                ),
              ),
              Expanded(child: child),
            ],
          );
        },
      ),
    );
  }
}

/// 연필로 동그라미 친 듯한 타원 — 고른 것 둘레에 그린다
class PencilCircle extends StatelessWidget {
  const PencilCircle({super.key, required this.circled, required this.child});

  final bool circled;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      foregroundPainter: circled ? const _PencilOvalPainter() : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
        child: child,
      ),
    );
  }
}

class _PencilOvalPainter extends CustomPainter {
  const _PencilOvalPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.pencil
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..isAntiAlias = true;
    final rect = Offset.zero & size;
    // 손으로 두 번 돌린 것처럼 — 살짝 어긋난 타원 둘
    canvas.drawOval(rect.deflate(1.5), paint);
    canvas.drawOval(
      Rect.fromLTRB(rect.left + 4, rect.top + 0.5, rect.right - 1, rect.bottom - 2.5),
      paint..color = AppColors.pencil.withValues(alpha: 0.6),
    );
  }

  @override
  bool shouldRepaint(_PencilOvalPainter oldDelegate) => false;
}

/// S11 모델 하나 — 이름(명조) · 오른쪽에 짧은 설명. 고른 것은 연필 동그라미
class ModelOption extends StatelessWidget {
  const ModelOption({
    super.key,
    required this.model,
    required this.description,
    required this.selected,
    required this.onTap,
  });

  final String model;
  final String description;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(
            children: [
              Expanded(
                flex: 3,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: PencilCircle(
                    circled: selected,
                    child: Text(
                      model,
                      style: settingsValueStyle(
                        color: selected ? AppColors.poemInk : AppColors.textSub,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: Text(description, style: AppText.caption),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// S11 말투 하나 — 굵은 명조 낱말. 고른 것은 연필 동그라미
class ToneOption extends StatelessWidget {
  const ToneOption({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: PencilCircle(
          circled: selected,
          child: Text(
            label,
            style: settingsValueStyle(
              strong: true,
              color: selected ? AppColors.poemInk : AppColors.textSub,
            ),
          ),
        ),
      ),
    );
  }
}
