// S05 시 쪽지가 AI가 가리키는 행을 따라감 (A 위젯 · 태블릿 12/04)
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yeobaek/app/theme.dart';
import 'package:yeobaek/data/fakes/fake_data.dart';
import 'package:yeobaek/features/chat/chat_note_widgets.dart';

void main() {
  // AI가 가리키는 행(연필 점선)이 쪽지 밖이면 안 보였음 — The Road Not Taken 첫 질문이 20행을 짚는데
  // 쪽지는 1~5행에 머물러 있었음 (태블릿 12/04). 가리키는 행이 바뀌면 쪽지가 그 행까지 내려감
  testWidgets('가리키는 행이 바뀌면 시 쪽지가 그 행을 보여 줌', (tester) async {
    final poem = FakeData.poemById('theroadnottaken');
    int? pointing;
    late StateSetter setPointing;
    await tester.pumpWidget(MaterialApp(
      theme: buildAppTheme(),
      home: Scaffold(
        body: StatefulBuilder(builder: (context, setState) {
          setPointing = setState;
          return PinnedPoemSlip(poem: poem, pointingLine: pointing, maxHeight: 150);
        }),
      ),
    ));
    await tester.pumpAndSettle();

    setPointing(() => pointing = 20);
    await tester.pumpAndSettle();

    final slip = tester.getRect(find.byType(PinnedPoemSlip));
    final line = tester.getRect(find.widgetWithText(PoemSlipLine, poem.lines[19]));
    expect(line.top, greaterThanOrEqualTo(slip.top));
    expect(line.bottom, lessThanOrEqualTo(slip.bottom));
  });
}
