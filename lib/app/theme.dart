// 주인: A
// 색·글꼴은 여기서만 정한다. 화면 파일 안에 색 코드(Color(0x…))를 직접 쓰지 않는다.
// 기준: docs/여백-기획서최종.md 부록 B 디자인 토큰
import 'package:flutter/material.dart';

/// 디자인 토큰 — 색
class AppColors {
  AppColors._();

  static const background = Color(0xFFE8EAE2); // 배경
  static const card = Color(0xFFFBFBF7); // 카드
  static const input = Color(0xFFF1F2EC); // 입력 배경
  static const text = Color(0xFF1E3038); // 본문
  static const textSub = Color(0xFF5D6F74); // 보조 텍스트
  static const textFaint = Color(0xFF8B9A9C); // 흐린 텍스트
  static const border = Color(0xFFC9CFC3); // 테두리
  static const accent = Color(0xFF8A3A50); // 사용자 · 강조 (와인)
  static const accentBg = Color(0xFFF3E6E9); // 사용자 배경
  static const confirmed = Color(0xFF3D6B52); // 확인됨 (초록)
  static const info = Color(0xFF3B5470); // 정보
}

/// 디자인 토큰 — 글꼴
/// 시: 시 본문, 시 제목, 시 인용 — 교보손글씨 2020 박도연
/// 해석: 사용자가 쓴 해석 — 온글잎 범준필기체
/// 고딕: 앱 이름, 첫 낱말, AI 메시지, UI 라벨, 버튼, 설명
/// 글꼴 바꿀 땐 여기 이름만 바꾸면 됨 (화면은 AppText만 씀)
class AppFonts {
  AppFonts._();

  static const poem = 'KyoboHand2020';
  static const interpretation = 'OwnglyphBeomjun';
  static const gothic = 'NotoSansKR';
}

/// 글자 스타일 모음. 화면에서는 이 스타일만 가져다 쓴다.
class AppText {
  AppText._();

  // ── 시 · 해석은 손글씨, 앱 이름 · 첫 낱말 · 동그라미 글자는 고딕 ──
  static const appName = TextStyle(
    fontFamily: AppFonts.gothic,
    fontSize: 44,
    fontWeight: FontWeight.w700,
    letterSpacing: 6,
    color: AppColors.text,
  );
  static const appNameSmall = TextStyle(
    fontFamily: AppFonts.gothic,
    fontSize: 22,
    fontWeight: FontWeight.w700,
    letterSpacing: 3,
    color: AppColors.text,
  );
  static const poemTitle = TextStyle(
    fontFamily: AppFonts.poem,
    fontSize: 24,
    color: AppColors.text,
  );
  static const poemTitleSmall = TextStyle(
    fontFamily: AppFonts.poem,
    fontSize: 18,
    color: AppColors.text,
  );
  static const poemLine = TextStyle(
    fontFamily: AppFonts.poem,
    fontSize: 17,
    height: 2.0,
    color: AppColors.text,
  );
  static const poemLineCompact = TextStyle(
    fontFamily: AppFonts.poem,
    fontSize: 14,
    height: 1.8,
    color: AppColors.text,
  );
  static const interpretation = TextStyle(
    fontFamily: AppFonts.interpretation,
    fontSize: 16,
    height: 1.85,
    color: AppColors.text,
  );
  static const interpretationLarge = TextStyle(
    fontFamily: AppFonts.interpretation,
    fontSize: 17,
    height: 1.9,
    color: AppColors.text,
  );
  static const poemQuote = TextStyle(
    fontFamily: AppFonts.poem,
    fontSize: 15,
    height: 1.6,
    color: AppColors.textSub,
  );
  static const firstWord = TextStyle(
    fontFamily: AppFonts.gothic,
    fontSize: 26,
    fontWeight: FontWeight.w700,
    color: AppColors.accent,
  );

  /// 사용자 해석을 작게 (대조 화면, 공개 대화 상세)
  static const interpretationSmall = TextStyle(
    fontFamily: AppFonts.interpretation,
    fontSize: 15,
    height: 1.6,
    color: AppColors.text,
  );

  /// 사용자 해석 미리보기 (공개 대화 카드, 두 줄 자르기)
  static const interpretationPreview = TextStyle(
    fontFamily: AppFonts.interpretation,
    fontSize: 13,
    height: 1.4,
    color: AppColors.text,
  );

