// 주인: C — 가짜 읽기 저장소.

import '../models/chat_message.dart';
import '../models/public_conversation.dart';
import '../models/reading.dart';
import '../repositories/public_conversation_repository.dart';
import '../repositories/reading_repository.dart';
import 'fake_store.dart';

class FakeReadingRepository implements ReadingRepository {
  FakeReadingRepository(this._store);

  final FakeStore _store;

  Map<String, Reading> _of(String userId) => _store.readingsOf(userId);

  /// 대조를 연 뒤에는 해석을 바꿀 수 없다.
  void _checkLock(String userId, Reading reading) {
    final saved = _of(userId)[reading.poemId];
    if (saved != null &&
        saved.hasOpenedComparison &&
        saved.interpretation != reading.interpretation) {
      throw InterpretationLockedException(reading.poemId);
    }
  }

  @override
  Future<Reading?> fetchReading(String userId, String poemId) async =>
      _of(userId)[poemId];

  @override
  Future<List<Reading>> fetchMyReadings(String userId) async =>
      _of(userId).values.toList();

  @override
  Future<void> saveProgress(String userId, Reading reading) async {
    _checkLock(userId, reading);
    final saved = _of(userId)[reading.poemId];
    _of(userId)[reading.poemId] = reading.copyWith(
      isSaved: saved?.isSaved ?? false,
      hasOpenedComparison: saved?.hasOpenedComparison ?? false,
      isPublic: saved?.isPublic ?? reading.isPublic, // 공개는 S06 저장에서만 바뀜
    );
  }

  @override
  Future<String?> saveInterpretation(
    String userId,
    Reading reading, {
    required ({String ko, String en})? summary,
  }) async {
    _checkLock(userId, reading);
    final before = _of(userId)[reading.poemId];
    final profile = _store.profiles[userId];
    if (profile == null) throw StateError('no profile: $userId');

    final saved = reading.copyWith(
      isSaved: true,
      hasOpenedComparison: before?.hasOpenedComparison ?? false,
      isPublic: reading.isPublic, // 공개를 끄고 저장하면 공개 대화를 내림 (12/08)
    );
    // 공개 대화 id는 사용자 · 시마다 하나로 고정 — 있으면 다시 만들지 않는다
    final conversationId = publicConversationIdOf(userId, saved.poemId);
    final existing = _store.conversations[conversationId];
    final removesConversation = !saved.isPublic && existing != null;
    final createsConversation = saved.isPublic &&
        existing == null &&
        saved.interpretation.trim().isNotEmpty;
    // 처음부터 다시 해서 해석 · 첫 낱말 · 근거 행 · 대화 중 하나라도 바뀌었으면 있던 공개 대화를 새 것으로 바꿈
    // (해석만 보면 같은 해석에 첫 낱말만 바꿔 저장했을 때 S09에 옛 낱말이 남음.
    //  공개 대화에 대화 전체가 담기므로 대화가 바뀐 것도 바뀐 것이다)
    final replacesConversation = saved.isPublic &&
        existing != null &&
        saved.interpretation.trim().isNotEmpty &&
        (existing.interpretation != saved.interpretation ||
            existing.firstWord != saved.firstWord ||
            existing.evidenceLines.join(',') != saved.evidenceLines.join(',') ||
            _transcriptOf(existing.conversation) != _transcriptOf(saved.conversation));
    if ((createsConversation || replacesConversation) && !isCompleteSummary(summary)) {
      throw ArgumentError.value(summary, 'summary', '공개 저장에는 한/영 요약이 모두 필요함');
    }

    // 여기서부터 Firestore에서는 한 트랜잭션
    _of(userId)[reading.poemId] = saved;

    if (!profile.badgeIds.contains(reading.poemId)) {
      _store.putProfile(
        profile.copyWith(badgeIds: [...profile.badgeIds, reading.poemId]),
      );
    }

    if (removesConversation) {
      // 달린 공감도 같이 — 다시 공개하면 공감 0에서 시작
      _store.conversations.remove(conversationId);
      _store.empathies.remove(conversationId);
    }

    if (replacesConversation) {
      _store.conversations[conversationId] = PublicConversation(
        conversationId: conversationId,
        userId: userId,
        poemId: saved.poemId,
        firstWord: saved.firstWord,
        summaryKo: summary!.ko.trim(),
        summaryEn: summary.en.trim(),
        interpretation: saved.interpretation,
        empathyCount: existing.empathyCount, // 공감 수 · 만든 때는 그대로
        evidenceLines: List<int>.unmodifiable(saved.evidenceLines),
        conversation: List.unmodifiable(saved.conversation),
        createdAt: existing.createdAt,
      );
    }
    if (!createsConversation) return null;
    _store.conversations[conversationId] = PublicConversation(
      conversationId: conversationId,
      userId: userId,
      poemId: saved.poemId,
      firstWord: saved.firstWord,
      summaryKo: summary!.ko.trim(),
      summaryEn: summary.en.trim(),
      interpretation: saved.interpretation,
      empathyCount: 0,
      evidenceLines: List<int>.unmodifiable(saved.evidenceLines),
      conversation: List.unmodifiable(saved.conversation), // S09 「4. 대화 기록」
      createdAt: _store.now(),
    );
    return conversationId;
  }

  @override
  Future<void> openComparison(String userId, String poemId) async {
    final saved = _of(userId)[poemId];
    if (saved == null || !saved.isSaved) return;
    // 처음부터 다시 해서 해석이 비었으면 잠그지 않음 (빈 해석으로 잠기면 새 해석을 못 씀)
    if (saved.interpretation.trim().isEmpty) return;
    _of(userId)[poemId] = saved.copyWith(hasOpenedComparison: true);
  }

  @override
  Future<void> resetReading(String userId, String poemId) async {
    for (final lineNo in _of(userId)[poemId]?.markedLines ?? const <int>[]) {
      await setMarkedLine(userId, poemId, lineNo, isMarked: false);
    }
    final saved = _of(userId)[poemId] ?? Reading(poemId: poemId);
    _of(userId)[poemId] = saved.copyWith(
      firstWord: '',
      conversation: const [],
      evidenceLines: const [],
      interpretation: '',
      hasOpenedComparison: false,
    );
  }

  @override
  Future<void> setMarkedLine(
    String userId,
    String poemId,
    int lineNo, {
    required bool isMarked,
  }) async {
    final reading = _of(userId)[poemId] ?? Reading(poemId: poemId);
    final wasMarked = reading.markedLines.contains(lineNo);
    if (wasMarked == isMarked) return;

    final markedLines = isMarked
        ? ([...reading.markedLines, lineNo]..sort())
        : reading.markedLines.where((n) => n != lineNo).toList();
    _of(userId)[poemId] = reading.copyWith(markedLines: markedLines);

    final counts = _store.stopCounts.putIfAbsent(poemId, () => {});
    final next = (counts[lineNo] ?? 0) + (isMarked ? 1 : -1);
    if (next > 0) {
      counts[lineNo] = next;
    } else {
      counts.remove(lineNo);
    }
  }

  @override
  Future<Map<int, int>> fetchStopCounts(String poemId) async =>
      Map<int, int>.of(_store.stopCounts[poemId] ?? const {});

  @override
  Future<void> clearConversations(String userId) async {
    final readings = _of(userId);
    for (final poemId in readings.keys.toList()) {
      readings[poemId] = readings[poemId]!.copyWith(conversation: const []);
    }
  }
}

/// 대화를 견줄 수 있는 글 하나로
String _transcriptOf(List<ChatMessage> conversation) => conversation
    .map((message) => '${message.role.name}:${message.text}')
    .join('|');
