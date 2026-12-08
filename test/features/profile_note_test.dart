// S12 선반 노트 디자인 (11/30) — 천 표지 책 한 권: 닉네임 · 읽은 날 · 펠트 뱃지
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yeobaek/app/strings.dart';
import 'package:yeobaek/app/theme.dart';
import 'package:yeobaek/data/fakes/fake_data.dart';
import 'package:yeobaek/data/repositories.dart';
import 'package:yeobaek/features/profile/badge_image.dart';
import 'package:yeobaek/features/profile/profile_note_widgets.dart';
import 'package:yeobaek/features/profile/profile_screen.dart';

import '../support/pump.dart';

Future<void> _open(WidgetTester tester, String userId,
    {Size size = const Size(600, 960)}) async {
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  tester.view.padding = const FakeViewPadding(top: 24 * 3, bottom: 48 * 3);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
      MaterialApp(theme: buildAppTheme(), home: ProfileScreen(userId: userId)));
  await pumpUntilLoaded(tester);
}

void main() {
  setUp(() => Repositories.useFakes(signedInUserId: FakeData.myUserId));

  testWidgets('내 선반 — 표지에 닉네임 · 읽은 날 · 뱃지, 아래에 이메일 연결', (tester) async {
    await _open(tester, FakeData.myUserId);
    final profile = await Repositories.user.fetchProfile(FakeData.myUserId);

    expect(find.text(AppStrings.profileMyTitle), findsOneWidget);
    expect(find.byType(ShelfBookCover), findsOneWidget);
    expect(find.text(profile.nickname), findsOneWidget);
    expect(find.text(AppStrings.profileReadDays(profile.totalReadingDays)),
        findsOneWidget);
    expect(find.byType(BadgeImage), findsNWidgets(profile.badgeIds.length));
    expect(find.text(AppStrings.profileEmailLinked), findsOneWidget);
    expect(find.text(AppStrings.profileShelfNote), findsOneWidget);
    expect(
      find.byWidgetPredicate((w) =>
          w is Image &&
          w.image is AssetImage &&
          (w.image as AssetImage).assetName == AppImages.bookCoverMine),
      findsOneWidget,
    );
  });

  testWidgets('남의 선반 — 제목에 닉네임, 이메일 연결은 없다', (tester) async {
    final other = FakeData.publicConversations
        .firstWhere((c) => c.userId != FakeData.myUserId)
        .userId;
    await _open(tester, other);
    final profile = await Repositories.user.fetchProfile(other);
    expect(find.text(AppStrings.profileOtherTitle(profile.nickname)),
        findsOneWidget);
    expect(find.text(AppStrings.profileEmailLinked), findsNothing);
    // 「당신의 생각」은 보는 사람 기준이라 남의 선반엔 맞지 않는다
    expect(find.text(AppStrings.profileShelfNote), findsNothing);
    expect(find.text(AppStrings.profileOtherShelfNote(profile.nickname)),
        findsOneWidget);
  });

  for (final size in const [Size(600, 960), Size(390, 844), Size(320, 640)]) {
    testWidgets('${size.width.toInt()} × ${size.height.toInt()}에서 넘치지 않는다', (tester) async {
      await _open(tester, FakeData.myUserId, size: size);
      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.byType(ShelfBookCover)).width,
          lessThanOrEqualTo(AppLayout.maxContentWidth));
    });
  }
}
