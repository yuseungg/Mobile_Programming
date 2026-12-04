// 주인: C — 효과음을 내는 자리 (책 펼치기 · 쪽 넘기기)
//
// 언제 소리를 낼지는 C가 정해 두었다. 화면 쪽은 이미 아래를 부른다.
//   - [AppSounds.bookOpen]  S03 책장의 책을 눌러 S04로 갈 때, 표지가 열리기 시작하는 순간
//                           (lib/shared/widgets/book_open_route.dart — 0.7초 중 0.35초 지점)
//   - [AppSounds.pageTurn]  노트 쪽을 넘길 때 — S04 시 쪽 · S07 대조 쪽 (단추 · 밀기 둘 다)
//                           (lib/shared/widgets/page_flip_view.dart — 쪽이 돌기 시작하는 순간)
//
// 지금은 [SilentSounds]라 소리가 나지 않는다. 소리를 넣는 사람이 할 일:
//   1. 소리 파일을 assets/sounds/에 두고 pubspec.yaml assets에 등록한다
//      (book_open: 표지 「샤락」 0.3~0.5초, page_turn: 종이 「샤락」 0.3초 안팎 권장)
//   2. 재생 패키지(예: audioplayers)를 pubspec에 더하고, [AppSounds]를 구현한 클래스를 만든다
//   3. main.dart에서 runApp 전에 `appSounds = 만든클래스();` 한 줄
//   부르는 자리(위 두 파일)는 고치지 않아도 된다. 재생이 실패해도 화면은 멈추면 안 되므로
//   구현 안에서 예외를 먹는다.
//   테스트는 기본값(SilentSounds)으로 돌아서 소리 패키지 없이도 통과한다.

/// 효과음 — 소리를 내는 쪽이 구현한다. 둘 다 기다리지 않고 바로 돌아와야 한다.
abstract interface class AppSounds {
  /// 책 표지가 열린다 (S03 → S04)
  void bookOpen();

  /// 노트 쪽이 넘어간다 (S04 · S07)
  void pageTurn();
}

/// 소리를 내지 않는다 — 소리를 넣기 전 기본값이자 테스트용
class SilentSounds implements AppSounds {
  const SilentSounds();

  @override
  void bookOpen() {}

  @override
  void pageTurn() {}
}

/// 앱 전체가 쓰는 효과음. main.dart에서 한 번 바꿔 끼운다.
AppSounds appSounds = const SilentSounds();
