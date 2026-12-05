// S07 「다른 사람의 대화 보기」를 누르면 방금 대조한 시가 골라진 S08이 열린다.
//
// 전에는 늘 오늘의 시(서시)가 골라져 있어서, 「진달래꽃」을 대조하고 눌러도
// 서시의 대화가 떴다 (태블릿 12/04).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yeobaek/app/router.dart';
import 'package:yeobaek/app/strings.dart';
import 'package:yeobaek/data/fakes/fake_data.dart';
import 'package:yeobaek/data/models/reading.dart';
import 'package:yeobaek/data/repositories.dart';
import 'package:yeobaek/features/community/community_list_screen.dart';
import 'package:yeobaek/features/community/community_note_widgets.dart';
import 'package:yeobaek/features/compare/comparison_screen.dart';

import '../support/pump.dart';
import '../support/stub_reading_source.dart';

bool _isSelected(WidgetTester tester, String poemId) => tester
    .widget<PoemChip>(find.widgetWithText(
        PoemChip, FakeData.poemById(poemId).title))
    .selected;

void main() {
  setUp(() => Repositories.useFakes(signedInUserId: FakeData.myUserId));

  testWidgets('S07에서 누르면 그 시가 골라진 S08', (tester) async {
    // 오늘의 시가 아닌 시로 — 오늘의 시면 고쳐지기 전에도 통과한다
    expect(FakeData.todayPoemId, isNot('jindallae'));

    await tester.pumpWidget(
      MaterialApp(
        onGenerateRoute: AppRouter.onGenerateRoute,
        home: ComparisonScreen(
          poemId: 'jindallae',
          source: StubReadingSource(
            readings: {
              'jindallae': const Reading(
                poemId: 'jindallae',
                interpretation: '떠나는 건 님이고 남는 건 나다.',
                evidenceLines: [1],
                isSaved: true,
              ),
            },
            experts: {
              // 가짜 데이터엔 서시 전문가 해석만 있음 — 여기선 단추만 보면 돼서 그걸 씀
              'jindallae': FakeData.expertInterpretations['seosi']!,
            },
          ),
        ),
      ),
    );
    await pumpUntilLoaded(tester);

    await tester.tap(find.text(AppStrings.comparisonGoCommunity));
    await tester.pumpAndSettle();
    await pumpUntilLoaded(tester);

    expect(find.byType(CommunityListScreen), findsOneWidget);
    expect(_isSelected(tester, 'jindallae'), isTrue);
    expect(_isSelected(tester, FakeData.todayPoemId), isFalse);
  });

  testWidgets('시를 안 넘기면 전처럼 오늘의 시', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: CommunityListScreen()),
    );
    await pumpUntilLoaded(tester);

    expect(_isSelected(tester, FakeData.todayPoemId), isTrue);
  });
}
