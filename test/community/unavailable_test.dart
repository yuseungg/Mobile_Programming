// 주인: D — 읽기가 실패했을 때 화면이 멈추지 않는지
//
// C의 저장소는 저장하지 않은 시의 대화를 읽으면 ConversationsLockedException을
// 던진다. FutureBuilder가 에러를 보지 않으면 스피너가 영원히 돈다.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yeobaek/app/strings.dart';
import 'package:yeobaek/data/models/public_conversation.dart';
import 'package:yeobaek/data/models/reading.dart';
import 'package:yeobaek/features/compare/comparison_screen.dart';
import 'package:yeobaek/features/community/community_detail_screen.dart';
import 'package:yeobaek/features/community/community_list_screen.dart';
import 'package:yeobaek/features/community/community_note_widgets.dart';
import 'package:yeobaek/features/community/locked_notice.dart';
import 'package:yeobaek/features/profile/profile_screen.dart';

import '../support/pump.dart';
import '../support/stub_reading_source.dart';

void main() {
  StubReadingSource throwing() => StubReadingSource(throwOnRead: true);

  testWidgets('S08 — 목록을 못 읽으면 안내가 나오고 스피너가 멈춘다', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: CommunityListScreen(source: throwing())),
    );
    await pumpUntilLoaded(tester);

    expect(find.byType(UnavailableNotice), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text(AppStrings.noticeUnavailable), findsOneWidget);
  });

  testWidgets('S09 — 대화를 못 읽으면 안내가 나온다', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: CommunityDetailScreen(
          conversationId: 'c1',
          source: throwing(),
        ),
      ),
    );
    await pumpUntilLoaded(tester);

    expect(find.byType(UnavailableNotice), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('S12 — 프로필을 못 읽으면 안내가 나온다', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: ProfileScreen(userId: 'user_1', source: throwing())),
    );
    await pumpUntilLoaded(tester);

    expect(find.byType(UnavailableNotice), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  // 안내만 띄우면 뒤로 가는 길밖에 없다. 네 화면 다 다시 시도할 수 있어야 한다
  // (태블릿 보고 2026-12-02 — S09가 안내만 띄웠다).
  testWidgets('네 화면 다 「다시 시도」로 다시 읽는다', (tester) async {
    // 망이 돌아왔을 때 돌려줄 대화를 둔다
    final source = StubReadingSource(
      throwOnRead: true,
      readings: const {'seosi': Reading(poemId: 'seosi', isSaved: true)},
      conversations: [
        PublicConversation(
          conversationId: 'c1',
          userId: 'user_1',
          poemId: 'seosi',
          firstWord: '낱말',
          summaryKo: '요약',
          summaryEn: 'Summary',
          interpretation: '해석',
          empathyCount: 3,
          createdAt: DateTime(2026, 11, 19),
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: CommunityDetailScreen(conversationId: 'c1', source: source),
      ),
    );
    await pumpUntilLoaded(tester);
    expect(find.text(AppStrings.noticeUnavailableAction), findsOneWidget);

    // 그사이 망이 돌아왔다 — 누르면 다시 읽어서 화면이 나온다
    source.throwOnRead = false;
    await tester.tap(find.text(AppStrings.noticeUnavailableAction));
    await tester.pump(); // 눌린 것이 setState로 반영되는 프레임
    await pumpUntilLoaded(tester);
    expect(find.byType(UnavailableNotice), findsNothing);
  });

  // 다시 시도했는데 또 실패하면? 저장소가 그 자리에서 던지면(오프라인 Firestore)
  // 새 Future가 FutureBuilder에 붙기 전에 에러로 끝나, 아무도 안 받은 에러로 보고된다.
  testWidgets('다시 시도가 또 실패해도 받지 않은 에러를 남기지 않는다', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: CommunityListScreen(source: throwing())),
    );
    await pumpUntilLoaded(tester);

    await tester.tap(find.text(AppStrings.noticeUnavailableAction));
    await tester.pump();
    await pumpUntilLoaded(tester);

    expect(tester.takeException(), isNull);
    expect(find.byType(UnavailableNotice), findsOneWidget);
  });

  // 오프라인으로 켠 앱은 칩 줄도 못 읽는다. 다시 시도가 목록만 다시 읽어서
  // 망이 돌아와도 칩 줄이 빈 채로 남았음 — 다른 시로 못 넘어감 (태블릿 12/04)
  testWidgets('S08 — 다시 시도하면 칩 줄도 다시 읽는다', (tester) async {
    final source = StubReadingSource(
      throwOnRead: true,
      readings: const {'seosi': Reading(poemId: 'seosi', isSaved: true)},
    );
    await tester.pumpWidget(
      MaterialApp(home: CommunityListScreen(source: source)),
    );
    await pumpUntilLoaded(tester);
    expect(find.byType(PoemChip), findsNothing);

    source.throwOnRead = false;
    await tester.tap(find.text(AppStrings.noticeUnavailableAction));
    await tester.pump();
    await pumpUntilLoaded(tester);
    expect(find.byType(UnavailableNotice), findsNothing);
    expect(find.byType(PoemChip), findsWidgets);
  });

  testWidgets('S12도 「다시 시도」가 있다', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: ProfileScreen(userId: 'user_1', source: throwing())),
    );
    await pumpUntilLoaded(tester);

    expect(find.text(AppStrings.noticeUnavailableAction), findsOneWidget);
  });

  testWidgets('S07도 「다시 시도」가 있다', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: ComparisonScreen(poemId: 'seosi', source: throwing())),
    );
    await pumpUntilLoaded(tester);

    expect(find.text(AppStrings.noticeUnavailableAction), findsOneWidget);
  });

  testWidgets('S08 — 이유를 단정하지 않는다 (잠금이라고 말하지 않는다)', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: CommunityListScreen(source: throwing())),
    );
    await pumpUntilLoaded(tester);

    // 네트워크 실패도 같은 자리로 오므로 "저장하면 열려요"라고 하면 거짓이 된다
    expect(find.text(AppStrings.communityLockedBody), findsNothing);
  });
}
