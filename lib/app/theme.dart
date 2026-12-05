// 주인: A
// 색·글꼴은 여기서만 정한다. 화면 파일 안에 색 코드(Color(0x…))를 직접 쓰지 않는다.
// 기준: docs/여백-기획서최종.md 부록 B 디자인 토큰 → 노트 디자인(2026-11-28)으로 값 교체
import 'package:flutter/material.dart';

/// 디자인 토큰 — 색 (노트 디자인, claude/여백-노트-디자인.md 「색 제안」)
///
/// 이름은 처음 정한 그대로 두고 값만 노트 색으로 바꿨다 — 화면 파일에 색 코드가 없어서
/// 여기만 바꾸면 앱 전체가 바뀐다. 글자 대비는 노트 종이(#F7EEDF) 위 4.5:1 이상으로 맞췄다.
class AppColors {
  AppColors._();

  static const background = Color(0xFFEFE0C8); // 책상 — 화면 바탕
  static const card = Color(0xFFF7EEDF); // 노트 종이 — 카드 · 시트 · 창
  static const input = Color(0xFFFBF6EC); // 입력 배경 — 종이보다 한 단계 밝게
  static const text = Color(0xFF3A2814); // 본문 · 시 잉크 (진갈색)
  static const textSub = Color(0xFF6E5A44); // 보조 · 안내 글
  static const textFaint = Color(0xFF73604B); // 흐린 글 (종이 5.2 · 바탕 4.6 · 강조 배경 4.6 : 1 — A 리뷰 #73)
  static const border = Color(0xFFD9C4A8); // 테두리 — 노트 줄보다 조금 진하게
  static const accent = Color(0xFF92501A); // 강조 · 선택된 탭 (밤색)
  static const accentBg = Color(0xFFF2DFC6); // 강조 배경
  static const confirmed = Color(0xFF2F6B4F); // 확인됨 (초록, 종이 위 5.5:1)
  static const info = Color(0xFF4F5F68); // 정보 (회청)

  // ── 노트 디자인에서 새로 쓰는 색 ─────────────────
  static const desk = background; // 책상
  static const paper = card; // 노트 종이
  static const noteLine = Color(0xFFE2CFB8); // 노트 가로줄
  static const poemInk = text; // 시 글씨
  static const myInk = Color(0xFF24477A); // 내 글(낱말 · 해석) — 파란 볼펜
  static const guide = textSub; // 안내 글
  static const sticky = Color(0xFFFBE3AE); // 포스트잇
  static const stickyShadow = Color(0x332A1A08); // 포스트잇 · 종이 그림자
  static const highlighter = Color(0xFFFCCE57); // 형광펜
  static const pencil = Color(0xFF8C7B68); // 연필 점선 — AI가 지금 가리키는 줄 (S05)
  static const memo = Color(0xFFFBF7EF); // 테이프로 붙인 메모지 — AI 질문 (S05)
  static const pausedUnderline = Color(0xFFB5582A); // 멈춘 줄 밑줄
  static const tabSelected = accent; // 선택된 탭
  static const ribbonBrown = Color(0xFF7A4A26); // 노트 아래 책갈피 리본 (주황 리본에 입히는 색)

  /// 책 표지 — 책장의 시 4편 (olive · red · slate · burgundy 순)
  static const bookOlive = Color(0xFF6E6A43);
  static const chipSelected = bookOlive; // S08 시 고르기 — 고른 칩 (글씨는 bookTitle, 대비 5.0:1 · AA)
  static const coverInk = Color(0xFF5E4027); // S12 천 표지에 눌러 찍은 글씨 (표지 위 대비 7:1 이상)
  static const bookRed = Color(0xFFAD6145);
  static const bookSlate = Color(0xFF5F6F78);
  static const bookBurgundy = Color(0xFF6B4A5E);
  static const bookTitle = Color(0xFFFBF3E6); // 책 표지 위 제목
  static const bookTextShadow = Color(0x66000000); // 표지 결 · 얼룩 위에서도 글씨가 또렷하게
  static const bookAuthor = Color(0xFFF3E6D2); // 책 표지 위 시인 (불투명 — 네 표지 모두 4.6:1 이상, A 리뷰 #75)
}

/// 노트 디자인 화면의 내용 폭 — 태블릿(동료 평가 기기)에서는 가운데 이 폭으로 모은다
class AppLayout {
  AppLayout._();

  static const maxContentWidth = 600.0;

  /// 화면 폭 [width]에서 내용을 가운데로 모으는 좌우 여백 (폰에서는 0)
  static double sidePadding(double width) =>
      width > maxContentWidth ? (width - maxContentWidth) / 2 : 0;
}

