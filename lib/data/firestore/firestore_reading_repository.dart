// 주인: C — 진짜 읽기 저장소
// Firestore: users/{userId}/readings/{poemId} · lineStops/{poemId}
//            저장할 때는 users/{userId}(뱃지) · publicConversations도 함께 쓴다
//
// 규칙(잠금 · 공개 유지 · 공개 대화 생성 조건)은 가짜 구현과 똑같다.
// 보안 규칙(firestore.rules)도 같은 조건을 서버에서 다시 막는다.

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/reading.dart';
import '../repositories/public_conversation_repository.dart';
import '../repositories/reading_repository.dart';
import 'converters.dart';

class FirestoreReadingRepository implements ReadingRepository {
  FirestoreReadingRepository({FirebaseFirestore? db})
      : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>> _user(String userId) =>
      _db.collection('users').doc(userId);

  CollectionReference<Map<String, dynamic>> _readings(String userId) =>
      _user(userId).collection('readings');

  DocumentReference<Map<String, dynamic>> _reading(
          String userId, String poemId) =>
      _readings(userId).doc(poemId);

  DocumentReference<Map<String, dynamic>> _lineStops(String poemId) =>
      _db.collection('lineStops').doc(poemId);

  DocumentReference<Map<String, dynamic>> _conversation(String id) =>
      _db.collection('publicConversations').doc(id);

  static Reading? _readingOf(
    String poemId,
    DocumentSnapshot<Map<String, dynamic>> snap,
  ) {
    final data = snap.data();
    return data == null ? null : readingFromDoc(poemId, data);
  }

  /// 대조를 연 뒤에는 해석을 바꿀 수 없다.
  static void _checkLock(Reading? saved, Reading reading) {
    if (saved != null &&
        saved.hasOpenedComparison &&
        saved.interpretation != reading.interpretation) {
      throw InterpretationLockedException(reading.poemId);
    }
  }

  @override
  Future<Reading?> fetchReading(String userId, String poemId) async =>
      _readingOf(poemId, await _reading(userId, poemId).get());

  @override
  Future<List<Reading>> fetchMyReadings(String userId) async {
    final snap = await _readings(userId).get();
    return snap.docs.map((d) => readingFromDoc(d.id, d.data())).toList();
  }

  @override
  Future<void> saveProgress(String userId, Reading reading) {
    final ref = _reading(userId, reading.poemId);
    return _db.runTransaction((tx) async {
      final saved = _readingOf(reading.poemId, await tx.get(ref));
      _checkLock(saved, reading);
      tx.set(
        ref,
        readingToDoc(reading.copyWith(
          isSaved: saved?.isSaved ?? false,
          hasOpenedComparison: saved?.hasOpenedComparison ?? false,
          // 공개는 S06 저장에서만 바뀜 — 중간 저장은 있던 값 그대로
          isPublic: saved?.isPublic ?? reading.isPublic,
        )),
      );
    });
  }

  @override
  Future<String?> saveInterpretation(
    String userId,
    Reading reading, {
    required ({String ko, String en})? summary,
  }) async {
    final readingRef = _reading(userId, reading.poemId);
    final userRef = _user(userId);
    final conversationId = publicConversationIdOf(userId, reading.poemId);
    final conversationRef = _conversation(conversationId);

    // 공개를 끄면 내 공개 대화랑 거기 달린 공감도 같이 지움 (12/08)
    // 트랜잭션 안에선 목록을 못 읽어서 공감 목록은 먼저 읽어 둠
    // ponytail: 이 사이에 누가 공감하면 그 하나는 남음. 다시 공개하면 그 사람 하트만 켜진 채 0 — 드물어서 둠
    List<DocumentReference<Map<String, dynamic>>> empathyRefs = [];
    if (!reading.isPublic) {
      final mine = await conversationRef.get();
      if (mine.exists) {
        final empathies = await conversationRef.collection('empathies').get();
        empathyRefs = empathies.docs.map((d) => d.reference).toList();
      }
    }

    return _db.runTransaction((tx) async {
      // 트랜잭션에서는 읽기를 모두 쓰기보다 먼저 한다
      final before = _readingOf(reading.poemId, await tx.get(readingRef));
      final userSnap = await tx.get(userRef);
      final conversationSnap = await tx.get(conversationRef);
      if (!userSnap.exists) throw StateError('no profile: $userId');

      _checkLock(before, reading);
      final saved = reading.copyWith(
        isSaved: true,
        hasOpenedComparison: before?.hasOpenedComparison ?? false,
        isPublic: reading.isPublic,
      );
      final removesConversation = !saved.isPublic && conversationSnap.exists;
      final createsConversation = saved.isPublic &&
          !conversationSnap.exists &&
          saved.interpretation.trim().isNotEmpty;
      // 처음부터 다시 해서 해석 · 첫 낱말 · 근거 행 · 대화 중 하나라도 바뀌었으면 있던 공개 대화를 새 것으로 바꿈
      // (공개 대화에 대화 전체가 담기므로 대화가 바뀐 것도 바뀐 것이다 — 안 그러면 S09에 옛 대화가 남는다)
      final old = conversationSnap.data();
      final replacesConversation = saved.isPublic &&
          conversationSnap.exists &&
          saved.interpretation.trim().isNotEmpty &&
          (old?['interpretation'] != saved.interpretation ||
              old?['firstWord'] != saved.firstWord ||
              (old?['evidenceLines'] as List? ?? const []).join(',') != saved.evidenceLines.join(',') ||
              _transcriptOf(old?['conversation']) !=
                  _transcriptOf(saved.conversation.map(chatMessageToMap).toList()));
      if ((createsConversation || replacesConversation) && !isCompleteSummary(summary)) {
        throw ArgumentError.value(summary, 'summary', '공개 저장에는 한/영 요약이 모두 필요함');
      }

      tx.set(readingRef, readingToDoc(saved));

      final badgeIds = List<String>.from(
          userSnap.data()?['badgeIds'] as List? ?? const <String>[]);
      if (!badgeIds.contains(saved.poemId)) {
        tx.update(userRef, {
          'badgeIds': FieldValue.arrayUnion([saved.poemId]),
        });
      }

      if (removesConversation) {
        for (final ref in empathyRefs) {
          tx.delete(ref);
        }
        tx.delete(conversationRef);
      }

      if (replacesConversation) {
        tx.update(conversationRef, {
          'firstWord': saved.firstWord,
          'summaryKo': summary!.ko.trim(),
          'summaryEn': summary.en.trim(),
          'interpretation': saved.interpretation,
          'evidenceLines': saved.evidenceLines,
          'conversation': saved.conversation.map(chatMessageToMap).toList(),
        });
      }
      if (!createsConversation) return null;
      tx.set(conversationRef, {
        'userId': userId,
        'poemId': saved.poemId,
        'firstWord': saved.firstWord,
        'summaryKo': summary!.ko.trim(),
        'summaryEn': summary.en.trim(),
        'interpretation': saved.interpretation,
        'empathyCount': 0,
        'evidenceLines': saved.evidenceLines,
        // 대화 전체를 공개 문서로 복사한다 (S09 「4. 대화 기록」)
        'conversation': saved.conversation.map(chatMessageToMap).toList(),
        'createdAt': FieldValue.serverTimestamp(),
      });
      return conversationId;
    });
  }

