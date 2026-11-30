// S13 안내 노트 디자인 (11/30) — 세로 「여백」 · 마음에 남은 줄 · 지금까지 · 흰 붓 자국
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yeobaek/app/language.dart';
import 'package:yeobaek/app/strings.dart';
import 'package:yeobaek/app/theme.dart';
import 'package:yeobaek/data/repositories.dart';
import 'package:yeobaek/features/auth/auth_note_widgets.dart';
import 'package:yeobaek/features/intro/intro_screen.dart';
import 'package:yeobaek/shared/widgets/note_buttons.dart';

Future<void> _open(WidgetTester tester, {Size size = const Size(600, 960)}) async {
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    theme: buildAppTheme(),
    // 30초 자동 넘김은 이 테스트와 상관없다 — 길게
    home: const IntroScreen(autoAdvance: Duration(hours: 1)),
  ));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => Repositories.useFakes());

  testWidgets('첫 칸은 S01과 같은 세로 「여백」, 화면 가운데', (tester) async {
    await _open(tester);
    final title = find.byType(VerticalTitle);
    expect(title, findsOneWidget);
    expect(find.text('여\n백'), findsOneWidget);
    final center = tester.getCenter(title);
    expect(center.dx, closeTo(300, 40));
  });

  testWidgets('EN에서도 제목은 「여백」, 부제만 돌려 쓴다', (tester) async {
    appLanguage.value = AppLanguage.en;
    addTearDown(() => appLanguage.value = AppLanguage.ko);
    await _open(tester);
    expect(find.text('여\n백'), findsOneWidget);
    expect(find.byType(RotatedBox), findsOneWidget);
  });

  testWidgets('끝 칸의 「시 읽으러 가기」는 흰 붓 자국 (속은 FilledButton)', (tester) async {
    await _open(tester);
    final start = find.widgetWithText(FilledButton, AppStrings.introStart);
    await tester.scrollUntilVisible(start, 400,
        scrollable: find.byType(Scrollable).first);
    expect(tester.widget<HighlighterButton>(find.byType(HighlighterButton)).image,
        AppImages.brushWhite);
  });

  for (final size in const [Size(600, 960), Size(390, 844), Size(320, 640)]) {
    testWidgets('${size.width.toInt()} × ${size.height.toInt()}에서 넘치지 않는다', (tester) async {
      await _open(tester, size: size);
      expect(tester.takeException(), isNull);
    });
  }
}
