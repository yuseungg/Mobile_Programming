// 주인: D — 어댑터가 C의 저장소에서 읽는지 (가짜 저장소 위에서)
//
// 화면은 ReadingSource만 보므로, 여기서 증명해야 할 것은 하나다:
// 같은 인터페이스가 FakeData 직접 읽기 대신 Repositories를 거쳐도 같은 답을 준다.

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:yeobaek/app/language.dart';
import 'package:yeobaek/data/fakes/fake_data.dart';
import 'package:yeobaek/data/models/public_conversation.dart';
import 'package:yeobaek/data/repositories.dart';
import 'package:yeobaek/ports/fake_reading_source.dart';
import 'package:yeobaek/ports/reading_source.dart';
import 'package:yeobaek/ports/repository_reading_source.dart';

/// 영원히 끝나지 않는 저장소. 비행기 모드의 Firestore를 흉내 낸다 —
/// 네트워크가 없으면 스스로 포기하지 않는다.
class _HangingConversations implements PublicConversationRepository {
  @override
  Future<List<PublicConversation>> fetchForPoem(String poemId) =>
      Completer<List<PublicConversation>>().future;

  @override
  Future<PublicConversation> fetchById(String conversationId) =>
      Completer<PublicConversation>().future;

  @override
  Future<bool> hasEmpathized(String conversationId, String userId) =>
      Completer<bool>().future;

  @override
  Future<void> setEmpathy(
    String conversationId,
    String userId, {
    required bool hasEmpathized,
  }) =>
      Completer<void>().future;
}

void main() {
  const source = RepositoryReadingSource();

  group('로그인한 뒤', () {
    setUp(() => Repositories.useFakes(signedInUserId: FakeData.myUserId));

    test('내 사용자 id는 계정 저장소에서 온다', () {
      expect(source.myUserId, FakeData.myUserId);
    });

    test('내 읽기를 읽기 저장소에서 가져온다', () async {
      final mine = await source.readingFor(FakeData.todayPoemId);
      expect(mine, isNotNull);
      expect(mine!.poemId, FakeData.todayPoemId);
    });

    test('프로필을 프로필 저장소에서 가져온다', () async {
      final profile = await source.profileById(FakeData.myUserId);
      expect(profile.userId, FakeData.myUserId);
      expect(profile.nickname, isNotEmpty);
    });

    test('공개 대화를 공개 대화 저장소에서 가져온다', () async {
      final list = await source.conversationsFor(FakeData.todayPoemId);
      expect(list, isNotEmpty);
      expect(list.every((c) => c.poemId == FakeData.todayPoemId), isTrue);
      final one = await source.conversationById(list.first.conversationId);
      expect(one.conversationId, list.first.conversationId);
    });

    test('가짜 구현과 같은 답을 준다 — 화면이 구별할 수 없다', () async {
      const fake = FakeReadingSource();
      expect(source.todayPoemId, fake.todayPoemId);
      expect((await source.poems()).length, (await fake.poems()).length);
      expect(
        (await source.expertsFor('seosi')).length,
        (await fake.expertsFor('seosi')).length,
      );
      expect(
        (await source.conversationsFor(FakeData.todayPoemId)).length,
        (await fake.conversationsFor(FakeData.todayPoemId)).length,
      );
    });
  });

  group('내 id는 로그인한 사람 것 (로그인 분기 ④ — C)', () {
    setUp(() => Repositories.useFakes());

    test('로그인한 사람의 id를 쓴다', () {
      expect(source.myUserId, FakeData.myUserId);
    });

    test('로그인 안 했으면 가짜 id로 대신하지 않고 막힌다', () {
      Repositories.useFakes(signedOut: true);
      expect(() => source.myUserId, throwsStateError);
    });

    test('그 id로 내 읽기를 찾는다', () async {
      expect(await source.readingFor(FakeData.todayPoemId), isNotNull);
    });

    test('시 본문과 전문가 해석도 읽힌다 (번들 콘텐츠)', () async {
      expect(await source.poems(), isNotEmpty);
      expect(await source.expertsFor('seosi'), isNotEmpty);
    });
  });

  group('전문가 해석 언어 (KR / EN)', () {
    setUp(() => Repositories.useFakes(signedInUserId: FakeData.myUserId));
    tearDown(() => appLanguage.value = AppLanguage.ko);

    // 전에는 EN으로 바꿔도 S07 전문가 해석이 한국어로만 나왔다 (태블릿 12/04)
    test('EN이면 영어판, KR이면 한국어', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      appLanguage.value = AppLanguage.ko;
      final ko = await source.expertsFor('theroadnottaken');
      appLanguage.value = AppLanguage.en;
      final en = await source.expertsFor('theroadnottaken');

      expect(ko.first.label, '전문가 해석 A');
      expect(en.first.label, 'Expert reading A');
      expect(en.first.stance, ko.first.english.stance);
      expect(en.first.claims.first.point, isNot(ko.first.claims.first.point));
      // 근거 행은 언어와 상관없다 — 관계 계산이 그대로
      expect(en.first.claims.first.lines, ko.first.claims.first.lines);
    });
  });

  group('대조 열람 알림', () {
    setUp(() => Repositories.useFakes(signedInUserId: FakeData.myUserId));

    test('저장한 시는 대조를 열면 해석이 잠긴다', () async {
      const poemId = 'seosi';
      expect((await source.readingFor(poemId))!.hasOpenedComparison, isFalse);

      await source.markComparisonOpened(poemId);

      expect((await source.readingFor(poemId))!.hasOpenedComparison, isTrue);
    });

    test('저장하지 않은 시에 불러도 던지지 않는다 — 대조는 보여야 한다', () async {
      await expectLater(source.markComparisonOpened('jindallae'), completes);
    });
  });

  test('ReadingSource를 구현한다', () {
    expect(source, isA<ReadingSource>());
  });

  // 비행기 모드에서 S09를 열면 읽기가 10초가 넘게 돌다가 멈췄다 (태블릿 보고,
  // 2026-12-02). 화면이 「불러올 수 없음」과 「다시 시도」를 띄우려면 읽기가
  // 끝나야 한다 — Firestore가 스스로 포기하지 않으므로 포트에서 끊는다.
  group('읽기가 멈출 때 (비행기 모드)', () {
    setUp(() {
      Repositories.useFakes(signedInUserId: FakeData.myUserId);
      Repositories.publicConversation = _HangingConversations();
    });

    const quick =
        RepositoryReadingSource(readTimeout: Duration(milliseconds: 20));

    test('대화 하나 — 제한 시간이 끊는다', () {
      expect(quick.conversationById('c1'), throwsA(isA<TimeoutException>()));
    });

    test('목록 — 제한 시간이 끊는다', () {
      expect(quick.conversationsFor('seosi'), throwsA(isA<TimeoutException>()));
    });

    test('공감 쓰기 — 하트가 눌린 채 잠기지 않는다', () {
      expect(
        quick.setEmpathy('c1', hasEmpathized: true),
        throwsA(isA<TimeoutException>()),
      );
    });

    test('기본값은 6초다 — 화면이 쓰는 값', () {
      expect(defaultReadTimeout, const Duration(seconds: 6));
      expect(const RepositoryReadingSource().readTimeout, defaultReadTimeout);
    });
  });
}
