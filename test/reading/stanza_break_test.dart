// 주인: B — 연 구분이 행 번호를 차지하지 않는지 S04 노트에서 본다
// D가 #71에서 PoemView로 쓴 테스트를 옮김 (PoemView는 #77 뒤로 쓰는 화면이 없어서 지움)
//
// 이 파일이 막는 것: 연을 나누려고 `lines` 안에 빈 문자열을 다시 넣는 일.
// 그러면 그 빈 줄이 행 번호를 하나 차지해서, 서시의 마지막 행이 9행이 아니라
// 10행이 된다. 멈춘 행 · 근거 행 · 전문가 근거 · 모델에게 주는 행 번호가
// 그 아래로 전부 한 칸씩 밀린다.
// 쪽 나누기 쪽 번호 매기기는 test/reading/poem_pages_test.dart가 봄. 여기선 화면에 그린 걸 봄
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yeobaek/app/router.dart';
import 'package:yeobaek/app/theme.dart';
import 'package:yeobaek/data/fakes/fake_data.dart';
import 'package:yeobaek/data/repositories.dart';
import 'package:yeobaek/features/reading/reading_note_widgets.dart';
import 'package:yeobaek/features/reading/reading_screen.dart';

const _lastLine = '오늘 밤에도 별이 바람에 스치운다.';

// 서시가 한 쪽에 다 들어가는 크기로 (reading_note_test랑 같은 폰 + 상태바 · 내비게이션 바)
// 바를 안 두면 화면이 길게 잡혀서 촘촘한 노트로 바뀌고 서시가 두 쪽이 됨
Future<void> _openSeosi(WidgetTester tester) async {
  tester.view.physicalSize = const Size(390, 844) * 3;
  tester.view.devicePixelRatio = 3;
  tester.view.padding = const FakeViewPadding(top: 24 * 3, bottom: 48 * 3);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    theme: buildAppTheme(),
    onGenerateRoute: AppRouter.onGenerateRoute,
    home: const ReadingScreen(poemId: 'seosi'),
  ));
  await tester.pumpAndSettle();
}

/// 두 행 줄 칸의 위쪽끼리 거리
/// 글씨로 재면 안 됨 — 긴 행은 한 줄에 맞추려고 글씨를 줄여서 글씨 높이가 행마다 다름
double _gapBetween(WidgetTester tester, String above, String below) {
  return tester.getTopLeft(find.widgetWithText(NotePoemLine, below)).dy -
      tester.getTopLeft(find.widgetWithText(NotePoemLine, above)).dy;
}


void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    Repositories.useFakes();
  });

  testWidgets('서시는 1행부터 9행까지다 — 마지막 행이 9행', (tester) async {
    await _openSeosi(tester);

    expect(FakeData.poemById('seosi').lines, hasLength(9));
    final last = tester.widget<NotePoemLine>(find.widgetWithText(NotePoemLine, _lastLine));
    // 빈 줄이 다시 들어오면 여기가 10이 됨
    expect(last.lineNo, 9);

    await tester.tap(find.text(_lastLine));
    await tester.pumpAndSettle();
    expect(tester.widget<NotePoemLine>(find.widgetWithText(NotePoemLine, _lastLine)).isMarked, isTrue);
  });

  testWidgets('연 구분은 번호 없는 빈 자리로 그린다', (tester) async {
    await _openSeosi(tester);

    // 서시는 8행 뒤에서 연이 갈린다
    final atBreak = _gapBetween(tester, '걸어가야겠다.', _lastLine);
    final inStanza = _gapBetween(tester, '그리고 나한테 주어진 길을', '걸어가야겠다.');
    expect(atBreak, greaterThan(inStanza), reason: '8행 뒤에 연 구분이 보이지 않는다');
  });

  testWidgets('누를 수 있는 것은 행뿐이다 — 연 구분은 누르지 않는다', (tester) async {
    await _openSeosi(tester);

    // 빈 줄이 행으로 들어와 있으면 누를 수 있는 것이 10개가 된다
    expect(
      find.descendant(of: find.byType(NotePoemLine), matching: find.byType(InkWell)),
      findsNWidgets(9),
    );
  });
}
