import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
// C: S01을 지나가는 도우미 — 다른 PR이 import 묶음 끝에 붙여도 겹치지 않게 위쪽에 둔다
import 'support/sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yeobaek/features/intro/intro_screen.dart';
import 'package:yeobaek/app/router.dart';
import 'package:yeobaek/app/strings.dart';
import 'package:yeobaek/app/theme.dart';
import 'package:yeobaek/data/fakes/fake_data.dart';
import 'package:yeobaek/data/fakes/fake_reading_repository.dart';
import 'package:yeobaek/data/fakes/fake_store.dart';
import 'package:yeobaek/data/firestore/converters.dart';
import 'package:yeobaek/data/models/poem.dart';
import 'package:yeobaek/data/models/public_conversation.dart';
import 'package:yeobaek/data/models/reading.dart';
import 'package:yeobaek/data/models/user_profile.dart';
import 'package:yeobaek/data/repositories.dart';
import 'package:yeobaek/features/chat/chat_screen.dart';
import 'package:yeobaek/features/compare/comparison_screen.dart';
import 'package:yeobaek/features/home/home_screen.dart';
import 'package:yeobaek/features/reading/reading_note_widgets.dart';
import 'package:yeobaek/features/reading/reading_screen.dart';
import 'package:yeobaek/features/save/pending_saves.dart';
import 'package:yeobaek/features/save/save_screen.dart';
import 'package:yeobaek/main.dart';
import 'package:yeobaek/shared/widgets/app_loading.dart';
import 'package:yeobaek/writers/summary_writer.dart';

// 테스트용: S04 멈춤 표시 저장만 실패하는 저장소
class _MarkFailsReadingRepository extends FakeReadingRepository {
  _MarkFailsReadingRepository(super.store);

  @override
  Future<void> setMarkedLine(String userId, String poemId, int lineNo, {required bool isMarked}) async {
    // 조금 있다 실패 (그 사이 화면에 먼저 표시되는지 보려고)
    await Future<void>.delayed(const Duration(milliseconds: 100));
    throw Exception('network');
  }
}

// 테스트용: 저장이 [gate] 풀릴 때까지 안 끝나는 저장소 (오래 걸리는 저장)
class _SlowSaveReadingRepository extends FakeReadingRepository {
  _SlowSaveReadingRepository(super.store, this.gate);

  final Completer<void> gate;

  @override
  Future<String?> saveInterpretation(String userId, Reading reading, {required ({String ko, String en})? summary}) async {
    await gate.future;
    return super.saveInterpretation(userId, reading, summary: summary);
  }
}

// 테스트용: 약속 어기고 예외 던지는 요약기
class _ThrowingSummaryWriter implements SummaryWriter {
  @override
  Future<SummaryText> write(SummaryRequest request) async {
    throw Exception('summary');
  }
}

// 테스트용: 오프라인처럼 내 기록 불러오기 · 첫 낱말 저장이 실패하는 저장소
class _OfflineReadingRepository extends FakeReadingRepository {
  _OfflineReadingRepository(super.store);

  @override
  Future<List<Reading>> fetchMyReadings(String userId) async {
    throw Exception('network');
  }

  @override
  Future<void> saveProgress(String userId, Reading reading) async {
    throw Exception('network');
  }
}

// 테스트용: 오프라인에서 처음 여는 시처럼 내 기록 불러오기만 실패하는 저장소
class _LoadFailsReadingRepository extends FakeReadingRepository {
  _LoadFailsReadingRepository(super.store);

  @override
  Future<Reading?> fetchReading(String userId, String poemId) async {
    throw Exception('client is offline');
  }
}

// 테스트용: 네트워크 끊긴 것처럼 저장만 실패하는 저장소
class _NetworkDownReadingRepository extends FakeReadingRepository {
  _NetworkDownReadingRepository(super.store);

  @override
  Future<String?> saveInterpretation(String userId, Reading reading, {required ({String ko, String en})? summary}) async {
    throw Exception('network');
  }
}

