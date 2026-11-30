// 주인: D — 연 구분이 행 번호를 차지하지 않는지 본다 (PoemView는 B의 위젯)
//
// 이 파일이 막는 것: 연을 나누려고 `lines` 안에 빈 문자열을 다시 넣는 일.
// 그러면 그 빈 줄이 행 번호를 하나 차지해서, 서시의 마지막 행이 9행이 아니라
// 10행이 된다. 멈춘 행 · 근거 행 · 전문가 근거 · 모델에게 주는 행 번호가
// 그 아래로 전부 한 칸씩 밀린다.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yeobaek/data/fakes/fake_data.dart';
import 'package:yeobaek/shared/widgets/poem_view.dart';

void main() {
  final seosi = FakeData.poemById('seosi');

  Future<void> pumpSeosi(WidgetTester tester) {
    return tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PoemView(poem: seosi, showLineNumbers: true, onLineTap: (_) {}),
        ),
      ),
    );
  }

  /// 두 행 사이의 빈 자리 높이
  double gapBetween(WidgetTester tester, String above, String below) {
    return tester.getTopLeft(find.text(below)).dy -
        tester.getBottomLeft(find.text(above)).dy;
  }

  testWidgets('서시는 1행부터 9행까지다 — 10행은 없다', (tester) async {
    await pumpSeosi(tester);

    for (var lineNo = 1; lineNo <= 9; lineNo++) {
      expect(find.text('$lineNo'), findsOneWidget, reason: '$lineNo행 번호가 없다');
    }
    // 빈 줄이 다시 들어오면 마지막 행이 10행이 되어 여기서 잡힌다
    expect(find.text('10'), findsNothing);
    expect(seosi.lines, hasLength(9));
  });

  testWidgets('연 구분은 번호 없는 빈 자리로 그린다', (tester) async {
    await pumpSeosi(tester);

    // 서시는 8행 뒤에서 연이 갈린다
    final atBreak = gapBetween(tester, '걸어가야겠다.', '오늘 밤에도 별이 바람에 스치운다.');
    final inStanza = gapBetween(tester, '그리고 나한테 주어진 길을', '걸어가야겠다.');
    expect(atBreak, greaterThan(inStanza), reason: '8행 뒤에 연 구분이 보이지 않는다');
  });

  testWidgets('누를 수 있는 것은 행뿐이다 — 연 구분은 누르지 않는다', (tester) async {
    await pumpSeosi(tester);

    // 빈 줄이 행으로 들어와 있으면 누를 수 있는 것이 10개가 된다
    expect(find.byType(InkWell), findsNWidgets(9));
  });
}
