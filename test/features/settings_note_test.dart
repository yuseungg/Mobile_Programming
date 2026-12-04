// S10 · S11 노트 디자인 (11/30) — 가는 줄 표 · 연필 동그라미 · 노란 붓 자국 버튼
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yeobaek/app/theme.dart';
import 'package:yeobaek/data/repositories.dart';
import 'package:yeobaek/data/settings_options.dart';
import 'package:yeobaek/features/settings/settings_edit_screen.dart';
import 'package:yeobaek/features/settings/settings_note_widgets.dart';
import 'package:yeobaek/features/settings/settings_screen.dart';
import 'package:yeobaek/shared/widgets/note_buttons.dart';

import '../support/pump.dart';

Future<void> _open(WidgetTester tester, Widget screen,
    {Size size = const Size(600, 960)}) async {
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  tester.view.padding = const FakeViewPadding(top: 24 * 3, bottom: 48 * 3);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(theme: buildAppTheme(), home: screen));
  await pumpUntilLoaded(tester);
}

void main() {
  setUp(() => Repositories.useFakes());

  testWidgets('S10 — 네 줄 표, 노란 붓 자국 「설정 바꾸기」', (tester) async {
    await _open(tester, const SettingsScreen());
    expect(find.byType(SettingsRow), findsNWidgets(4));
    final button = tester.widget<HighlighterButton>(find.byType(HighlighterButton));
    expect(button.image, AppImages.brushYellow);
  });

  testWidgets('S11 — 고른 모델 · 말투에만 연필 동그라미, 누르면 옮겨 간다', (tester) async {
    await _open(tester, const SettingsEditScreen());
    // 질문 · 비교 모델에 하나씩, 말투에 하나
    bool circled(Finder f) => tester.widget<PencilCircle>(
        find.ancestor(of: f, matching: find.byType(PencilCircle))).circled;

    final options = tester.widgetList<ModelOption>(find.byType(ModelOption)).toList();
    expect(options.length, modelOptions.length * 2);
    expect(options.where((o) => o.selected).length, 2);

    // 모델이 셋이라 말투 칸은 아래에 있어서 아직 안 그려졌을 수 있음 — 내려서 찾음
    final gentle = find.text('부드럽게');
    await tester.scrollUntilVisible(gentle, 200, scrollable: find.byType(Scrollable).first);
    expect(circled(gentle), isFalse);
    await tester.tap(gentle);
    await tester.pump();
    expect(circled(gentle), isTrue);
    expect(circled(find.text('담백하게')), isFalse);

    // 바뀐 게 생겼으니 저장이 켜진다
    final save = tester.widget<HighlighterButton>(find.byType(HighlighterButton));
    expect(save.image, AppImages.brushYellow);
    expect(save.onPressed, isNotNull);
  });

  for (final size in const [Size(600, 960), Size(390, 844), Size(320, 640)]) {
    testWidgets('${size.width.toInt()} × ${size.height.toInt()}에서 S10 · S11이 넘치지 않는다', (tester) async {
      await _open(tester, const SettingsScreen(), size: size);
      expect(tester.takeException(), isNull);
      await _open(tester, const SettingsEditScreen(), size: size);
      expect(tester.takeException(), isNull);
    });
  }
}
