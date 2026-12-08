// 주인: C — 내 읽기 기록 · 멈춤 집계 (F2 F4)
// Firestore: users/{userId}/readings/{poemId} · lineStops/{poemId}
//            저장할 때는 users/{userId}(뱃지) · publicConversations도 함께 쓴다
// 사용: B(S03 S04 S06), A(S05 대화 이어 쓰기), D(S07 대조 열람)
//
// 행 번호는 모두 1부터.

import '../models/reading.dart';

/// 대조를 연 뒤에 해석을 고치려 할 때 던진다 (F4 "대조를 연 뒤에는 수정 불가").
class InterpretationLockedException implements Exception {
  const InterpretationLockedException(this.poemId);
  final String poemId;

  @override
  String toString() => 'InterpretationLockedException($poemId)';
}

/// 공개 대화를 만들 수 있는 요약인가 — 한국어 · 영어 둘 다 비어 있지 않아야 한다.
/// 저장소 구현(Firestore · 가짜)이 같은 기준으로 판정하도록 한 곳에 둔다.
bool isCompleteSummary(({String ko, String en})? summary) =>
    summary != null &&
    summary.ko.trim().isNotEmpty &&
    summary.en.trim().isNotEmpty;

abstract interface class ReadingRepository {
  /// 아직 읽은 적 없는 시면 null.
  Future<Reading?> fetchReading(String userId, String poemId);

  /// S03 "내가 읽은 시".
  Future<List<Reading>> fetchMyReadings(String userId);

  /// 이어 읽기용 중간 저장 (첫 낱말 · 대화 · 근거 행 등). isSaved는 바꾸지 않는다.
  /// 이미 공개로 저장한 읽기면 isPublic도 true로 남는다 (공개는 되돌릴 수 없다).
  /// 대조를 연 뒤에 해석이 바뀌어 있으면 [InterpretationLockedException].
  Future<void> saveProgress(String userId, Reading reading);

  /// S06 최종 저장 — 유일한 잠금 해제 지점. 아래 셋이 **한 트랜잭션**으로 일어난다.
  ///  1. 읽기의 isSaved를 true로
  ///  2. 그 시의 뱃지가 없으면 지급 (시마다 한 번)
  ///  3. reading.isPublic이고 해석이 비어 있지 않고, 이 시의 공개 대화가 아직 없으면 만든다.
  ///     id는 [publicConversationIdOf] (`{userId}_{poemId}`)로 고정 — 시마다 하나뿐이다.
  ///     [summary]는 D의 요약 생성기가 만든 한국어(ko) · 영어(en) 두 벌.
  ///     공개 대화의 summaryKo · summaryEn에 그대로 담긴다.
  ///     이미 있는데 해석이 바뀌었으면 (처음부터 다시 한 뒤) 첫 낱말 · 요약 두 벌 · 해석 · 근거 행 ·
  ///     대화를 새 것으로 바꾼다. 공감 수 · 만든 때는 그대로.
  ///
  /// [summary]는 반드시 넘긴다. 비공개 저장이면 null. 공개 대화를 새로 만들어야 하는데
  /// summary가 null이거나 한쪽이라도 비어 있으면 아무것도 쓰지 않고 [ArgumentError]를 던진다.
  ///
  /// 공개는 되돌릴 수 없다 (기획서에 공개 취소 기능 없음). 한 번 공개로 저장한 읽기는
  /// isPublic=false로 다시 저장해도 isPublic이 true로 남고, 공개 대화도 그대로 남는다.
  /// → S06은 공개로 저장한 뒤에는 공개 토글을 **켜진 상태로 비활성화**해서 보여준다.
  /// 만든 공개 대화의 conversationId를 돌려준다. 만들지 않았으면(바꾼 것 포함) null.
  /// 대조를 연 뒤에 해석이 바뀌어 있으면 [InterpretationLockedException].
  Future<String?> saveInterpretation(
    String userId,
    Reading reading, {
    required ({String ko, String en})? summary,
  });

  /// S07을 처음 열 때. hasOpenedComparison을 true로 만든다. 저장 전이면 아무 일도 하지 않는다.
  /// 처음부터 다시 해서 해석이 비어 있을 때도 안 한다 (빈 해석으로 잠기면 새 해석을 못 씀).
  Future<void> openComparison(String userId, String poemId);

  /// S03 「초기화」 (B, 11/25 결정). 그 시를 처음부터 다시 읽게 한다.
  /// 첫 낱말 · 대화 · 근거 행 · 해석 · 멈춘 행을 비우고 대조 열람도 풀어서 새 해석을 저장할 수 있게 한다.
  /// 멈춘 행은 [setMarkedLine]으로 한 줄씩 풀어 lineStops 집계도 같이 줄인다 (보안 규칙이 한 번에 한 줄).
  /// 밑줄부터 푼다 — 중간에 실패해도 대화가 남아 있어 다시 초기화할 수 있게.
  /// 저장 여부 · 공개 여부 · 뱃지는 그대로 (되돌릴 수 없다).
  /// 공개 대화는 여기서 안 건드리고, 새 해석을 공개 저장할 때 바뀐다 ([saveInterpretation]).
  Future<void> resetReading(String userId, String poemId);

  /// S04 멈춘 행 표시를 켜고 끈다. 내 markedLines와 lineStops 집계를 한 번에 바꾼다.
  Future<void> setMarkedLine(
    String userId,
    String poemId,
    int lineNo, {
    required bool isMarked,
  });

  /// 행 번호 → 그 행에서 멈춘 사람 수(stopCount).
  Future<Map<int, int>> fetchStopCounts(String poemId);

  /// S11 기록 지우기. 모든 읽기의 대화(conversation)만 비운다.
  /// 저장한 해석 · 뱃지 · 누적일수 · 공개한 대화는 그대로 둔다.
  Future<void> clearConversations(String userId);
}