  @override
  Future<void> openComparison(String userId, String poemId) {
    final ref = _reading(userId, poemId);
    return _db.runTransaction((tx) async {
      final saved = _readingOf(poemId, await tx.get(ref));
      if (saved == null || !saved.isSaved || saved.hasOpenedComparison) return;
      if (saved.interpretation.trim().isEmpty) return;
      tx.update(ref, {'hasOpenedComparison': true});
    });
  }

  @override
  Future<void> resetReading(String userId, String poemId) async {
    final ref = _reading(userId, poemId);
    final marked = _readingOf(poemId, await ref.get())?.markedLines ?? const <int>[];
    for (final lineNo in marked) {
      await setMarkedLine(userId, poemId, lineNo, isMarked: false);
    }
    return _db.runTransaction((tx) async {
      final saved = _readingOf(poemId, await tx.get(ref)) ?? Reading(poemId: poemId);
      // 보안 규칙 isFreshStart — 넷 다 비워야 대조 잠금이 풀림
      tx.set(
        ref,
        readingToDoc(saved.copyWith(
          firstWord: '',
          conversation: const [],
          evidenceLines: const [],
          interpretation: '',
          hasOpenedComparison: false,
        )),
      );
    });
  }

  @override
  Future<void> setMarkedLine(
    String userId,
    String poemId,
    int lineNo, {
    required bool isMarked,
  }) {
    final readingRef = _reading(userId, poemId);
    return _db.runTransaction((tx) async {
      final reading = _readingOf(poemId, await tx.get(readingRef)) ??
          Reading(poemId: poemId);
      if (reading.markedLines.contains(lineNo) == isMarked) return;

      final markedLines = isMarked
          ? ([...reading.markedLines, lineNo]..sort())
          : reading.markedLines.where((n) => n != lineNo).toList();
      tx.set(readingRef, readingToDoc(reading.copyWith(markedLines: markedLines)));
      tx.set(
        _lineStops(poemId),
        {
          'counts': {'$lineNo': FieldValue.increment(isMarked ? 1 : -1)},
        },
        SetOptions(merge: true),
      );
    });
  }

  @override
  Future<Map<int, int>> fetchStopCounts(String poemId) async =>
      stopCountsFromDoc((await _lineStops(poemId).get()).data());

  @override
  Future<void> clearConversations(String userId) async {
    // 서버에서만 읽는다 — 기기 캐시로 읽으면 오프라인에서도 지우기가 대기열에 쌓이고,
    // commit은 연결될 때까지 끝나지 않아 S11 버튼이 아무 안내 없이 회색으로 멈춰 있었다.
    // 오프라인이면 여기서 바로 던져 「지우지 못했어요」가 뜬다 (태블릿 12/04).
    final snap = await _readings(userId).get(const GetOptions(source: Source.server));
    final batch = _db.batch();
    for (final doc in snap.docs) {
      batch.update(doc.reference, {'conversation': <Object>[]});
    }
    await batch.commit();
  }
}

/// 대화를 견줄 수 있는 글 하나로 — Firestore가 돌려준 목록과 새로 만든 목록을 같은 기준으로
String _transcriptOf(Object? conversation) => conversation is List
    ? conversation
        .whereType<Map>()
        .map((message) => '${message['role']}:${message['text']}')
        .join('\n')
    : '';
