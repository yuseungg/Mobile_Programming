// 주인: D — 뱃지 이미지와 누락 시 대체 표시
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yeobaek/features/profile/badge_image.dart';

Future<void> pumpBadge(WidgetTester tester, String poemId,
    {double size = 72}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(body: BadgeImage(poemId: poemId, size: size)),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  test('에셋 경로 규칙', () {
    expect(BadgeImage.assetPathFor('seosi'), 'assets/badges/seosi.png');
  });

  // 11/30부터 서시 · 진달래꽃 · 봄은 고양이로다 · The Road Not Taken은 뱃지 그림이 있다.
  // 그림이 빠졌을 때 어떤 아이콘으로 대신하는지는 규칙으로 확인한다
  test('그림이 없으면 그 시를 닮은 아이콘으로 대신한다', () {
    expect(BadgeImage.fallbackIconFor('seosi'), Icons.star_rounded);
    expect(BadgeImage.fallbackIconFor('jindallae'), Icons.local_florist_rounded);
    expect(BadgeImage.fallbackIconFor('bomgoyangi'), Icons.pets_rounded);
    expect(BadgeImage.fallbackIconFor('theroadnottaken'), Icons.call_split_rounded);
  });

  testWidgets('모르는 시도 깨지지 않는다', (tester) async {
    await pumpBadge(tester, 'unknown_poem');
    expect(find.byIcon(Icons.auto_awesome_rounded), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('크기를 따른다', (tester) async {
    await pumpBadge(tester, 'seosi', size: 48);
    final box = tester.getSize(find.byType(BadgeImage));
    expect(box.width, 48);
    expect(box.height, 48);
  });
}
