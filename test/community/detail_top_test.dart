// 주인: D — S09 대화가 짧아도 위에서부터 (태블릿 12/04)
//
// 가운데 한 폭으로 두려고 Center를 썼는데, 내용이 화면보다 짧으면 세로로도 가운데로
// 가서 제목 위가 휑하게 비었다. 긴 대화는 위에서 시작해서 카드마다 자리가 달랐다.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yeobaek/data/models/public_conversation.dart';
import 'package:yeobaek/data/models/reading.dart';
import 'package:yeobaek/features/community/community_detail_screen.dart';

import '../support/pump.dart';
import '../support/stub_reading_source.dart';

void main() {
  testWidgets('짧은 대화도 화면 위에서 시작한다 — 600 × 1006', (tester) async {
    tester.view.physicalSize = const Size(600, 1006) * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final source = StubReadingSource(
      readings: const {'seosi': Reading(poemId: 'seosi', isSaved: true)},
      conversations: [
        PublicConversation(
          conversationId: 'c1',
          userId: 'user_1',
          poemId: 'seosi',
          firstWord: '별',
          summaryKo: '짧은 요약',
          summaryEn: 'Short',
          interpretation: '짧은 해석',
          empathyCount: 0,
          createdAt: DateTime(2026, 11, 18),
        ),
      ],
    );
    await tester.pumpWidget(MaterialApp(
      home: CommunityDetailScreen(conversationId: 'c1', source: source),
    ));
    await pumpUntilLoaded(tester);

    final page = tester.getRect(find.byType(SingleChildScrollView));
    final appBar = tester.getRect(find.byType(AppBar));
    expect(page.top, lessThanOrEqualTo(appBar.bottom + 0.5));
  });
}
