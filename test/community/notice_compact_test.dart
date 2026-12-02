// 주인: D — 글 흐름 안에 들어가는 안내 (compact)
//
// 안내가 화면 가운데에 혼자 뜨는 자리(S07 · S09 · S12)와 글 흐름 안에 들어가는
// 자리(S04 읽기 · S08 목록)는 쓸 수 있는 높이가 다르다. 글 흐름 안에서 기본
// 크기를 쓰면 아래에 올 것을 밀어내서, 360×640 폰에서는 「다시 시도」가 화면
// 밖으로 내려갔다 (#87 리뷰에서 잰 값: Offset(180.0, 820.5), 화면 높이 640).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yeobaek/data/models/reading.dart';
import 'package:yeobaek/features/community/community_detail_screen.dart';
import 'package:yeobaek/features/community/community_list_screen.dart';
import 'package:yeobaek/features/community/locked_notice.dart';

import '../support/pump.dart';
import '../support/stub_reading_source.dart';

void main() {
  StubReadingSource throwing() => StubReadingSource(throwOnRead: true);

  Future<double> heightOf(WidgetTester tester, Widget notice) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: SingleChildScrollView(child: notice)),
    ));
    await tester.pump();
    return tester.getSize(find.byWidget(notice)).height;
  }

  testWidgets('못 불러옴 안내가 기본보다 낮다', (tester) async {
    final tall = await heightOf(tester, const UnavailableNotice());
    final short =
        await heightOf(tester, const UnavailableNotice(compact: true));

    expect(short, lessThan(tall));
    // 병아리 48 + 위아래 여백 64 → 100쯤 줄어든다
    expect(tall - short, greaterThan(90));
  });

  testWidgets('잠금 안내도 같이 낮아진다', (tester) async {
    final tall = await heightOf(tester, const LockedNotice(poemId: 'seosi'));
    final short = await heightOf(
        tester, const LockedNotice(poemId: 'seosi', compact: true));

    expect(tall - short, greaterThan(90));
  });

  testWidgets('S08 못 불러옴 안내는 compact다', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: CommunityListScreen(source: throwing())),
    );
    await pumpUntilLoaded(tester);

    expect(
      tester.widget<UnavailableNotice>(find.byType(UnavailableNotice)).compact,
      isTrue,
    );
  });

  // 같은 테스트에서 source만 바꿔 다시 밀면 State가 남아 옛 source를 계속 쓴다
  // (_source는 late final이다) — 그래서 잠금은 따로 띄운다.
  testWidgets('S08 잠금 안내도 compact다', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: CommunityListScreen(
          source: StubReadingSource(
            readings: const {'seosi': Reading(poemId: 'seosi')},
          ),
        ),
      ),
    );
    await pumpUntilLoaded(tester);

    expect(
      tester.widget<LockedNotice>(find.byType(LockedNotice)).compact,
      isTrue,
    );
  });

  // 화면 가운데에 혼자 뜨는 자리는 그대로 큰 병아리다
  testWidgets('S09는 기본 크기를 쓴다', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home:
            CommunityDetailScreen(conversationId: 'c1', source: throwing()),
      ),
    );
    await pumpUntilLoaded(tester);
    expect(
      tester.widget<UnavailableNotice>(find.byType(UnavailableNotice)).compact,
      isFalse,
    );
  });
}
