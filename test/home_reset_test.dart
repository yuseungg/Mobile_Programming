// 주인: B — 홈에서 대화한 시를 누르면 이어 읽기 / 초기화 (11/25 회의)
// 초기화 = 그 시의 첫 낱말 · 대화 · 근거 행 · 해석을 비우고 대조 잠금도 풀어서 처음부터 다시 읽기
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yeobaek/app/router.dart';
import 'package:yeobaek/app/strings.dart';
import 'package:yeobaek/data/fakes/fake_data.dart';
import 'package:yeobaek/data/models/chat_message.dart';
import 'package:yeobaek/data/models/public_conversation.dart';
import 'package:yeobaek/data/models/reading.dart';
import 'package:yeobaek/data/repositories.dart';
import 'package:yeobaek/features/chat/chat_screen.dart';
import 'package:yeobaek/features/home/home_screen.dart';
import 'package:yeobaek/features/reading/reading_screen.dart';

// 초기화만 [gate]가 열릴 때까지 늦춤
class _SlowReset implements ReadingRepository {
  _SlowReset(this._inner, this._gate);

  final ReadingRepository _inner;
  final Future<void> _gate;

  @override
  Future<void> resetReading(String userId, String poemId) async {
    await _gate;
    await _inner.resetReading(userId, poemId);
  }

  @override
  Future<Reading?> fetchReading(String userId, String poemId) => _inner.fetchReading(userId, poemId);

  @override
  Future<List<Reading>> fetchMyReadings(String userId) => _inner.fetchMyReadings(userId);