  /// 프로필 동그라미 안의 닉네임 첫 글자
  static const avatarInitial = TextStyle(
    fontFamily: AppFonts.gothic,
    fontSize: 28,
    fontWeight: FontWeight.w700,
    color: AppColors.accent,
  );

  // ── 고딕 (앱의 편) ──────────────────────────────
  static const userMessage = TextStyle(
    fontFamily: AppFonts.gothic,
    fontSize: 14,
    height: 1.6,
    color: AppColors.accent,
  );
  static const screenTitle = TextStyle(
    fontFamily: AppFonts.gothic,
    fontSize: 18,
    fontWeight: FontWeight.w700,
    color: AppColors.text,
  );
  static const heading = TextStyle(
    fontFamily: AppFonts.gothic,
    fontSize: 20,
    fontWeight: FontWeight.w700,
    height: 1.4,
    color: AppColors.text,
  );
  static const label = TextStyle(
    fontFamily: AppFonts.gothic,
    fontSize: 13,
    fontWeight: FontWeight.w500,
    color: AppColors.textSub,
  );
  static const body = TextStyle(
    fontFamily: AppFonts.gothic,
    fontSize: 15,
    height: 1.6,
    color: AppColors.text,
  );
  static const bodyStrong = TextStyle(
    fontFamily: AppFonts.gothic,
    fontSize: 15,
    fontWeight: FontWeight.w500,
    height: 1.6,
    color: AppColors.text,
  );
  static const bodySub = TextStyle(
    fontFamily: AppFonts.gothic,
    fontSize: 14,
    height: 1.6,
    color: AppColors.textSub,
  );
  static const aiMessage = TextStyle(
    fontFamily: AppFonts.gothic,
    fontSize: 14,
    height: 1.6,
    color: AppColors.text,
  );
  static const caption = TextStyle(
    fontFamily: AppFonts.gothic,
    fontSize: 12,
    height: 1.5,
    color: AppColors.textFaint,
  );
  static const lineNumber = TextStyle(
    fontFamily: AppFonts.gothic,
    fontSize: 11,
    color: AppColors.textFaint,
  );
  static const stopCount = TextStyle(
    fontFamily: AppFonts.gothic,
    fontSize: 12,
    fontWeight: FontWeight.w500,
    color: AppColors.accent,
  );
  static const relation = TextStyle(
    fontFamily: AppFonts.gothic,
    fontSize: 14,
    fontWeight: FontWeight.w700,
    color: AppColors.info,
  );
  static const confirmedNotice = TextStyle(
    fontFamily: AppFonts.gothic,
    fontSize: 13,
    fontWeight: FontWeight.w500,
    color: AppColors.confirmed,
  );
  static const warningNotice = TextStyle(
    fontFamily: AppFonts.gothic,
    fontSize: 13,
    fontWeight: FontWeight.w500,
    color: AppColors.accent,
  );

  /// 카드 제목 (공개 대화 카드 등)
  static const cardTitle = TextStyle(
    fontFamily: AppFonts.gothic,
    fontSize: 14,
    fontWeight: FontWeight.w700,
    color: AppColors.text,
  );

  /// 화면 안 구역 제목
  static const sectionTitle = TextStyle(
    fontFamily: AppFonts.gothic,
    fontSize: 15,
    fontWeight: FontWeight.w700,
    color: AppColors.text,
  );

  /// 프로필 닉네임. 값은 화면 제목과 같다.
  static const profileName = screenTitle;

  /// 와인 배경 위의 작은 태그 글자 (예: 대조 화면의 「나」)
  static const tagOnAccent = TextStyle(
    fontFamily: AppFonts.gothic,
    fontSize: 12,
    fontWeight: FontWeight.w700,
    color: AppColors.card,
  );

  /// 근거 행 번호 태그 (초록 = 확인됨)
  static const evidenceTag = TextStyle(
    fontFamily: AppFonts.gothic,
    fontSize: 12,
    fontWeight: FontWeight.w600,
    color: AppColors.confirmed,
  );

  /// 첫 낱말 태그 (공개 대화 카드)
  static const firstWordTag = TextStyle(
    fontFamily: AppFonts.gothic,
    fontSize: 12,
    fontWeight: FontWeight.w600,
    color: AppColors.accent,
  );

