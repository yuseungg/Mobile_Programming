// S07 대조 노트 디자인 (11/29) — 내 해석은 노트 위 손글씨, 전문가 해석은 테이프로 붙인 종이
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yeobaek/app/language.dart';
import 'package:yeobaek/app/strings.dart';
import 'package:yeobaek/app/theme.dart';
import 'package:yeobaek/data/fakes/fake_data.dart';
import 'package:yeobaek/data/models/reading.dart';
import 'package:yeobaek/features/compare/compare_note_widgets.dart';
import 'package:yeobaek/features/compare/comparison_screen.dart';
import 'package:yeobaek/shared/widgets/language_toggle.dart';
import 'package:yeobaek/shared/widgets/note_buttons.dart';
import 'package:yeobaek/shared/widgets/note_sheet.dart';

import '../support/pump.dart';
import '../support/stub_reading_source.dart';

Future<void> _open(WidgetTester tester,
    {Size size = const Size(600, 960), Reading? reading}) async {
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
          readings: {'seosi': reading ?? FakeData.myReadings['seosi']!},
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

    final mine = tester
        .widgetList<Text>(find.descendant(
          of: find.byType(MyInterpretationNote),
          matching: find.byType(Text),
        ))
        .where((t) => t.style?.fontFamily == AppFonts.handwriting);
    expect(mine, isNotEmpty);
    expect(mine.first.style?.color, AppColors.myInk);
    expect(find.text(AppStrings.comparisonMine(const [6])), findsOneWidget);
  });

  testWidgets('짧은 해석은 한 쪽 — 넘기기 단추 없음', (tester) async {
    await _open(tester,
        reading: const Reading(
            poemId: 'seosi', interpretation: '짧은 해석', evidenceLines: [6], isSaved: true));
    expect(find.text('짧은 해석'), findsOneWidget);
    expect(find.text(AppStrings.pageNext), findsNothing);
  });

  testWidgets('노트보다 긴 해석은 쪽을 나누고 「다음 쪽」으로 넘긴다', (tester) async {
    final long = List.generate(30, (i) => '${i + 1}번째 줄').join('\n');
    await _open(tester,
        reading: Reading(
            poemId: 'seosi', interpretation: long, evidenceLines: const [6], isSaved: true));
    expect(find.text('1번째 줄'), findsOneWidget);
    expect(find.text('30번째 줄'), findsNothing);
    expect(find.text(AppStrings.pageNext), findsOneWidget);

    // 노트 높이는 쪽 수와 상관없이 그대로 — 한 쪽 줄 수만큼
    final h = tester.getSize(find.byType(MyInterpretationNote)).height;
    await tester.tap(find.text(AppStrings.pageNext));
    await tester.pumpAndSettle();
    expect(find.text('1번째 줄'), findsNothing);
    expect(tester.getSize(find.byType(MyInterpretationNote)).height, h);
  });

  // 줄 나눌 땐 글자 간격 없이 재고, 그릴 땐 테마 본문 간격(0.25)이 붙어서 줄 끝 글자가 잘렸음
  // (레노버 12/04 진달래꽃 「... feels lik」)
  testWidgets('내 해석 줄 끝 글자가 잘리지 않는다', (tester) async {
    await _open(tester,
        reading: Reading(poemId: 'seosi',
            interpretation: 'Saying I will not cry even if I die feels like the opposite. ' * 3,
            evidenceLines: const [6], isSaved: true));
    var checked = 0;
    for (final e in find.descendant(of: find.byType(MyInterpretationNote), matching: find.byType(RichText)).evaluate()) {
      final p = e.renderObject! as RenderParagraph;
      if (p.text.style?.fontFamily != AppFonts.handwriting) continue;
      checked++;
      expect(p.getMaxIntrinsicWidth(double.infinity), lessThanOrEqualTo(p.size.width + 0.01));
    }
    expect(checked, greaterThan(1));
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
    expect(find.text(FakeData.poems.first.creationBackground), findsOneWidget);
  });

  // EN인데 창작 배경만 한국어로 떴음 (레노버 12/04)
  testWidgets('EN이면 창작 배경도 영어', (tester) async {
    appLanguage.value = AppLanguage.en;
    await _open(tester);
    await tester.tap(find.text(AppStrings.comparisonCreationBackground));
    await tester.pumpAndSettle();
    final seosi = FakeData.poems.firstWhere((p) => p.poemId == 'seosi');
    expect(find.text(seosi.creationBackgroundEn!), findsOneWidget);
    expect(find.text(seosi.creationBackground), findsNothing);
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

  testWidgets('KR / EN 버튼이 없다 — AI가 비교 문장을 쓰는 화면 (불러오는 중에도)', (tester) async {
    tester.view.physicalSize = const Size(600, 960) * 3;
    tester.view.devicePixelRatio = 3;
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
    await tester.pump(); // 아직 불러오는 중
    expect(find.byType(LanguageToggle), findsNothing);
    await pumpUntilLoaded(tester);
    expect(find.byType(LanguageToggle), findsNothing);
  });
}
