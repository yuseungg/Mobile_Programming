// S04 읽기 노트 디자인 (11/28) — 노트 위의 시, 쪽 넘기기, 아래 포스트잇
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yeobaek/app/router.dart';
import 'package:yeobaek/app/strings.dart';
import 'package:yeobaek/app/theme.dart';
import 'package:yeobaek/data/repositories.dart';
import 'package:yeobaek/features/reading/reading_note_widgets.dart';
import 'package:yeobaek/features/reading/reading_screen.dart';
import 'package:yeobaek/shared/widgets/nine_slice_image.dart';

Future<void> _open(WidgetTester tester, String poemId,
    {Size size = const Size(390, 844), bool systemBars = true}) async {
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  // 실기기처럼 위 상태바(24) · 아래 내비게이션 바(48)를 둔다 (없으면 화면이 실제보다 길게 잡힌다)
  if (systemBars) {
    tester.view.padding = const FakeViewPadding(top: 24 * 3, bottom: 48 * 3);
  }
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    theme: buildAppTheme(),
    onGenerateRoute: AppRouter.onGenerateRoute,
    home: ReadingScreen(poemId: poemId),
  ));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    Repositories.useFakes();
  });

  testWidgets('서시는 한 쪽 — 넘기기 단추 · 쪽 번호가 없다', (tester) async {
    await _open(tester, 'seosi');
    expect(find.text('죽는 날까지 하늘을 우러러'), findsOneWidget);
    expect(find.text('오늘 밤에도 별이 바람에 스치운다.'), findsOneWidget);
    expect(find.byTooltip(AppStrings.pageNext), findsNothing);
    expect(find.text('1 / 1'), findsNothing);
  });

  testWidgets('The Road Not Taken은 두 쪽 — 넘기면 2 / 2, 3연이 보인다', (tester) async {
    await _open(tester, 'theroadnottaken');
    expect(find.text('1 / 2'), findsOneWidget);
    expect(find.text('Two roads diverged in a yellow wood,'), findsOneWidget);

    await tester.tap(find.byTooltip(AppStrings.pageNext));
    await tester.pumpAndSettle();
    expect(find.text('2 / 2'), findsOneWidget);
    expect(find.text('Two roads diverged in a yellow wood,'), findsNothing);
  });

  testWidgets('쪽 넘기기 단추는 시 글씨를 가리지 않게 마지막 줄 아래에 있다', (tester) async {
    await _open(tester, 'theroadnottaken');
    final lastLine = tester.getRect(find.byType(NotePoemLine).last);
    final next = tester.getRect(find.byTooltip(AppStrings.pageNext));
    expect(next.top, greaterThanOrEqualTo(lastLine.bottom - 0.5));
    expect(find.text(AppStrings.pageNext), findsOneWidget); // 작은 글씨로 「다음 쪽」

    await tester.tap(find.byTooltip(AppStrings.pageNext));
    await tester.pumpAndSettle();
    final lastLine2 = tester.getRect(find.byType(NotePoemLine).last);
    final previous = tester.getRect(find.byTooltip(AppStrings.pagePrevious));
    expect(previous.top, greaterThanOrEqualTo(lastLine2.bottom - 0.5));
  });

  testWidgets('줄을 누르면 멈춘 줄이 되고, 여러 쪽인 시면 포스트잇에 멈춘 줄 수', (tester) async {
    await _open(tester, 'theroadnottaken');
    final first = find.byType(NotePoemLine).first;
    expect(tester.widget<NotePoemLine>(first).isMarked, isFalse);

    await tester.tap(first);
    await tester.pumpAndSettle();
    expect(tester.widget<NotePoemLine>(find.byType(NotePoemLine).first).isMarked,
        isTrue);
    await tester.scrollUntilVisible(
        find.text(AppStrings.readingMarkedCount(1)), 200,
        scrollable: find.byType(Scrollable).first);
    expect(find.text(AppStrings.readingMarkedCount(1)), findsOneWidget);
  });

  testWidgets('포스트잇: 낱말을 써야 형광펜(FilledButton) · 끝내기(OutlinedButton)가 켜진다', (tester) async {
    await _open(tester, 'bomgoyangi');
    final start = find.widgetWithText(FilledButton, AppStrings.readingStartChat);
    final end = find.widgetWithText(OutlinedButton, AppStrings.readingEndWithWord);
    await tester.scrollUntilVisible(end, 200,
        scrollable: find.byType(Scrollable).first);
    expect(tester.widget<FilledButton>(start).enabled, isFalse);
    expect(tester.widget<OutlinedButton>(end).enabled, isFalse);

    await tester.enterText(find.byType(TextField), '봄');
    await tester.pump();
    expect(tester.widget<FilledButton>(start).enabled, isTrue);
    expect(tester.widget<OutlinedButton>(end).enabled, isTrue);
  });

  for (final poemId in ['seosi', 'jindallae', 'bomgoyangi', 'theroadnottaken']) {
    testWidgets('작은 폰(360 × 640)에서도 넘치지 않는다 — $poemId', (tester) async {
      await _open(tester, poemId, size: const Size(360, 640));
      await tester.scrollUntilVisible(
          find.widgetWithText(OutlinedButton, AppStrings.readingEndWithWord),
          200,
          scrollable: find.byType(Scrollable).first);
      expect(tester.takeException(), isNull);
    });
  }

  // 동료 평가는 태블릿(세로)으로 한다 — 시 · 안내 · 포스트잇이 스크롤 없이 한 화면에
  for (final poemId in ['seosi', 'jindallae', 'bomgoyangi', 'theroadnottaken']) {
    testWidgets('태블릿(800 × 1280)에서는 포스트잇까지 한 화면에 — $poemId', (tester) async {
      await _open(tester, poemId, size: const Size(800, 1280));
      final end = find.widgetWithText(OutlinedButton, AppStrings.readingEndWithWord);
      expect(tester.getRect(end).bottom, lessThanOrEqualTo(1280));
      // 노트와 포스트잇이 가운데 한 폭(600)으로 모인다
      final note = tester.getRect(find.byType(ReadingNote));
      expect(note.left, closeTo(100, 0.5));
      expect(note.width, closeTo(600, 0.5));
      expect(tester.takeException(), isNull);
    });
  }

  // 어떤 기기든: 화면이 길면 한 쪽에 더 많이, 짧으면 쪽을 나눠도 포스트잇까지 한 화면에
  for (final size in const [Size(800, 1280), Size(876, 1400), Size(800, 1100), Size(1000, 1600)]) {
    testWidgets('태블릿 ${size.width.toInt()} × ${size.height.toInt()} — 진달래꽃도 포스트잇까지 한 화면에', (tester) async {
      await _open(tester, 'jindallae', size: size);
      final end = find.widgetWithText(OutlinedButton, AppStrings.readingEndWithWord);
      expect(tester.getRect(end).bottom, lessThanOrEqualTo(size.height));
      expect(tester.takeException(), isNull);
    });
  }

  // 동료 평가 기기: 삼성 8인치 1280 × 800 → 앱 기준 약 600 × 960 (상태바 · 내비게이션 바 포함)
  // 레노버 TB301FU는 800 × 1280 @240dpi → 533 × 853dp로 더 낮음 (D #98에서 실기기로 봄)
  for (final size in const [Size(600, 960), Size(533, 853)]) {
    for (final poemId in ['seosi', 'jindallae', 'bomgoyangi', 'theroadnottaken']) {
      testWidgets('8인치 태블릿(${size.width.toInt()} × ${size.height.toInt()})에서도 포스트잇까지 한 화면에 — $poemId', (tester) async {
        await _open(tester, poemId, size: size, systemBars: true);
        final end = find.widgetWithText(OutlinedButton, AppStrings.readingEndWithWord);
        expect(tester.getRect(end).bottom, lessThanOrEqualTo(size.height - 48));
        expect(tester.takeException(), isNull);
        // 작게 줄인 노트 — 줄 높이 30
        expect(tester.getSize(find.byType(NotePoemLine).first).height, 30);
      });
    }
  }
  // Image(centerSlice:)로 그린 노트는 작은 태블릿(SM-T220 600 × 1005)에서 칸보다 아래로 넘쳐 그려져
  // 밑의 안내 문구를 가렸음. 테스트에선 그림이 안 그려지니 「NineSliceImage로 그린다」를 봄
  for (final size in const [Size(600, 1005), Size(390, 844)]) {
    testWidgets('노트는 NineSliceImage로 그리고, 안내 문구는 노트 아래 — ${size.width.toInt()} × ${size.height.toInt()}', (tester) async {
      await _open(tester, 'seosi', size: size);
      final inNote = find.descendant(of: find.byType(ReadingNote), matching: find.byType(NineSliceImage));
      expect(inNote, findsOneWidget);
      final sliced = tester
          .widgetList<Image>(find.descendant(of: find.byType(ReadingNote), matching: find.byType(Image)))
          .where((image) => image.centerSlice != null);
      expect(sliced, isEmpty);
      expect(tester.getRect(find.text(AppStrings.readingStopGuide)).top,
          greaterThan(tester.getRect(inNote).bottom));
    });
  }
}