  /// 받은 뱃지 개수 (프로필)
  static const badgeCount = TextStyle(
    fontFamily: AppFonts.gothic,
    fontSize: 14,
    fontWeight: FontWeight.w600,
    color: AppColors.accent,
  );

  /// 흐린 안내문, 기울임 (프로필 선반 아래)
  static const captionItalic = TextStyle(
    fontFamily: AppFonts.gothic,
    fontSize: 12,
    height: 1.5,
    fontStyle: FontStyle.italic,
    color: AppColors.textFaint,
  );

  static const button = TextStyle(
    fontFamily: AppFonts.gothic,
    fontSize: 15,
    fontWeight: FontWeight.w500,
  );
}

/// 앱 전체 테마
ThemeData buildAppTheme() {
  final radius12 = BorderRadius.circular(12);

  return ThemeData(
    useMaterial3: true,
    fontFamily: AppFonts.gothic,
    scaffoldBackgroundColor: AppColors.background,
    colorScheme: const ColorScheme.light(
      primary: AppColors.accent,
      onPrimary: AppColors.card,
      secondary: AppColors.info,
      onSecondary: AppColors.card,
      surface: AppColors.card,
      onSurface: AppColors.text,
      onSurfaceVariant: AppColors.textSub,
      outline: AppColors.border,
      outlineVariant: AppColors.border,
      error: AppColors.accent,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.background,
      foregroundColor: AppColors.text,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: AppText.screenTitle,
    ),
    dividerTheme: const DividerThemeData(
      color: AppColors.border,
      thickness: 1,
      space: 1,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.input,
      hintStyle: AppText.bodySub.copyWith(color: AppColors.textFaint),
      helperStyle: AppText.caption,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: radius12,
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: radius12,
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: radius12,
        borderSide: const BorderSide(color: AppColors.accent, width: 1.5),
      ),
    ),
    // 주 버튼은 먹색(본문색). 와인은 '저장하기'처럼 잠금을 여는 순간에만 쓴다 (목업 기준).
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.text,
        foregroundColor: AppColors.card,
        minimumSize: const Size.fromHeight(52),
        textStyle: AppText.button,
        shape: RoundedRectangleBorder(borderRadius: radius12),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.text,
        backgroundColor: AppColors.card,
        minimumSize: const Size.fromHeight(52),
        textStyle: AppText.button,
        side: const BorderSide(color: AppColors.border),
        shape: RoundedRectangleBorder(borderRadius: radius12),
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        backgroundColor: AppColors.card,
        foregroundColor: AppColors.textSub,
        selectedBackgroundColor: AppColors.text,
        selectedForegroundColor: AppColors.card,
        side: const BorderSide(color: AppColors.border),
        textStyle: AppText.button,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.accent,
        textStyle: AppText.button,
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.card,
      indicatorColor: AppColors.accentBg,
      surfaceTintColor: AppColors.card,
      height: 68,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => AppText.label.copyWith(
          color: states.contains(WidgetState.selected)
              ? AppColors.accent
              : AppColors.textSub,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected)
              ? AppColors.accent
              : AppColors.textSub,
        ),
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? AppColors.card
            : AppColors.textFaint,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? AppColors.accent
            : AppColors.input,
      ),
      trackOutlineColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? AppColors.accent
            : AppColors.border,
      ),
    ),
    radioTheme: RadioThemeData(
      fillColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? AppColors.accent
            : AppColors.textFaint,
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: AppColors.card,
      selectedColor: AppColors.accentBg,
      side: const BorderSide(color: AppColors.border),
      labelStyle: AppText.bodyStrong,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.card,
      surfaceTintColor: AppColors.card,
      showDragHandle: true,
    ),
    // 확인 창 (S10 로그아웃 · S11 기록 지우기). 없으면 제목이 Material 기본 크기로 커진다
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.card,
      surfaceTintColor: AppColors.card,
      titleTextStyle: AppText.screenTitle,
      contentTextStyle: AppText.body,
      shape: RoundedRectangleBorder(borderRadius: radius12),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColors.text,
      contentTextStyle: AppText.body.copyWith(color: AppColors.card),
      behavior: SnackBarBehavior.floating,
    ),
  );
}
