// S07 대조 노트 디자인 (11/29) — 내 해석은 노트 위 손글씨, 전문가 해석은 테이프로 붙인 종이
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yeobaek/app/strings.dart';
import 'package:yeobaek/app/theme.dart';
import 'package:yeobaek/data/fakes/fake_data.dart';
import 'package:yeobaek/features/compare/compare_note_widgets.dart';
import 'package:yeobaek/features/compare/comparison_screen.dart';
import 'package:yeobaek/shared/widgets/note_buttons.dart';
import 'package:yeobaek/shared/widgets/note_sheet.dart';

import '../support/pump.dart';
import '../support/stub_reading_source.dart';

Future<void> _open(WidgetTester tester, {Size size = const Size(600, 960)}) async {
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  tester.view.padding = const FakeViewPadding(top: 24 * 3, bottom: 48 * 3);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: buildAppTheme(),
      home: ComparisonScreen(
        poemId: 'seosi',
        source: StubReadingSource(
          readings: {'seosi': FakeData.myReadings['seosi']!},
          experts: {'seosi': FakeData.expertInterpretations['seosi']!},
        ),
      ),
    ),
  );
  await pumpUntilLoaded(tester);
}

void main() {
  testWidgets('제목은 「다른 읽기와 나란히」, 내 해석은 노트 위 파란 손글씨', (tester) async {
    await _open(tester);
    expect(find.textContaining(AppStrings.comparisonHeading), findsOneWidget);
    expect(find.byType(MyInterpretationNote), findsOneWidget);
    expect(find.byType(NoteSheet), findsOneWidget);

    final mine = tester.widget<Text>(
      find.text(FakeData.myReadings['seosi']!.interpretation),
    );
    expect(mine.style?.fontFamily, AppFonts.handwriting);
    expect(mine.style?.color, AppColors.myInk);
    expect(find.text(AppStrings.comparisonMine(const [6])), findsOneWidget);
  });

  testWidgets('전문가 해석은 종이 한 장씩, 테이프는 번갈아', (tester) async {
    await _open(tester);
    final papers = tester
        .widgetList<ExpertPaper>(find.byType(ExpertPaper, skipOffstage: false))
        .toList();
    expect(papers.length, FakeData.expertInterpretations['seosi']!.length);
    expect(papers.first.tapeOnRight, false);
    if (papers.length > 1) expect(papers[1].tapeOnRight, true);
  });

  testWidgets('아래에 창작 배경(글씨 단추) · 다른 사람의 대화(형광펜)', (tester) async {
    await _open(tester);
    expect(find.text(AppStrings.comparisonCreationBackground), findsOneWidget);
    expect(find.byType(HighlighterButton), findsOneWidget);
    expect(
      find.widgetWithText(FilledButton, AppStrings.comparisonGoCommunity),
      findsOneWidget,
    );

    await tester.tap(find.text(AppStrings.comparisonCreationBackground));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.comparisonCreationBackgroundTitle), findsOneWidget);
  });

  for (final size in const [Size(600, 960), Size(800, 1280), Size(390, 844), Size(320, 640)]) {
    testWidgets('${size.width.toInt()} × ${size.height.toInt()}에서 넘치지 않고 아래 단추가 화면 안에', (tester) async {
      await _open(tester, size: size);
      expect(tester.takeException(), isNull);
      final go = tester.getRect(find.byType(HighlighterButton));
      expect(go.bottom, lessThanOrEqualTo(size.height - 48 + 0.5));
      expect(tester.getRect(find.byType(NoteSheet)).width,
          lessThanOrEqualTo(AppLayout.maxContentWidth));
    });
  }
}
