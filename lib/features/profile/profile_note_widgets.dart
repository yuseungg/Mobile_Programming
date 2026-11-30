// S12 노트 디자인 조각 — 주인: C (화면 로직은 profile_screen, 주인 D)
import 'package:flutter/material.dart';

import '../../app/strings.dart';
import '../../app/theme.dart';
import 'badge_image.dart';

/// 표지 너비 / 높이
const shelfCoverAspect = 735 / 1048;

/// 천 표지 책 — 가운데 닉네임(눌러 찍은 명조), 짧은 줄, 읽은 날.
/// 아래쪽에 「모은 시 뱃지 n개」와 펠트 뱃지들. 왼쪽은 실로 엮은 책등이라 비운다
class ShelfBookCover extends StatelessWidget {
  const ShelfBookCover({
    super.key,
    required this.width,
    required this.nickname,
    required this.readDays,
    required this.badgeIds,
    required this.badgeTitles,
  });

  final double width;
  final String nickname;
  final int readDays;
  final List<String> badgeIds;
  final Map<String, String> badgeTitles;

  static const _emboss = [
    Shadow(color: Color(0x66FFFFFF), offset: Offset(0, 1)),
  ];

  @override
  Widget build(BuildContext context) {
    final height = width / shelfCoverAspect;
    final badgeSize = (width * 0.13).clamp(40.0, 64.0);
    return SizedBox(
      width: width,
      height: height,
      child: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              AppImages.bookCoverMine,
              fit: BoxFit.fill,
              errorBuilder: (context, error, stack) => const DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.all(Radius.circular(8)),
                ),
              ),
            ),
          ),
          Padding(
            // 왼쪽 책등 · 오른쪽 책장 두께를 피한다
            padding: EdgeInsets.fromLTRB(
              width * 0.11,
              height * 0.17,
              width * 0.09,
              height * 0.08,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    nickname,
                    style: TextStyle(
                      fontFamily: AppFonts.myeongjo,
                      fontSize: (width * 0.085).clamp(26.0, 46.0),
                      fontWeight: FontWeight.w700,
                      color: AppColors.coverInk,
                      shadows: _emboss,
                    ),
                  ),
                ),
                SizedBox(height: height * 0.035),
                Center(
                  child: Container(
                    width: 48,
                    height: 1,
                    color: AppColors.coverInk.withValues(alpha: 0.5),
                  ),
                ),
                SizedBox(height: height * 0.03),
                Text(
                  AppStrings.profileReadDays(readDays),
                  textAlign: TextAlign.center,
                  style: AppText.bodySub.copyWith(
                    fontFamily: AppFonts.myeongjo,
                    color: AppColors.coverInk,
                    shadows: _emboss,
                  ),
                ),
                const Spacer(),
                // 모은 시 뱃지 — 문구 없이 그림만 (기획서 F8). 어느 시인지는 길게 누르면
                Row(
                  children: [
                    Text(
                      AppStrings.profileBadges,
                      style: AppText.bodyStrong.copyWith(
                        fontFamily: AppFonts.myeongjo,
                        color: AppColors.coverInk,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      AppStrings.profileBadgeCount(badgeIds.length),
                      style: AppText.caption.copyWith(color: AppColors.coverInk),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (badgeIds.isEmpty)
                  Text(
                    AppStrings.profileNoBadges,
                    style: AppText.caption.copyWith(color: AppColors.coverInk),
                  )
                else
                  Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    children: [
                      for (final badgeId in badgeIds)
                        Tooltip(
                          message: badgeTitles[badgeId] ?? '',
                          child: BadgeImage(poemId: badgeId, size: badgeSize),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
