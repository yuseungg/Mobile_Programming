// S03 홈 노트 디자인 (11/28) — 오늘의 시 노트와 책장
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yeobaek/app/router.dart';
import 'package:yeobaek/app/tab_shell.dart';
import 'package:yeobaek/app/strings.dart';
import 'package:yeobaek/app/theme.dart';
import 'package:yeobaek/data/fakes/fake_data.dart';
import 'package:yeobaek/data/models/reading.dart';
import 'package:yeobaek/data/repositories.dart';
import 'package:yeobaek/features/home/home_note_widgets.dart';
import 'package:yeobaek/features/home/home_screen.dart';

Widget _homeApp() => MaterialApp(
      theme: buildAppTheme(),
      onGenerateRoute: AppRouter.onGenerateRoute,
      home: const HomeScreen(),
    );

Finder _book(String poemId) => find.byKey(ValueKey('home-book-$poemId'));

Future<void> _scrollTo(WidgetTester tester, Finder finder) => tester
    .scrollUntilVisible(finder, 200, scrollable: find.byType(Scrollable).first);

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    Repositories.useFakes();
  });

  testWidgets('책장에 시 4편이 모두 책으로 꽂혀 있다', (tester) async {
    await tester.pumpWidget(_homeApp());
    await tester.pumpAndSettle();

    for (final poem in FakeData.poems) {
      await _scrollTo(tester, _book(poem.poemId));
      expect(_book(poem.poemId), findsOneWidget);
      expect(tester.getSemantics(_book(poem.poemId)).label,
          contains(poem.author));
    }
  });

  testWidgets('저장한 시는 읽음 도장, 안 읽은 시는 표시 없음', (tester) async {
    await tester.pumpWidget(_homeApp());
    await tester.pumpAndSettle();
    await _scrollTo(tester, _book('bomgoyangi'));

    // 가짜 데이터: 서시는 해석까지 저장, 진달래꽃은 대화 중, 봄은 고양이로다는 안 읽음
    expect(find.descendant(of: _book('seosi'), matching: find.text('읽음')),
        findsOneWidget);
    expect(
        find.descendant(of: _book('jindallae'), matching: find.text('읽음')),
        findsNothing);
    expect(
        find.descendant(of: _book('bomgoyangi'), matching: find.text('읽음')),
        findsNothing);
    expect(tester.getSemantics(_book('bomgoyangi')).label,
        isNot(contains('읽음')));
  });

  // 도장이 표지 가운데 높이에 있어서 두 줄 제목을 가렸음 — 「봄은 [읽음]양이로다」 (태블릿 12/04)
  for (final size in const [Size(600, 1006), Size(533, 853)]) {
    testWidgets('읽음 도장이 표지 제목 · 시인을 가리지 않는다 — ${size.width.toInt()} × ${size.height.toInt()}', (tester) async {
      tester.view.physicalSize = size * 3;
      tester.view.devicePixelRatio = 3;
      tester.view.padding = const FakeViewPadding(top: 24 * 3, bottom: 48 * 3);
      addTearDown(tester.view.reset);
      for (final poem in FakeData.poems) {
        await Repositories.reading.saveInterpretation(FakeData.myUserId,
            Reading(poemId: poem.poemId, firstWord: '봄', interpretation: '저장한 해석'), summary: null);
      }
      await tester.pumpWidget(_homeApp());
      await tester.pumpAndSettle();

      for (final poem in FakeData.poems) {
        await _scrollTo(tester, _book(poem.poemId));
        // 글씨가 아니라 둥근 도장 전체로 잰다
        final stamp = tester.getRect(find.ancestor(of: find.descendant(of: _book(poem.poemId), matching: find.text('읽음')), matching: find.byType(Container)).first);
        final title = tester.getRect(find.descendant(of: _book(poem.poemId), matching: find.text(bookTitleLines(poem.title))));
        final author = tester.getRect(find.descendant(of: _book(poem.poemId), matching: find.text(poem.author)));
        expect(stamp.overlaps(title), isFalse, reason: poem.poemId);
        expect(stamp.overlaps(author), isFalse, reason: poem.poemId);
        // 책 밑으로 안 삐져나감 — 레노버에선 책장 바로 밑이 탭바라 잘렸음
        expect(stamp.bottom, lessThanOrEqualTo(tester.getRect(_book(poem.poemId)).bottom + 0.5), reason: poem.poemId);
      }
    });
  }

  // B 리뷰 (#75): 책 표시는 openReading(누르면 창이 뜨는지)과 같은 기준이어야 한다
  testWidgets('초기화한 시는 「읽음」 도장이 지워진다 (isSaved는 남아도)', (tester) async {
    // 초기화는 해석 · 대화만 비우고 isSaved는 그대로 둔다 (#65)
    await Repositories.reading.resetReading(FakeData.myUserId, 'seosi');
    await tester.pumpWidget(_homeApp());
    await tester.pumpAndSettle();
    await _scrollTo(tester, _book('seosi'));

    final shelf = tester.widget<Bookshelf>(find.byType(Bookshelf));
    expect(shelf.stateOf('seosi'), BookState.none);
    expect(find.descendant(of: _book('seosi'), matching: find.text('읽음')),
        findsNothing);
  });

  testWidgets('대화 없이 줄만 눌러 둔 시는 리본이 달리지 않는다', (tester) async {
    await Repositories.reading.setMarkedLine(
        FakeData.myUserId, 'bomgoyangi', 1, isMarked: true);
    await tester.pumpWidget(_homeApp());
    await tester.pumpAndSettle();
    // 책장은 화면 아래라 목록이 아직 만들지 않았다 — 내려서 만든다
    await _scrollTo(tester, _book('bomgoyangi'));

    final shelf = tester.widget<Bookshelf>(find.byType(Bookshelf));
    expect(shelf.stateOf('bomgoyangi'), BookState.none);
    expect(shelf.stateOf('jindallae'), BookState.reading); // 대화 중인 시는 그대로 리본
    expect(shelf.stateOf('seosi'), BookState.saved);
  });

  testWidgets('오늘의 시 노트: 제목 · 첫 줄 · 포스트잇 버튼(속은 FilledButton)', (tester) async {
    await tester.pumpWidget(_homeApp());
    await tester.pumpAndSettle();

    final today = todayPoem(FakeData.poems, DateTime.now());
    expect(find.text(AppStrings.homeTodayPoem), findsOneWidget);
    expect(find.text(today.lines.first), findsOneWidget);
    expect(
      find.widgetWithText(FilledButton, AppStrings.homeStartReading),
      findsOneWidget,
    );
  });

  testWidgets('작은 폰(360 × 740)에서도 넘치지 않는다', (tester) async {
    tester.view.physicalSize = const Size(1080, 2220);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_homeApp());
    await tester.pumpAndSettle();
    await _scrollTo(tester, _book('theroadnottaken'));

    expect(tester.takeException(), isNull);
  });

  test('표지 제목은 가운데에 가까운 띄어쓰기에서 두 줄로', () {
    expect(bookTitleLines('서시'), '서시');
    expect(bookTitleLines('봄은 고양이로다'), '봄은\n고양이로다');
    expect(bookTitleLines('The Road Not Taken'), 'The Road\nNot Taken');
  });

  // 홈은 스크롤 없이 한 화면에 — 노트를 줄여서라도 책장이 탭바 위로 다 보이게
  for (final size in const [Size(390, 844), Size(600, 960), Size(800, 1280)]) {
    testWidgets('${size.width.toInt()} × ${size.height.toInt()}에서 책장까지 한 화면에', (tester) async {
      tester.view.physicalSize = size * 3;
      tester.view.devicePixelRatio = 3;
      tester.view.padding = const FakeViewPadding(top: 24 * 3, bottom: 48 * 3);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(
        theme: buildAppTheme(),
        onGenerateRoute: AppRouter.onGenerateRoute,
        home: const TabShell(initialTab: AppTab.poems),
      ));
      await tester.pumpAndSettle();

      final tabBarTop = tester.getRect(find.byType(NavigationBar)).top;
      for (final poem in FakeData.poems) {
        expect(tester.getRect(_book(poem.poemId)).bottom,
            lessThanOrEqualTo(tabBarTop + 0.5), reason: poem.poemId);
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('노트 옆에 빈자리가 있으면 만년필 · 펜 꽂이, 폰처럼 자리가 없으면 안 그린다', (tester) async {
    Finder deskImage(String path) => find.byWidgetPredicate(
        (w) => w is Image && w.image is AssetImage && (w.image as AssetImage).assetName == path);

    // 태블릿(노트를 줄여 오른쪽이 빔)
    tester.view.physicalSize = const Size(600, 960) * 3;
    tester.view.devicePixelRatio = 3;
    tester.view.padding = const FakeViewPadding(top: 24 * 3, bottom: 48 * 3);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: buildAppTheme(),
      onGenerateRoute: AppRouter.onGenerateRoute,
      home: const TabShell(initialTab: AppTab.poems),
    ));
    await tester.pumpAndSettle();
    final gapShown = deskImage(AppImages.fountainPen).evaluate().isNotEmpty;

    // 노트가 화면 폭을 다 쓰면(아주 긴 화면) 자리가 없어 안 그린다
    tester.view.physicalSize = const Size(390, 1400) * 3;
    await tester.pumpAndSettle();
    expect(deskImage(AppImages.fountainPen), findsNothing);
    expect(deskImage(AppImages.penStand), findsNothing);
    expect(tester.takeException(), isNull);
    // 600 × 960은 노트가 줄어 빈자리가 생기는 크기 — 그때는 보인다
    expect(gapShown, isTrue);
  });
}