  @override
  Future<Map<int, int>> fetchStopCounts(String poemId) => _inner.fetchStopCounts(poemId);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  final me = FakeData.myUserId;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    Repositories.useFakes();
  });

  Widget homeApp() {
    return const MaterialApp(onGenerateRoute: AppRouter.onGenerateRoute, home: HomeScreen());
  }

  // 책장에서 그 시의 책을 누름 (노트 디자인 11/28 — 시 목록이 책장으로 바뀜)
  Future<void> tapPoem(WidgetTester tester, String title) async {
    String poemId = FakeData.poems.firstWhere((p) => p.title == title).poemId;
    Finder book = find.byKey(ValueKey('home-book-$poemId'));
    await tester.scrollUntilVisible(book, 200, scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(book); // 책 윗부분만 보여도 멈춰서, 가운데까지 끌어옴
    await tester.pumpAndSettle();
    await tester.tap(book);
    await tester.pumpAndSettle();
  }

  testWidgets('대화한 시를 누르면 이어 읽기 / 초기화를 고르고, 이어 읽기는 바로 대화로', (tester) async {
    await tester.pumpWidget(homeApp());
    await tester.pumpAndSettle();

    await tapPoem(tester, '서시');
    expect(find.widgetWithText(OutlinedButton, AppStrings.homeReset), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, AppStrings.homeContinueTitle));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(ChatScreen), findsOneWidget);
    expect(find.byType(ReadingScreen), findsNothing);
    // 내 말로 끝난 대화라 S05가 바로 이어 물음 — 가짜 에이전트 답(0.7초)까지 기다림
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('대화 안 한 시는 고르는 거 없이 바로 S04', (tester) async {
    await tester.pumpWidget(homeApp());
    await tester.pumpAndSettle();

    await tapPoem(tester, '봄은 고양이로다');
    expect(find.text(AppStrings.homeReset), findsNothing);
    expect(find.byType(ReadingScreen), findsOneWidget);
  });

  testWidgets('초기화가 오래 걸리면 진행 중 화면이 뜨고, 끝나면 S04', (tester) async {
    final gate = Completer<void>();
    Repositories.reading = _SlowReset(Repositories.reading, gate.future);
    await tester.pumpWidget(homeApp());
    await tester.pumpAndSettle();

    await tapPoem(tester, '서시');
    await tester.tap(find.widgetWithText(OutlinedButton, AppStrings.homeReset));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, AppStrings.homeReset));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text(AppStrings.homeResetting), findsOneWidget);
    expect(find.byType(ReadingScreen), findsNothing);

    gate.complete();
    await tester.pumpAndSettle();
    expect(find.byType(ReadingScreen), findsOneWidget);
    expect(find.text(AppStrings.homeResetting), findsNothing);
  });

  testWidgets('초기화하면 안내 뒤 대화 · 해석을 지우고 S04에서 첫 낱말부터', (tester) async {
    await tester.pumpWidget(homeApp());
    await tester.pumpAndSettle();

    await tapPoem(tester, '서시');
    await tester.tap(find.widgetWithText(OutlinedButton, AppStrings.homeReset));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.homeResetMessage), findsOneWidget);

    await tester.tap(find.widgetWithText(TextButton, AppStrings.homeReset));
    await tester.pumpAndSettle();
    expect(find.byType(ReadingScreen), findsOneWidget);

    Reading after = (await Repositories.reading.fetchReading(me, 'seosi'))!;
    expect(after.firstWord, '');
    expect(after.conversation, isEmpty);
    expect(after.interpretation, '');
    expect(after.hasOpenedComparison, false);
    expect(after.isSaved, true); // 저장 · 뱃지는 그대로라 S07 · S08은 열린 채

    // 대화가 비었으니 첫 낱말 칸이 다시 열림
    await tester.scrollUntilVisible(find.byType(TextField), 200, scrollable: find.byType(Scrollable).first);
    TextField field = tester.widget(find.byType(TextField));
    expect(field.readOnly, false);
  });

  testWidgets('초기화 안내에서 취소하면 아무것도 안 지움', (tester) async {
    await tester.pumpWidget(homeApp());
    await tester.pumpAndSettle();

    await tapPoem(tester, '서시');
    await tester.tap(find.widgetWithText(OutlinedButton, AppStrings.homeReset));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.homeResetCancel));
    await tester.pumpAndSettle();

    expect(find.byType(ReadingScreen), findsNothing);
    Reading after = (await Repositories.reading.fetchReading(me, 'seosi'))!;
    expect(after.firstWord, '부끄러움');
    expect(after.conversation, isNotEmpty);
  });

  test('초기화하면 대조 잠금이 풀려서 새 해석을 저장하고, 공개 대화도 새 것으로 바뀜', () async {
    const poemId = 'theroadnottaken';
    await Repositories.reading.setMarkedLine(me, poemId, 3, isMarked: true);
    Reading marked = (await Repositories.reading.fetchReading(me, poemId))!;
    await Repositories.reading.saveInterpretation(
      me,
      marked.copyWith(firstWord: '길', interpretation: '옛 해석', isPublic: true, evidenceLines: const [3]),
      summary: (ko: '옛 요약', en: 'Old summary'),
    );
    await Repositories.reading.openComparison(me, poemId);
    await Repositories.reading.setMarkedLine(me, poemId, 5, isMarked: true);
    final before = await Repositories.reading.fetchStopCounts(poemId);

    await Repositories.reading.resetReading(me, poemId);
    Reading reset = (await Repositories.reading.fetchReading(me, poemId))!;
    expect(reset.interpretation, '');
    expect(reset.evidenceLines, isEmpty);
    expect(reset.markedLines, isEmpty); // 밑줄도 지움
    final after = await Repositories.reading.fetchStopCounts(poemId);
    expect(after[3] ?? 0, before[3]! - 1); // 집계도 같이 줄어듦
    expect(after[5] ?? 0, before[5]! - 1);
    expect(reset.isPublic, true); // 초기화로는 공개가 안 바뀜 (끄는 건 S06에서)

    // 빈 해석으로는 대조를 열어도 안 잠김 (잠기면 새 해석을 못 씀)
    await Repositories.reading.openComparison(me, poemId);
    expect((await Repositories.reading.fetchReading(me, poemId))!.hasOpenedComparison, false);

    await Repositories.reading.saveInterpretation(
      me,
      reset.copyWith(firstWord: '숲', interpretation: '새 해석', isPublic: true),
      summary: (ko: '새 요약', en: 'New summary'),
    );
    List<PublicConversation> list = await Repositories.publicConversation.fetchForPoem(poemId);
    PublicConversation mine = list.firstWhere((c) => c.userId == me);
    expect(mine.interpretation, '새 해석');
    expect(mine.summaryKo, '새 요약');
    expect(mine.summaryEn, 'New summary');
    expect(mine.firstWord, '숲');
    expect(list.where((c) => c.userId == me).length, 1); // 시마다 하나 그대로
  });

  testWidgets('초기화하고 첫 낱말 안 쓰고 나왔다가 다시 누르면 고르는 거 없이 S04로', (tester) async {
    await tester.pumpWidget(homeApp());
    await tester.pumpAndSettle();

    await tapPoem(tester, '서시');
    await tester.tap(find.widgetWithText(OutlinedButton, AppStrings.homeReset));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, AppStrings.homeReset));
    await tester.pumpAndSettle();
    expect(find.byType(ReadingScreen), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tapPoem(tester, '서시');

    // 이어 읽기가 뜨면 빈 대화로 S05가 열림
    expect(find.text(AppStrings.homeReset), findsNothing);
    expect(find.byType(ReadingScreen), findsOneWidget);
  });

  test('초기화하고 해석은 같은데 첫 낱말 · 근거 행만 바꿔 저장해도 공개 대화가 바뀜', () async {
    const poemId = 'theroadnottaken';
    Reading first = (await Repositories.reading.fetchReading(me, poemId)) ?? const Reading(poemId: poemId);
    await Repositories.reading.saveInterpretation(
      me,
      first.copyWith(firstWord: '길', interpretation: '같은 해석', isPublic: true, evidenceLines: const [3]),
      summary: (ko: '옛 요약', en: 'Old summary'),
    );
    await Repositories.reading.resetReading(me, poemId);

    Reading reset = (await Repositories.reading.fetchReading(me, poemId))!;
    await Repositories.reading.saveInterpretation(
      me,
      reset.copyWith(firstWord: '숲', interpretation: '같은 해석', isPublic: true, evidenceLines: const [5]),
      summary: (ko: '새 요약', en: 'New summary'),
    );
    List<PublicConversation> list = await Repositories.publicConversation.fetchForPoem(poemId);
    PublicConversation mine = list.firstWhere((c) => c.userId == me);
    expect(mine.firstWord, '숲');
    expect(mine.evidenceLines, [5]);
    expect(mine.summaryKo, '새 요약');
    expect(mine.summaryEn, 'New summary');
  });
  test('초기화하고 해석 · 첫 낱말 · 근거 행이 같아도 대화가 바뀌면 공개 대화의 대화 기록이 바뀜', () async {
    const poemId = 'theroadnottaken';
    Reading first = (await Repositories.reading.fetchReading(me, poemId)) ?? const Reading(poemId: poemId);
    await Repositories.reading.saveInterpretation(
      me,
      first.copyWith(
        firstWord: '길',
        interpretation: '같은 해석',
        isPublic: true,
        evidenceLines: const [3],
        conversation: const [ChatMessage(role: ChatRole.user, text: '옛 대화')],
      ),
      summary: (ko: '옛 요약', en: 'Old summary'),
    );
    await Repositories.reading.resetReading(me, poemId);

    Reading reset = (await Repositories.reading.fetchReading(me, poemId))!;
    await Repositories.reading.saveInterpretation(
      me,
      reset.copyWith(
        firstWord: '길',
        interpretation: '같은 해석',
        isPublic: true,
        evidenceLines: const [3],
        conversation: const [ChatMessage(role: ChatRole.user, text: '새 대화')],
      ),
      summary: (ko: '새 요약', en: 'New summary'),
    );
    List<PublicConversation> list = await Repositories.publicConversation.fetchForPoem(poemId);
    PublicConversation mine = list.firstWhere((c) => c.userId == me);
    expect(mine.conversation.single.text, '새 대화'); // S09 「4. 대화 기록」에 옛 대화가 남지 않는다
    expect(mine.summaryKo, '새 요약');
  });
}