void main() {
  // 테스트마다 가짜 저장소 새로 (앞 테스트에서 저장한 게 안 남게)
  setUp(() {
    Repositories.useFakes();
    // 저장 실패 보관용 기기 저장소도 테스트마다 빈 걸로
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('B 흐름: S03 → S04 행 표시 → S05 → S06 → S07', (tester) async {
    Repositories.useFakes(signedOut: true); // C: 앱을 켜면 로그인 상태부터 본다 — S01부터 시작
    await tester.pumpWidget(const YeobaekApp());
    await tester.pumpAndSettle();

    await signInAsDemo(tester); // C: S01이 진짜 로그인을 하므로 데모 계정으로

    // 로그인 다음은 S13 안내다. 30초 기다리면 저절로 홈으로 넘어간다.
    await tester.pump(IntroScreen.autoAdvanceDelay);
    await tester.pumpAndSettle();

    //오늘의 시는 날마다 바뀌어서 책장에서 서시 고름 (노트 디자인 11/28 — 시 목록이 책장으로 바뀜)
    final seosiTile = find.byKey(const ValueKey('home-book-seosi'));
    await tester.scrollUntilVisible(seosiTile, 200, scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(seosiTile); // 책 윗부분만 보여도 멈춰서, 가운데까지 끌어옴
    await tester.pumpAndSettle();

    // 서시는 가짜 데이터에 대화 · 저장한 해석이 있어서 이어 읽기 / 초기화 고르는 창이 뜸
    // → 초기화하고 처음부터 (11/25 회의)
    await tester.tap(seosiTile);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(OutlinedButton, AppStrings.homeReset));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, AppStrings.homeReset));
    await tester.pumpAndSettle();

    expect(find.text('12명'), findsNothing);
    await tester.tap(find.text('한 점 부끄럼이 없기를,'));
    await tester.pumpAndSettle();
    expect(find.text('13명'), findsOneWidget); // 다른 사람 12 + 나

    // 초기화해서 첫 낱말 칸이 비어 있고 새로 씀
    await tester.scrollUntilVisible(find.text('이 낱말로 대화 시작'), 200, scrollable: find.byType(Scrollable).first);
    await tester.enterText(find.byType(TextField), '별');
    await tester.pump();
    await tester.tap(find.text('이 낱말로 대화 시작'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 1)); // 가짜 에이전트 첫 질문 (700ms)
    await tester.pumpAndSettle();

    // 첫 낱말은 새로 쓴 걸로 (S05가 여기서 꺼내 씀)
    Reading? reading = await Repositories.reading.fetchReading(FakeData.myUserId, 'seosi');
    expect(reading!.firstWord, '별');
    expect(reading.markedLines, contains(2));

    // 새 대화라 내가 한 말이 있어야 S06 초안이 생김
    await tester.enterText(find.byType(TextField), '별이 바람에 스치는 게 마음에 남음');
    await tester.pump(); // 글자 들어가야 보내기 버튼이 켜짐
    await tester.tap(find.text('보내기'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    await tester.tap(find.text('내 해석 정리하기'));
    await tester.pumpAndSettle();

    // 저장 버튼은 하단 고정이라 스크롤 안 함
    await tester.tap(find.text('저장하기'));
    await tester.pumpAndSettle();
    expect(find.byType(ComparisonScreen), findsOneWidget);
  });



  //AI
  test('오늘의 시는 추가된 순서로 하루에 한 편씩 돌아간다', () {
    List<Poem> poems = FakeData.poems;
    DateTime day = DateTime(2026,11,10, 9);
    Poem first =todayPoem(poems, day);
    int i = poems.indexOf(first);
    expect(todayPoem(poems, DateTime(2026, 11, 10, 23, 59)), first);


    // 목록 끝 다음 날엔 처음 시로 돌아가는지 확인
    for (int d = 1; d <= poems.length; d++) {
      Poem next = todayPoem(poems, day.add(Duration(days: d)));
        expect(next, poems[(i + d) % poems.length]);
    }
  });

  //AI
  // 크롬에서 한글 계속 치면 조합 중이라 20자 제한 뚫리던 버그
  testWidgets('첫 낱말은 한글 조합 중에도 20자를 넘지 않는다', (tester) async {
    // 맥은 웹이랑 기본 방식이 같아서 맥으로 흉내
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS; //AI
    // 대화한 시(서시)는 첫 낱말이 잠겨서 대화 없는 시로
    await tester.pumpWidget(const MaterialApp(home: ReadingScreen(poemId: 'bomgoyangi')));
    Finder field = find.byType(TextField);
    await tester.scrollUntilVisible(field, 200,
        scrollable: find.byType(Scrollable).first);
    await tester.showKeyboard(field);



    //마지막 글자 계속 조합 중인 채로 22자까지 입력
    List<String> inputs = [];
    inputs.add('가' * 20);
    inputs.add('${'가' * 20}나'); //AI
    inputs.add('${'가' * 21}다');

    for (String text in inputs) {
      TextEditingValue value = TextEditingValue(
          text: text,
          selection: TextSelection.collapsed(offset: text.length),
            composing: TextRange(start: text.length - 1, end: text.length)); //AI
      tester.testTextInput.updateEditingValue(value);
      await tester.pump();
    }

    TextField textField = tester.widget<TextField>(field);
    expect(textField.controller!.text.length,  20);
      debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('읽던 시 다시 열면 멈춘 행이랑 첫 낱말 불러옴', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: ReadingScreen(poemId: 'seosi')));
    await tester.pumpAndSettle();

    expect(find.text('8명'), findsOneWidget); // 저장돼 있던 6행
    await tester.scrollUntilVisible(find.byType(TextField), 200, scrollable: find.byType(Scrollable).first);
    expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, '부끄러움');
  });


  testWidgets('S04 들어갔다 나오면 홈 누적일수 하루 늘어남', (tester) async {
    Repositories.useFakes(signedOut: true); // C: 앱을 켜면 로그인 상태부터 본다 — S01부터 시작
    await tester.pumpWidget(const YeobaekApp());
    await tester.pumpAndSettle();
    await signInAsDemo(tester); // C: S01이 진짜 로그인을 하므로 데모 계정으로

    // 로그인 다음은 S13 안내다. 30초 기다리면 저절로 홈으로 넘어간다.
    await tester.pump(IntroScreen.autoAdvanceDelay);
    await tester.pumpAndSettle();
    expect(find.text('지금까지 12일 시를 읽었어요'), findsOneWidget);

    // 대화한 시는 고르는 창이 먼저 떠서 처음 읽는 시로
    Finder poemTile = find.byKey(const ValueKey('home-book-bomgoyangi'));
    await tester.scrollUntilVisible(poemTile, 200, scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(poemTile);
    await tester.pumpAndSettle();
    await tester.tap(poemTile);
    await tester.pumpAndSettle();
    // pageBack()은 영어 툴팁 'Back'으로 찾는다 — YeobaekApp은 KR이면 시스템 문구도 한국어
    await tester.tap(find.byTooltip('뒤로'));
    await tester.pumpAndSettle();

    // 가짜 데이터 마지막으로 센 날이 10월 7일이라 오늘 들어가면 +1
    await tester.scrollUntilVisible(find.text('지금까지 13일 시를 읽었어요'), -200, scrollable: find.byType(Scrollable).first);
    expect(find.text('지금까지 13일 시를 읽었어요'), findsOneWidget);
  });


  //AI
  testWidgets('해석 저장하면 저장됨으로 바뀌고 뱃지 받음', (tester) async {
    await tester.pumpWidget(const MaterialApp(
        onGenerateRoute: AppRouter.onGenerateRoute,
        home: SaveScreen(poemId: 'jindallae')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('저장하기'));
    await tester.pumpAndSettle();

    Reading? reading = await Repositories.reading.fetchReading(FakeData.myUserId, 'jindallae');
    expect(reading!.isSaved, true);
    UserProfile me = await Repositories.user.fetchProfile(FakeData.myUserId);
    expect(me.badgeIds, contains('jindallae'));
  });

  testWidgets('공개로 저장하면 요약 붙은 공개 대화 생김', (tester) async {
    // 공개 대화 목록은 로그인한 사람 기준으로 잠금 확인해서 로그인된 상태로 시작
    Repositories.useFakes(signedInUserId: FakeData.myUserId);
    await tester.pumpWidget(const MaterialApp(
        onGenerateRoute: AppRouter.onGenerateRoute,
        home: SaveScreen(poemId: 'jindallae')));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.byType(CheckboxListTile), 200, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.byType(CheckboxListTile));
    await tester.pump();
    await tester.tap(find.text('저장하기'));
    // S07(D)은 불러오는 동안 스피너가 계속 돌아서 settle 말고 저장 끝날 만큼만 기다림
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    List<PublicConversation> list = await Repositories.publicConversation.fetchForPoem('jindallae');
    PublicConversation? mine;
    for (PublicConversation c in list) {
      if (c.userId == FakeData.myUserId) {
        mine = c;
      }
    }
    expect(mine, isNotNull);
    // 화면은 한국어여도 요약은 한국어 · 영어 두 벌이 다 생김 (키 없는 테스트라 사실 문장)
    expect(mine!.summaryKo, contains('에서 시작'));
    expect(mine.summaryEn, startsWith('A conversation that began with'));
  });

  testWidgets('대조 연 뒤에도 비공개였으면 공개로 바꿔 저장됨', (tester) async {
    Reading reading = (await Repositories.reading.fetchReading(FakeData.myUserId, 'jindallae'))!;
    await Repositories.reading.saveInterpretation(FakeData.myUserId, reading.copyWith(interpretation: '이별'), summary: null);
    await Repositories.reading.openComparison(FakeData.myUserId, 'jindallae');

    await tester.pumpWidget(const MaterialApp(
        onGenerateRoute: AppRouter.onGenerateRoute,
        home: SaveScreen(poemId: 'jindallae')));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.saveLockedNotice), findsOneWidget);
    // 비공개라 공개로 바꾸기 전엔 저장할 게 없음 — 바꾸면 「저장하기」
    expect(find.text(AppStrings.saveGoComparison), findsOneWidget);

    await tester.tap(find.byType(CheckboxListTile));
    await tester.pump();
    await tester.tap(find.text('저장하기'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    List<PublicConversation> list = await Repositories.publicConversation.fetchForPoem('jindallae');
    expect(list.where((c) => c.userId == FakeData.myUserId && c.interpretation == '이별'), isNotEmpty);
  });

  // 대조 연 뒤 바꿀 게 없으면 저장 대신 S07로 바로. 전엔 「저장하기」가 켜져 있어서 같은 걸 또 저장했고,
  // 이미 열린 시에도 「저장해야 열려요」가 떠 있었음 (태블릿 12/04)
  testWidgets('대조 연 뒤 공개까지 한 시는 「다른 읽기와 나란히 보기」로 바로 S07, 「저장해야 열려요」 안 뜸', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SaveScreen(poemId: 'jindallae')));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.saveLockNotice), findsOneWidget); // 저장 전엔 뜸

    Reading reading = (await Repositories.reading.fetchReading(FakeData.myUserId, 'jindallae'))!;
    await Repositories.reading.saveInterpretation(FakeData.myUserId,
        reading.copyWith(interpretation: '이별', isPublic: true), summary: (ko: '요약', en: 'Summary'));
    await Repositories.reading.openComparison(FakeData.myUserId, 'jindallae');

    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(const MaterialApp(
        onGenerateRoute: AppRouter.onGenerateRoute,
        home: SaveScreen(poemId: 'jindallae')));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.saveButton), findsNothing);
    expect(find.text(AppStrings.saveLockNotice), findsNothing);

    await tester.tap(find.text(AppStrings.saveGoComparison));
    await tester.pump();
    expect(find.text(AppStrings.saveSaving), findsNothing); // 다시 저장 안 함
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(ComparisonScreen), findsOneWidget);
  });

  // 12/08 — 전엔 한 번 공개하면 체크가 잠겨서 못 껐음
  testWidgets('이미 공개한 시도 공개를 끌 수 있고, 끄면 저장할 때 내려간다고 알림', (tester) async {
    Reading reading = (await Repositories.reading.fetchReading(FakeData.myUserId, 'jindallae'))!;
    await Repositories.reading.saveInterpretation(FakeData.myUserId,
        reading.copyWith(interpretation: '이별', isPublic: true), summary: (ko: '요약', en: 'Summary'));

    await tester.pumpWidget(const MaterialApp(home: SaveScreen(poemId: 'jindallae')));
    await tester.pumpAndSettle();

    CheckboxListTile toggle = tester.widget(find.byType(CheckboxListTile));
    expect(toggle.value, true);
    expect(toggle.onChanged, isNotNull);
    expect(find.text(AppStrings.savePublicOff), findsNothing);

    await tester.tap(find.byType(Checkbox));
    await tester.pump();
    toggle = tester.widget(find.byType(CheckboxListTile));
    expect(toggle.value, false);
    expect(find.text(AppStrings.savePublicOff), findsOneWidget);
  });

  // 홈은 탭 화면이라 라우터 붙여서 띄움
  Widget homeApp() {
    return const MaterialApp(onGenerateRoute: AppRouter.onGenerateRoute, home: HomeScreen());
  }

  // 노트 디자인(11/28): 따로 있던 「이어 읽기」 목록은 책장으로 합침 — 대화 중인 시는 책에 리본,
  // 누르면 고르는 창에 어디서 시작했는지가 뜨고 「이어 읽기」로 바로 대화
  testWidgets('대화하다 멈춘 시는 책장에서 리본이 달리고, 누르면 첫 낱말을 보여 주고 바로 대화로', (tester) async {
    await tester.pumpWidget(homeApp());
    await tester.pumpAndSettle();

    Finder book = find.byKey(const ValueKey('home-book-jindallae'));
    await tester.scrollUntilVisible(book, 200, scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(book); // 책 윗부분만 보여도 멈춰서, 가운데까지 끌어옴
    await tester.pumpAndSettle();
    expect(
      tester.getSemantics(book).label,
      contains('‘이별’에서 시작한 대화를 이어 가요'),
    );

    await tester.tap(book);
    await tester.pumpAndSettle();
    expect(find.text('‘이별’에서 시작한 대화를 이어 가요'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, '이어 읽기'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(ChatScreen), findsOneWidget);
    // 내 말로 끝난 대화라 S05가 바로 이어 물음 — 가짜 에이전트 답(0.7초)까지 기다림
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('S04 버튼은 하던 대화 있으면 대화 이어 하기', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: ReadingScreen(poemId: 'jindallae')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('대화 이어 하기'), 200, scrollable: find.byType(Scrollable).first);
    expect(find.text('대화 이어 하기'), findsOneWidget);
  });

  testWidgets('처음 읽는 시는 원래 문구 그대로', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: ReadingScreen(poemId: 'bomgoyangi')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('이 낱말로 대화 시작'), 200, scrollable: find.byType(Scrollable).first);
    expect(find.text('이 낱말로 대화 시작'), findsOneWidget);
  });

  testWidgets('저장하고 나면 책에 읽음 도장이 찍힘', (tester) async {
    Reading? reading = await Repositories.reading.fetchReading(FakeData.myUserId, 'jindallae');
    await Repositories.reading.saveInterpretation(FakeData.myUserId,
        reading!.copyWith(interpretation: '보내는 사람이 끝까지 꽃을 뿌리는 게 마음에 걸림'), summary: null);

    await tester.pumpWidget(homeApp());
    await tester.pumpAndSettle();
    Finder book = find.byKey(const ValueKey('home-book-jindallae'));
    await tester.scrollUntilVisible(book, 200, scrollable: find.byType(Scrollable).first);
    // 저장한 시는 리본에 「읽음」 도장, 대화 중이라는 말은 빠짐
    expect(find.descendant(of: book, matching: find.text('읽음')), findsOneWidget);
    expect(tester.getSemantics(book).label, isNot(contains('이어 가요')));
  });

  //AI
  testWidgets('저장 실패하면 기기에 보관했다가 다음에 다시 저장함', (tester) async {
    FakeStore store = FakeStore();
    Repositories.reading = _NetworkDownReadingRepository(store);

    await tester.pumpWidget(const MaterialApp(
        onGenerateRoute: AppRouter.onGenerateRoute,
        home: SaveScreen(poemId: 'jindallae')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '보내는 사람이 끝까지 꽃을 뿌리는 게 마음에 걸림');
    await tester.pump();
    await tester.tap(find.text('저장하기'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text(AppStrings.saveKeptForLater), findsOneWidget);
    expect(find.byType(SaveScreen), findsOneWidget); // 저장 안 됐으니 대조로 안 넘어감

    // 네트워크 돌아옴
    Repositories.reading = FakeReadingRepository(store);
    int saved = await retryPendingSaves();
    expect(saved, 1);
    Reading? reading = await Repositories.reading.fetchReading(FakeData.myUserId, 'jindallae');
    expect(reading!.isSaved, true);
    expect(reading.interpretation, '보내는 사람이 끝까지 꽃을 뿌리는 게 마음에 걸림');
    expect(await retryPendingSaves(), 0); // 보관분은 지워짐
  });

  testWidgets('홈 열릴 때 보관해 둔 저장 다시 함', (tester) async {
    Reading? reading = await Repositories.reading.fetchReading(FakeData.myUserId, 'jindallae');
    await keepPendingSave(FakeData.myUserId, reading!.copyWith(interpretation: '꽃을 밟고 가라는 말이 오히려 붙잡는 말 같음'), null);

    await tester.pumpWidget(homeApp());
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.homePendingSaved), findsOneWidget);
    Reading? after = await Repositories.reading.fetchReading(FakeData.myUserId, 'jindallae');
    expect(after!.isSaved, true);
    expect(find.text('이어 읽기'), findsNothing); // 저장돼서 이어 읽기에서도 빠짐
  });


  test('보관한 뒤 대화 기록 지웠으면 다시 저장해도 대화 안 살아남', () async {
    Reading? reading = await Repositories.reading.fetchReading(FakeData.myUserId, 'jindallae');
    expect(reading!.conversation, isNotEmpty);
    await keepPendingSave(FakeData.myUserId, reading.copyWith(interpretation: '꽃을 밟고 가라는 말이 오히려 붙잡는 말 같음'), null);

    await Repositories.reading.clearConversations(FakeData.myUserId); // S11 기록 지우기
    expect(await retryPendingSaves(), 1);

    Reading? after = await Repositories.reading.fetchReading(FakeData.myUserId, 'jindallae');
    expect(after!.isSaved, true);
    expect(after.conversation, isEmpty);
  });

  test('보관한 뒤 S04에서 멈춘 행 바꿨으면 다시 저장해도 옛 값으로 안 덮음', () async {
    Reading? reading = await Repositories.reading.fetchReading(FakeData.myUserId, 'jindallae');
    await keepPendingSave(FakeData.myUserId, reading!.copyWith(interpretation: '꽃을 밟고 가라는 말이 오히려 붙잡는 말 같음'), null);

    // 보관한 다음에 S04에서 3행에 멈춤 표시
    await Repositories.reading.setMarkedLine(FakeData.myUserId, 'jindallae', 3, isMarked: true);
    expect(await retryPendingSaves(), 1);

    Reading? after = await Repositories.reading.fetchReading(FakeData.myUserId, 'jindallae');
    expect(after!.markedLines, contains(3));
    expect(after.interpretation, '꽃을 밟고 가라는 말이 오히려 붙잡는 말 같음');
  });

  test('공개 저장 보관분은 한/영 요약을 같이 들고 다시 저장함', () async {
    Reading? reading = await Repositories.reading.fetchReading(FakeData.myUserId, 'jindallae');
    await keepPendingSave(FakeData.myUserId,
        reading!.copyWith(interpretation: '꽃을 밟고 가라는 말이 오히려 붙잡는 말 같음', isPublic: true),
        (ko: '한국어 요약', en: 'English summary'));
    expect(await retryPendingSaves(), 1);

    List<PublicConversation> list = await Repositories.publicConversation.fetchForPoem('jindallae');
    PublicConversation mine = list.firstWhere((c) => c.userId == FakeData.myUserId);
    expect(mine.summaryKo, '한국어 요약');
    expect(mine.summaryEn, 'English summary');
  });

  test('예전 버전이 요약 하나로 보관한 공개 저장도 안 버리고 다시 저장함', () async {
    Reading? reading = await Repositories.reading.fetchReading(FakeData.myUserId, 'jindallae');
    // 예전 버전 보관 모양: 요약이 'summary' 하나
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString('pendingSaves', jsonEncode([
      {
        'userId': FakeData.myUserId,
        'poemId': 'jindallae',
        'reading': readingToDoc(reading!.copyWith(interpretation: '꽃을 밟고 가라는 말이 오히려 붙잡는 말 같음', isPublic: true)),
        'summary': '예전 요약',
      }
    ]));
    expect(await retryPendingSaves(), 1);

    List<PublicConversation> list = await Repositories.publicConversation.fetchForPoem('jindallae');
    PublicConversation mine = list.firstWhere((c) => c.userId == FakeData.myUserId);
    expect(mine.summaryKo, '예전 요약');
    expect(mine.summaryEn, '예전 요약');
  });

  //AI
  testWidgets('S04 멈춤 저장 실패하면 화면 되돌리고 안내', (tester) async {
    Repositories.reading = _MarkFailsReadingRepository(FakeStore());
    await tester.pumpWidget(const MaterialApp(home: ReadingScreen(poemId: 'bomgoyangi')));
    await tester.pumpAndSettle();

    // 봄은 고양이로다 1행은 멈춘 사람 3명. 멈춘 행이 되면 그 줄에 '3명'이 보임
    Finder firstLine = find.byType(NotePoemLine).first; // 노트 디자인(11/28) — 노트의 시 한 줄
    await tester.tap(firstLine);
    await tester.pump();
    expect(find.text('3명'), findsOneWidget); // 저장 기다리기 전에 먼저 표시

    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('3명'), findsNothing); // 저장 못 해서 되돌림
    expect(find.text(AppStrings.readingMarkFailed), findsOneWidget);
  });

  testWidgets('S06 저장 중엔 공개 토글이랑 해석 칸 못 건드림', (tester) async {
    Completer<void> gate = Completer<void>();
    Repositories.reading = _SlowSaveReadingRepository(FakeStore(), gate);
    await tester.pumpWidget(const MaterialApp(
        onGenerateRoute: AppRouter.onGenerateRoute,
        home: SaveScreen(poemId: 'jindallae')));
    await tester.pumpAndSettle();

    await tester.tap(find.text(AppStrings.saveButton));
    await tester.pump();

    CheckboxListTile toggle = tester.widget(find.byType(CheckboxListTile));
    expect(toggle.onChanged, isNull);
    TextField field = tester.widget(find.byType(TextField));
    expect(field.readOnly, true);
    // 저장 중이라는 게 보여야 함 (단추만 꺼져 있으면 멈춘 줄 앎)
    expect(find.byType(AppLoading), findsOneWidget);
    expect(find.text(AppStrings.saveSaving), findsOneWidget);

    gate.complete();
    await tester.pump(const Duration(milliseconds: 500));
  });

  testWidgets('S04 첫 낱말 저장 실패하면 대화로 안 넘어가고 안내', (tester) async {
    Repositories.reading = _OfflineReadingRepository(FakeStore());
    await tester.pumpWidget(const MaterialApp(
        onGenerateRoute: AppRouter.onGenerateRoute,
        home: ReadingScreen(poemId: 'bomgoyangi')));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.byType(FilledButton), 200, scrollable: find.byType(Scrollable).first);
    await tester.enterText(find.byType(TextField), '봄');
    await tester.pump();
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.saveFailed), findsOneWidget);
    expect(find.byType(ChatScreen), findsNothing);
  });

  testWidgets('S04 기록 못 불러오면 안내만 뜨고 첫 낱말 칸 · 버튼 안 보임, 다시 시도하면 불러옴', (tester) async {
    // 화면 끝까지 한 번에 그려지게 길게 (스크롤 밖은 안 그려져서 없는 걸 못 확인함)
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    FakeStore store = FakeStore();
    Repositories.reading = _LoadFailsReadingRepository(store);
    await tester.pumpWidget(const MaterialApp(home: ReadingScreen(poemId: 'jindallae')));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.noticeUnavailable), findsOneWidget);
    expect(find.image(const AssetImage(AppImages.mascotError)), findsOneWidget); // 갸웃하는 병아리

    // 진달래꽃은 하던 대화가 있는데 못 불러옴. 처음 읽는 시처럼 「대화 시작하기」가 뜨면 안 됨
    expect(find.byType(TextField), findsNothing);
    expect(find.text(AppStrings.readingStartChat), findsNothing);

    // 네트워크 돌아옴
    Repositories.reading = FakeReadingRepository(store);
    await tester.tap(find.text(AppStrings.noticeUnavailableAction));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.noticeUnavailable), findsNothing);
    expect(find.text(AppStrings.readingContinueChat), findsOneWidget); // 하던 대화 불러옴
  });

  testWidgets('홈 내 기록 못 불러오면 안내 뜨고 다시 시도하면 불러옴', (tester) async {
    FakeStore store = FakeStore();
    Repositories.reading = _OfflineReadingRepository(store);
    await tester.pumpWidget(homeApp());
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.noticeUnavailable), findsOneWidget);

    // 네트워크 돌아옴
    Repositories.reading = FakeReadingRepository(store);
    await tester.tap(find.text(AppStrings.noticeUnavailableAction));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.noticeUnavailable), findsNothing);
    // 진달래꽃 하던 대화 — 노트 디자인(11/28)부터는 책장의 그 책에 리본 + 읽어 주기 설명
    Finder book = find.byKey(const ValueKey('home-book-jindallae'));
    await tester.scrollUntilVisible(book, 200, scrollable: find.byType(Scrollable).first);
    expect(tester.getSemantics(book).label, contains(AppStrings.homeContinueSubtitle('이별')));
  });

  testWidgets('대화한 시는 S04 첫 낱말 못 고치고 안내 보여줌', (tester) async {
    // 서시는 가짜 데이터에 '부끄러움'으로 시작한 대화가 있음
    await tester.pumpWidget(const MaterialApp(home: ReadingScreen(poemId: 'seosi')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.byType(TextField), 200, scrollable: find.byType(Scrollable).first);

    TextField field = tester.widget(find.byType(TextField));
    expect(field.readOnly, true);
    expect(find.text(AppStrings.readingFirstWordFixed), findsOneWidget);
  });

  testWidgets('S05 갔다 바로 뒤로 와도 S04 첫 낱말 잠김', (tester) async {
    // 봄은 고양이로다는 처음엔 대화 없음
    await tester.pumpWidget(const MaterialApp(
        onGenerateRoute: AppRouter.onGenerateRoute,
        home: ReadingScreen(poemId: 'bomgoyangi')));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.byType(FilledButton), 200, scrollable: find.byType(Scrollable).first);
    await tester.enterText(find.byType(TextField), '봄');
    await tester.pump();
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();
    expect(find.byType(ChatScreen), findsOneWidget);

    // 첫 질문 오기 전에 바로 뒤로 (대화가 아직 저장 안 됐어도 잠겨야 함)
    await tester.pageBack();
    await tester.pumpAndSettle();

    TextField field = tester.widget(find.byType(TextField));
    expect(field.readOnly, true);
    expect(find.text(AppStrings.readingContinueChat), findsOneWidget);
  });

  testWidgets('S06 근거 행 없으면 근거 제목 안 보임', (tester) async {
    // 봄은 고양이로다는 기록 없음 → 근거 행 없음
    await tester.pumpWidget(const MaterialApp(home: SaveScreen(poemId: 'bomgoyangi')));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.saveEvidenceLabel), findsNothing);
  });

  testWidgets('S06 요약기가 예외 던져도 멈추지 않고 사실 문장으로 공개 저장', (tester) async {
    Repositories.useFakes(signedInUserId: FakeData.myUserId);
    await tester.pumpWidget(MaterialApp(
        onGenerateRoute: AppRouter.onGenerateRoute,
        home: SaveScreen(poemId: 'jindallae', summaryWriter: _ThrowingSummaryWriter())));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.byType(CheckboxListTile), 200, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.byType(CheckboxListTile));
    await tester.pump();
    await tester.tap(find.text(AppStrings.saveButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    List<PublicConversation> list = await Repositories.publicConversation.fetchForPoem('jindallae');
    expect(list.where((c) => c.userId == FakeData.myUserId && c.summaryKo.trim().isNotEmpty && c.summaryEn.trim().isNotEmpty), isNotEmpty);
  });
}