/// 노트 디자인 이미지 경로 (assets/images/note/). 화면에서는 이 이름만 쓴다.
class AppImages {
  AppImages._();

  static const _dir = 'assets/images/note';
  static const paper = '$_dir/bg_paper.jpg'; // 민무늬 종이 배경
  static const sunlight = '$_dir/bg_sunlight.png'; // 햇빛 그림자 — 왼쪽 위에 고정
  static const desk = '$_dir/bg_desk.jpg'; // 예비 배경
  static const noteHome = '$_dir/note_home.png'; // 홈 노트 (줄은 코드로)
  static const mascotReading = '$_dir/mascot_reading.png';
  static const stickySmall = '$_dir/sticky_small.png';
  static const bookRibbon = '$_dir/book_ribbon.png'; // 주황 리본 — 이어 읽기
  static const shelf = '$_dir/shelf_stand.png';
  static const bookOlive = '$_dir/book_olive.png';
  static const bookRed = '$_dir/book_red.png';
  static const bookSlate = '$_dir/book_slate.png';
  static const bookBurgundy = '$_dir/book_burgundy.png';
  static const pageSingle = '$_dir/page_single.png'; // 노트 종이 한 장 — 쪽 넘길 때 넘어가는 쪽
  static const stickyLarge = '$_dir/sticky_large.png'; // S04 아래 큰 포스트잇
  static const highlighter = '$_dir/highlighter.png'; // 형광펜 자국 — 주 버튼 뒤
  static const tapeShort = '$_dir/tape_short.png'; // 짧은 종이테이프 — S05 AI 질문 메모지 모서리
  static const tapeLong = '$_dir/tape_long.png'; // 긴 종이테이프 — S05 위 고정 시 쪽지
  static const fountainPen = '$_dir/fountain_pen.png'; // 책상 위 만년필 — 홈 노트 옆 빈자리 장식
  static const penStand = '$_dir/pen_stand.png'; // 만년필 꽂이 — 홈 노트 옆 빈자리 장식
  static const bookCoverMine = '$_dir/book_cover_mine.png'; // 천 표지 책 — S12 선반 (735×1048, 너비/높이 0.701)
  static const brushYellow = '$_dir/brush_yellow.png'; // 옅은 노란 붓 자국 — S10 · S11 주 버튼 (1438×283)
  static const brushWhite = '$_dir/brush_white.png'; // 흰 붓 자국 — S01 · S02 주 버튼 (1185×234)
  static const cardPaper = '$_dir/card_paper.png'; // 그림자 진 종이 카드 — S08 대화 카드 (9조각)
  static const cardPaperShort = '$_dir/card_paper_short.png'; // 낮은 종이 카드 — S09 대화의 흐름 (9조각)

  // 마스코트 (C #57, assets/images/) — 안내 위젯에서 아이콘 대신
  static const mascotError = 'assets/images/mascot_error.png'; // 갸웃하는 병아리 — 못 불러왔을 때
  static const mascotLocked = 'assets/images/mascot_locked.png'; // 자물쇠 든 병아리 — 저장 전 잠금
}

/// 디자인 토큰 — 글꼴
/// 노트 디자인(원칙 5를 바꿈, 2026-11-28 팀 결정): 시는 손글씨 [poem], 내 글은 손글씨 [handwriting]
/// 명조: 아직 노트 디자인으로 옮기지 않은 화면의 시 · 해석 · 앱 이름
/// 고딕: 그 밖의 모든 글씨 — AI 메시지, UI 라벨, 버튼, 설명
/// 폰트를 바꿀 때는 이 값과 pubspec.yaml만 고친다.
class AppFonts {
  AppFonts._();

  static const myeongjo = 'NanumMyeongjo';
  static const gothic = 'NotoSansKR';

  /// 시 본문 · 시 제목 — 교보 손글씨 2020 박도연
  static const poem = 'KyoboHandwriting2020';

  /// 내 글(낱말 · 해석 · 대화 답) — 온글잎 범준필기체
  static const handwriting = 'OwnglyphBeomjun';
}

/// 글자 스타일 모음. 화면에서는 이 스타일만 가져다 쓴다.
class AppText {
  AppText._();

  // ── 손글씨 (노트 디자인 — 시 · 내 글만) ─────────────────
  /// 노트 한 줄의 높이. 노트 줄(LinedNote)도 이 값으로 그어서 글씨가 줄 위에 앉는다
  static const noteLineHeight = 36.0;

