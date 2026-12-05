// S06 내 해석 노트 디자인 (11/29) — 확인한 줄 쪽지 · 노트 위 손글씨 · 공개 네모 칸 · 형광펜 저장
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yeobaek/app/strings.dart';
import 'package:yeobaek/app/theme.dart';
import 'package:yeobaek/data/fakes/fake_data.dart';
import 'package:yeobaek/data/repositories.dart';
import 'package:yeobaek/features/save/save_note_widgets.dart';
import 'package:yeobaek/features/save/save_screen.dart';
import 'package:yeobaek/shared/widgets/language_toggle.dart';
import 'package:yeobaek/shared/widgets/lined_note.dart';
import 'package:yeobaek/shared/widgets/note_buttons.dart';
import 'package:yeobaek/shared/widgets/note_sheet.dart';

Future<void> _open(WidgetTester tester, String poemId,
    {Size size = const Size(600, 960)}) async {
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  tester.view.padding = const FakeViewPadding(top: 24 * 3, bottom: 48 * 3);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
      MaterialApp(theme: buildAppTheme(), home: SaveScreen(poemId: poemId)));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    Repositories.useFakes(signedInUserId: FakeData.myUserId);
  });

  testWidgets('확인한 줄은 형광펜 쪽지, 해석은 노트 위 파란 손글씨', (tester) async {
    await _open(tester, 'seosi'); // 가짜 데이터: 6행 근거로 저장한 시
    expect(find.byType(EvidenceSlip), findsOneWidget);
    expect(find.text(AppStrings.saveEvidenceLabel), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(EvidenceSlip),
        matching: find.byWidgetPredicate(
          (w) =>
              w is Image &&
              w.image is AssetImage &&
              (w.image as AssetImage).assetName == AppImages.highlighter,
        ),
      ),
      findsOneWidget,
    );

    expect(find.byType(NoteSheet), findsOneWidget);
    expect(find.byType(LinedNote), findsOneWidget);
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.style?.fontFamily, AppFonts.handwriting);
    expect(field.style?.color, AppColors.myInk);
    expect(field.controller!.text, FakeData.myReadings['seosi']!.interpretation);
  });

  testWidgets('#71 전 기록의 시 밖 행 번호는 빼고 그린다 — 멈추지 않는다', (tester) async {
    final old = FakeData.myReadings['seosi']!;
    await Repositories.reading.saveProgress(
      FakeData.myUserId,
      old.copyWith(evidenceLines: [6, 10]), // 서시는 이제 9행까지
    );
    await _open(tester, 'seosi');
    expect(tester.takeException(), isNull);
    expect(find.byType(EvidenceSlip), findsOneWidget);
    final slip = tester.widget<EvidenceSlip>(find.byType(EvidenceSlip));
    expect(slip.lines, [6]);
  });

  testWidgets('근거 행이 없으면 쪽지 없이 내 말로 초안', (tester) async {
    await _open(tester, 'jindallae');
    expect(find.byType(EvidenceSlip), findsNothing);
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.controller!.text, '떠나는 건 님이고 남는 건 나 같아요.');
  });

  testWidgets('공개는 네모 칸, 저장은 형광펜 (속은 FilledButton)', (tester) async {
    await _open(tester, 'jindallae');
    expect(find.byType(CheckboxListTile), findsOneWidget);
    expect(find.text(AppStrings.savePublicLabel), findsOneWidget);
    expect(find.byType(HighlighterButton), findsOneWidget);
    expect(find.widgetWithText(FilledButton, AppStrings.saveButton), findsOneWidget);

    await tester.tap(find.byType(CheckboxListTile));
    await tester.pump();
    expect(tester.widget<CheckboxListTile>(find.byType(CheckboxListTile)).value, true);
  });

  for (final size in const [Size(600, 960), Size(800, 1280), Size(390, 844), Size(360, 640)]) {
    testWidgets('${size.width.toInt()} × ${size.height.toInt()}에서 넘치지 않고 저장이 화면 안에', (tester) async {
      await _open(tester, 'seosi', size: size);
      expect(tester.takeException(), isNull);
      final save = tester.getRect(find.byType(HighlighterButton));
      expect(save.bottom, lessThanOrEqualTo(size.height - 48 + 0.5));
      expect(tester.getRect(find.byType(NoteSheet)).width,
          lessThanOrEqualTo(AppLayout.maxContentWidth));
    });
  }

  testWidgets('KR / EN 버튼이 없다 — 저장하며 AI가 요약을 쓰는 화면', (tester) async {
    await _open(tester, 'seosi');
    expect(find.byType(LanguageToggle), findsNothing);
  });
}
