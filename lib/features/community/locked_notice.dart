// 잠금 안내 — 주인: D
// 기획서 5장 「잠금 한 곳」: S06에서 저장해야 S07·S08·S09가 그 시에 대해 열린다.
// 저장하지 않은 시의 남의 대화는 어디서도 볼 수 없다.
//
// 화면 분기만으로는 우회할 수 있다. 실제 차단은 C의 Firestore 보안 규칙이
// 맡고(기획서 7장), 이 위젯은 사람에게 이유를 보여 주는 쪽이다.
import 'package:flutter/material.dart';

import '../../app/router.dart';
import '../../app/strings.dart';
import '../../app/theme.dart';

/// 읽어 오지 못했을 때 (잠금 예외 · 네트워크 · 그 밖의 실패).
///
/// D 화면 네 개(S07 · S08 · S09 · S12)가 같이 쓴다. 이유를 단정하지 않는다 —
/// C의 저장소는 저장하지 않은 시의 대화를 읽으면 예외를 던지고, 네트워크
/// 실패도 같은 자리로 온다. 둘을 구분해 문구를 고르는 것은 저장소의 예외
/// 타입이 들어온 뒤에 한다. 지금 중요한 것은 **스피너가 영원히 돌지 않는 것**이다.
class UnavailableNotice extends StatelessWidget {
  const UnavailableNotice({super.key, this.onRetry, this.compact = false});

  final VoidCallback? onRetry;

  /// 화면 가운데에 혼자 뜨는 자리(S07 · S09 · S12)가 아니라 **글 흐름 안**에
  /// 들어갈 때 (S04 읽기 · S08 목록). 병아리를 옆에 눕히고 높이를 80쯤으로
  /// 줄인다 — 자세한 이유는 파일 맨 아래 「왜 compact가 따로 있나」.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final mascot = _Mascot(
      AppImages.mascotError,
      fallback: Icons.cloud_off_outlined,
      height: compact ? 52 : 120,
    );
    final message = Text(
      AppStrings.noticeUnavailable,
      style: AppText.bodySub,
      textAlign: compact ? TextAlign.start : TextAlign.center,
    );
    final retry = onRetry == null
        ? null
        : TextButton(
            onPressed: onRetry,
            child: Text(AppStrings.noticeUnavailableAction),
          );

    // 글 흐름 안 — 병아리 · 글 · 단추를 한 줄에 눕힌다 (높이 70쯤)
    if (compact) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            mascot,
            const SizedBox(width: 12),
            Expanded(child: message),
            if (retry != null) retry,
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
      child: Column(
        children: [
          mascot,
          const SizedBox(height: 16),
          message,
          if (retry != null) ...[
            const SizedBox(height: 20),
            retry,
          ],
        ],
      ),
    );
  }
}

class LockedNotice extends StatelessWidget {
  const LockedNotice({super.key, required this.poemId, this.compact = false});

  /// 글 흐름 안에 들어갈 때 (S08 목록). [UnavailableNotice.compact]와 같다.
  final bool compact;

  /// 읽으러 갈 시. null이면 읽기로 보내는 버튼을 숨긴다.
  final String? poemId;

  @override
  Widget build(BuildContext context) {
    final target = poemId;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 24, vertical: compact ? 24 : 48),
      child: Column(
        children: [
          _Mascot(
            AppImages.mascotLocked,
            fallback: Icons.lock_outline,
            height: compact ? 88 : 120,
          ),
          SizedBox(height: compact ? 10 : 16),
          Text(
            AppStrings.communityLockedTitle,
            style: AppText.bodyStrong,
            textAlign: TextAlign.center,
          ),
          SizedBox(height: compact ? 6 : 8),
          Text(
            AppStrings.communityLockedBody,
            style: AppText.bodySub,
            textAlign: TextAlign.center,
          ),
          if (target != null) ...[
            SizedBox(height: compact ? 4 : 20),
            TextButton(
              onPressed: () => Navigator.of(context).pushNamed(
                AppRoutes.reading(target),
              ),
              child: Text(AppStrings.communityLockedAction),
            ),
          ],
        ],
      ),
    );
  }
}

// 왜 compact가 따로 있나.
//
// [UnavailableNotice]는 두 가지 자리에 쓰인다. 하나는 화면 가운데에 혼자 뜨는
// 자리(S07 · S09 · S12)로, 여기서는 병아리를 크게 둘 수 있다. 다른 하나는 글
// 흐름 안(S04 읽기 · S08 목록)으로, 안내가 높으면 아래에 올 것을 밀어낸다.
//
// #87 리뷰에서 360×640 폰으로 재 본 S04의 「다시 시도」 위치:
//   세로 120 병아리  → Offset(180.0, 820.5)  — 화면(640) 밖, 스크롤해야 닿는다
//   세로로만 줄임     → Offset(180.0, 718.5)  — 아직 밖
//   가로로 눕힘       → 아래 테스트가 지킨다 — 스크롤 없이 닿는다
// 그래서 compact는 「작게」가 아니라 **옆으로 눕히기**다. 세로로 쌓는 모양은
// 그 자리에 안 맞는다.
//
// [LockedNotice]는 S08 목록 자리에서 혼자 뜨므로(아래에 카드가 없다) 세로
// 모양을 두고 병아리와 여백만 줄인다.

// 안내 위의 마스코트. 그림을 못 읽으면 예전 아이콘으로
class _Mascot extends StatelessWidget {
  const _Mascot(this.asset, {required this.fallback, required this.height});

  final String asset;
  final IconData fallback;
  final double height;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      asset,
      height: height,
      // cacheHeight로 디코드 크기를 줄이는 쪽도 해 봤지만, 그러면 그림 제공자가
      // ResizeImage로 감싸여 part_b_test의 find.image(AssetImage(...))가 못 찾는다.
      // 안내는 자주 뜨는 자리가 아니라 그대로 둔다.
      errorBuilder: (context, error, stack) =>
          Icon(fallback, size: 32, color: AppColors.textFaint),
    );
  }
}
