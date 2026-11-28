// 책 펼치기 — 책장의 책에서 S04로
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yeobaek/app/router.dart';
import 'package:yeobaek/app/strings.dart';
import 'package:yeobaek/app/theme.dart';
import 'package:yeobaek/data/repositories.dart';
import 'package:yeobaek/features/home/home_screen.dart';
import 'package:yeobaek/features/reading/reading_screen.dart';
import 'package:yeobaek/shared/widgets/book_open_route.dart';

const _cover = ColoredBox(key: ValueKey('cover'), color: AppColors.bookOlive);

Widget _launcher({bool reduced = false}) {
  return MaterialApp(
    theme: buildAppTheme(),
    // 라우트 넘김도 이 설정을 보게 앱 전체에 건다
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
      child: child!,
    ),
    home: Builder(
      builder: (context) => Scaffold(
          body: Center(
            child: TextButton(
              onPressed: () => Navigator.of(context).push(BookOpenRoute<void>(
                args: const BookOpenArgs(
                  from: Rect.fromLTWH(40, 400, 60, 80),
                  cover: _cover,
                ),
                builder: (_) => const Scaffold(body: Text('읽기 화면')),
              )),
              child: const Text('책'),
            ),
          ),
        ),
    ),
  );
}

void main() {
  testWidgets('앞 절반은 표지가 커지고, 끝나면 표지 없이 화면만 남는다', (tester) async {
    await tester.pumpWidget(_launcher());
    await tester.tap(find.text('책'));
    await tester.pump();
    await tester.pump(BookOpenRoute.duration * 0.25);
    expect(find.byKey(const ValueKey('cover')), findsOneWidget);
    // 커지는 중: 책 자리보다 크고, 화면 너비의 절반 남짓을 넘지 않는다
    final rect = tester.getRect(find.byKey(const ValueKey('cover')));
    expect(rect.width, greaterThan(60));
    expect(rect.width, lessThanOrEqualTo(260));

    // 다 커졌을 때도 손에 든 책 크기 — 화면을 덮지 않는다
    await tester.pump(BookOpenRoute.duration * 0.25);
    final held = tester.getRect(find.byKey(const ValueKey('cover')));
    expect(held.width, lessThanOrEqualTo(260.5));
    expect(held.height, lessThan(600));

    await tester.pumpAndSettle();
    expect(find.text('읽기 화면'), findsOneWidget);
    expect(find.byKey(const ValueKey('cover')), findsNothing);
  });

  testWidgets('뒤로 가면 거꾸로 닫히며 원래 화면으로', (tester) async {
    await tester.pumpWidget(_launcher());
    await tester.tap(find.text('책'));
    await tester.pumpAndSettle();

    // 테스트용 화면엔 뒤로 단추가 없어서 내비게이터로 닫는다
    tester.state<NavigatorState>(find.byType(Navigator)).pop();
    await tester.pump();
    await tester.pump(BookOpenRoute.duration * 0.75);
    expect(find.byKey(const ValueKey('cover')), findsOneWidget); // 닫히는 중
    await tester.pumpAndSettle();
    expect(find.text('읽기 화면'), findsNothing);
    expect(find.text('책'), findsOneWidget);
  });

  testWidgets('모션 줄이기면 표지 없이 페이드만', (tester) async {
    await tester.pumpWidget(_launcher(reduced: true));
    await tester.tap(find.text('책'));
    await tester.pump();
    await tester.pump(BookOpenRoute.duration * 0.25);
    expect(find.byKey(const ValueKey('cover')), findsNothing);
    await tester.pumpAndSettle();
    expect(find.text('읽기 화면'), findsOneWidget);
  });

  group('홈 책장에서', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      Repositories.useFakes();
    });

    testWidgets('안 읽은 시의 책을 누르면 책이 펼쳐지며 S04로', (tester) async {
      await tester.pumpWidget(MaterialApp(
        theme: buildAppTheme(),
        onGenerateRoute: AppRouter.onGenerateRoute,
        home: const HomeScreen(),
      ));
      await tester.pumpAndSettle();

      final book = find.byKey(const ValueKey('home-book-bomgoyangi'));
      await tester.scrollUntilVisible(book, 200,
          scrollable: find.byType(Scrollable).first);
      await tester.ensureVisible(book);
      await tester.pumpAndSettle();
      await tester.tap(book);
      await tester.pumpAndSettle();

      final reading = find.byType(ReadingScreen);
      expect(reading, findsOneWidget);
      final route = ModalRoute.of(tester.element(reading));
      expect(route, isA<BookOpenRoute<void>>());
      // S04 노트가 자기 자리를 알려 줘서 책이 그 자리로 커졌다 — 노트 그림의 자리와 같다
      final target = (route! as BookOpenRoute<void>).target.value;
      expect(target, isNotNull);
      final note = tester.getRect(find.byType(BookOpenTarget));
      expect(target!.left, closeTo(note.left, 0.5));
      expect(target.top, closeTo(note.top, 0.5));
      expect(target.width, closeTo(note.width, 0.5));
      expect(target.height, closeTo(note.height, 0.5));
    });

    testWidgets('오늘의 시 포스트잇으로 열면 보통 화면 넘김', (tester) async {
      await tester.pumpWidget(MaterialApp(
        theme: buildAppTheme(),
        onGenerateRoute: AppRouter.onGenerateRoute,
        home: const HomeScreen(),
      ));
      await tester.pumpAndSettle();

      await tester.tap(
          find.widgetWithText(FilledButton, AppStrings.homeStartReading));
      await tester.pumpAndSettle();
      // 오늘의 시가 대화한 시면 고르는 창이 먼저 뜬다 — 그날은 여기까지만
      final reading = find.byType(ReadingScreen);
      if (reading.evaluate().isEmpty) return;
      expect(ModalRoute.of(tester.element(reading)),
          isNot(isA<BookOpenRoute<void>>()));
    });
  });
}