  /// 노트 위 시 본문 — 시 잉크
  static const poemHand = TextStyle(
    fontFamily: AppFonts.poem,
    fontSize: 24,
    height: noteLineHeight / 24,
    color: AppColors.poemInk,
  );

  /// 노트 위 시 제목
  static const poemTitleHand = TextStyle(
    fontFamily: AppFonts.poem,
    fontSize: 40,
    height: 1.2,
    color: AppColors.poemInk,
  );

  /// 작은 시 글씨 (홈 오늘의 시 첫 두 줄, 책장 아래 제목)
  static const poemHandSmall = TextStyle(
    fontFamily: AppFonts.poem,
    fontSize: 20,
    height: 1.5,
    color: AppColors.poemInk,
  );

  /// 노트 위 내 글 (해석 · 대화 답) — 파란 볼펜, 시와 같은 줄 높이
  static const myHand = TextStyle(
    fontFamily: AppFonts.handwriting,
    fontSize: 24,
    height: noteLineHeight / 24,
    color: AppColors.myInk,
  );

  /// S02 밑줄 위 닉네임 — 앱이 정해 준 이름이라 손글씨가 아니라 명조
  static const nicknameSlip = TextStyle(
    fontFamily: AppFonts.myeongjo,
    fontSize: 26,
    fontWeight: FontWeight.w700,
    color: AppColors.poemInk,
  );

  /// 포스트잇 위 첫 낱말 — 크게
  static const myHandLarge = TextStyle(
    fontFamily: AppFonts.handwriting,
    fontSize: 32,
    height: 1.3,
    color: AppColors.myInk,
  );


  // ── 명조 (시의 편) ──────────────────────────────
  static const appName = TextStyle(
    fontFamily: AppFonts.myeongjo,
    fontSize: 44,
    fontWeight: FontWeight.w700,
    letterSpacing: 6,
    color: AppColors.text,
  );
  static const appNameSmall = TextStyle(
    fontFamily: AppFonts.myeongjo,
    fontSize: 22,
    fontWeight: FontWeight.w700,
    letterSpacing: 3,
    color: AppColors.text,
  );
  static const poemTitle = TextStyle(
    fontFamily: AppFonts.myeongjo,
    fontSize: 24,
    fontWeight: FontWeight.w700,
    color: AppColors.text,
  );
  static const poemTitleSmall = TextStyle(
    fontFamily: AppFonts.myeongjo,
    fontSize: 18,
    fontWeight: FontWeight.w700,
    color: AppColors.text,
  );
  static const poemLine = TextStyle(
    fontFamily: AppFonts.myeongjo,
    fontSize: 17,
    height: 2.0,
    color: AppColors.text,
  );
  static const poemLineCompact = TextStyle(
    fontFamily: AppFonts.myeongjo,
    fontSize: 14,
    height: 1.8,
    color: AppColors.text,
  );
  static const interpretation = TextStyle(
    fontFamily: AppFonts.myeongjo,
    fontSize: 16,
    height: 1.85,
    color: AppColors.text,
  );
  static const interpretationLarge = TextStyle(
    fontFamily: AppFonts.myeongjo,
    fontSize: 17,
    height: 1.9,
    color: AppColors.text,
  );
  static const poemQuote = TextStyle(
    fontFamily: AppFonts.myeongjo,
    fontSize: 15,
    height: 1.6,
    color: AppColors.textSub,
  );
  static const firstWord = TextStyle(
    fontFamily: AppFonts.myeongjo,
    fontSize: 26,
    fontWeight: FontWeight.w700,
    color: AppColors.accent,
  );

  /// 사용자 해석을 작게 (대조 화면, 공개 대화 상세)
  static const interpretationSmall = TextStyle(
    fontFamily: AppFonts.myeongjo,
    fontSize: 15,
    height: 1.6,
    color: AppColors.text,
  );

  /// 사용자 해석 미리보기 (공개 대화 카드, 두 줄 자르기)
  static const interpretationPreview = TextStyle(
    fontFamily: AppFonts.myeongjo,
    fontSize: 13,
    height: 1.4,
    color: AppColors.text,
  );

  /// 프로필 동그라미 안의 닉네임 첫 글자
  static const avatarInitial = TextStyle(
    fontFamily: AppFonts.myeongjo,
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

  /// 강조색 배경 위의 작은 태그 글자 (예: 대조 화면의 「나」)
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
    // 주 버튼은 진갈색(본문색). 강조색은 '저장하기'처럼 잠금을 여는 순간에만 쓴다 (목업 기준).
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
