// 주인: D — ReadingSource의 진짜 구현. C의 저장소(Repositories)에서 읽는다.
//
// 가짜 구현(FakeReadingSource)과 같은 인터페이스라 화면은 바뀌지 않는다.
// 바뀌는 것은 화면 생성자의 기본값 한 줄뿐이다.
//
// 어디서 읽는지:
//   내 읽기 · 프로필 · 공개 대화 → C의 저장소 (사람이 만든 데이터)
//   시 본문 · 오늘의 시 · 전문가 해석 → 앱 번들 (콘텐츠. Firestore에 없다)
//   비교 문장 → 미리 쓴 문장만 여기서 읽는다 (폴백의 재료).
//                모델이 쓰는 쪽은 lib/writers/openrouter_comparison_writer.dart.
//
// 화면은 로그인 뒤에만 열리므로 내 id는 Repositories.userId에서 꺼낸다 (로그인 분기 ④).

import '../app/language.dart';
import '../compare/expert_parser.dart';
import '../data/fakes/fake_data.dart';
import '../data/models/expert_interpretation.dart';
import '../data/models/poem.dart';
import '../data/models/public_conversation.dart';
import '../data/models/reading.dart';
import '../data/models/user_profile.dart';
import '../data/repositories.dart';
import 'reading_source.dart';

/// 저장소 읽기 하나에 주는 시간.
///
/// 비행기 모드에서 S09를 열면 읽기가 10초가 넘게 돌다가 멈췄다 (태블릿 보고,
/// 2026-12-02). 그동안 화면에는 스피너뿐이고, 끝나도 뒤로 가는 길밖에 없었다.
/// Firestore는 네트워크가 없을 때 스스로 포기하지 않으므로 여기서 끊는다 —
/// 포기하면 화면이 「불러올 수 없음」과 **「다시 시도」**를 띄운다.
///
/// 6초는 S05가 「느려요」를 띄우는 시각과 같다 (chat_screen.dart의 slowAfter).
/// 느린 망에서 6초가 짧으면 이 값 하나만 고치면 된다.
const defaultReadTimeout = Duration(seconds: 6);

class RepositoryReadingSource implements ReadingSource {
  const RepositoryReadingSource({this.readTimeout = defaultReadTimeout});

  /// 읽기 하나가 이만큼 넘으면 [TimeoutException]을 던진다.
  /// 테스트는 짧게 줘서 기다리지 않는다.
  final Duration readTimeout;

  /// 네트워크를 타는 읽기에만 건다. 시 본문 · 전문가 해석 · 미리 쓴 문장은
  /// 앱 번들에서 읽으므로 걸지 않는다 (끊길 망이 없다).
  Future<T> _timed<T>(Future<T> read) => read.timeout(readTimeout);

  @override
  String get myUserId => Repositories.userId;

  @override
  String get todayPoemId => FakeData.todayPoemId;

  @override
  Future<List<Poem>> poems() async => FakeData.poems;

  @override
  Future<Poem> poemById(String poemId) async => FakeData.poemById(poemId);

  @override
  Future<Reading?> readingFor(String poemId) =>
      _timed(Repositories.reading.fetchReading(myUserId, poemId));

  @override
  Future<List<Reading>> myReadings() =>
      _timed(Repositories.reading.fetchMyReadings(myUserId));

  @override
  Future<UserProfile> profileById(String userId) =>
      _timed(Repositories.user.fetchProfile(userId));

  @override
  Stream<UserProfile> watchProfile(String userId) =>
      Repositories.user.watchProfile(userId);

  @override
  Future<List<PublicConversation>> conversationsFor(String poemId) =>
      _timed(Repositories.publicConversation.fetchForPoem(poemId));

  @override
  Future<PublicConversation> conversationById(String conversationId) =>
      _timed(Repositories.publicConversation.fetchById(conversationId));

  /// 에셋을 먼저 보고, 없으면 가짜 데이터로 되돌아간다 (가짜 구현과 같은 규칙).
  /// 시를 에셋으로 옮기는 중이라 두 곳이 잠시 공존한다.
  @override
  Future<List<ExpertInterpretation>> expertsFor(String poemId) async {
    final file = await loadExpertFile(poemId);
    final experts =
        file?.readings ?? FakeData.expertInterpretations[poemId] ?? const [];
    // 지금 언어로 — comparisonTextsFor와 같다. S07 화면 · 비교 문장 · 인용 검사가 모두 이걸 본다
    return isEnglish ? [for (final e in experts) e.english] : experts;
  }

  @override
  Future<List<String>> comparisonTextsFor(String poemId) async => [
        for (final text in FakeData.comparisonTexts[poemId] ?? const [])
          isEnglish ? text.en : text.ko,
      ];

  /// 대조 열람을 저장소에 알린다. 대조는 이 호출이 실패해도 보여야 하므로
  /// 예외를 먹는다 (잠금이 안 걸리는 것이 화면이 안 열리는 것보다 가볍다).
  @override
  Future<void> markComparisonOpened(String poemId) async {
    try {
      // 여기서 멈추면 S07이 열리지 않는다 — 제한 시간을 걸고, 넘으면 넘어간다
      await _timed(Repositories.reading.openComparison(myUserId, poemId));
    } catch (_) {
      // 저장 전이거나 권한이 없으면 저장소가 막는다 — 대조는 그대로 보여 준다
    }
  }

  @override
  Future<bool> hasEmpathized(String conversationId) => _timed(
      Repositories.publicConversation.hasEmpathized(conversationId, myUserId));

  /// 예외를 먹지 않는다 — 포트 설명대로 화면이 눌린 상태를 되돌려야 한다.
  /// 잠긴 시의 대화면 저장소가 ConversationsLockedException을 던진다.
  /// 쓰기도 멈출 수 있다 — 하트가 영원히 눌린 채 잠기지 않게 제한 시간을 건다.
  @override
  Future<void> setEmpathy(
    String conversationId, {
    required bool hasEmpathized,
  }) =>
      _timed(Repositories.publicConversation.setEmpathy(
        conversationId,
        myUserId,
        hasEmpathized: hasEmpathized,
      ));
}
