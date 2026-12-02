// S08 · S09 노트 디자인 (11/29) — 테이프 붙인 종이 카드 · 동그라미 친 첫 낱말 · 노트 위 해석
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yeobaek/app/strings.dart';
import 'package:yeobaek/app/theme.dart';
import 'package:yeobaek/data/fakes/fake_data.dart';
import 'package:yeobaek/data/repositories.dart';
import 'package:yeobaek/features/community/community_detail_screen.dart';
import 'package:yeobaek/features/community/community_list_screen.dart';
import 'package:yeobaek/features/community/community_note_widgets.dart';
import 'package:yeobaek/shared/widgets/note_sheet.dart';

import '../support/pump.dart';

void _setSize(WidgetTester tester, Size size) {
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  tester.view.padding = const FakeViewPadding(top: 24 * 3, bottom: 48 * 3);
  addTearDown(tester.view.reset);
}

Future<void> _openList(WidgetTester tester, {Size size = const Size(600, 960)}) async {
  _setSize(tester, size);
  await tester.pumpWidget(
      MaterialApp(theme: buildAppTheme(), home: const CommunityListScreen()));
  await pumpUntilLoaded(tester);
}

Future<void> _openDetail(WidgetTester tester, {Size size = const Size(600, 960)}) async {
  _setSize(tester, size);
  await tester.pumpWidget(MaterialApp(
      theme: buildAppTheme(),
      home: const CommunityDetailScreen(conversationId: 'post_1')));
  await pumpUntilLoaded(tester);
}

void main() {
  setUp(() => Repositories.useFakes(signedInUserId: FakeData.myUserId));

  group('S08 대화 목록', () {
    testWidgets('대화는 종이 카드, 첫 낱말은 동그라미, 해석은 손글씨', (tester) async {
      await _openList(tester);
      expect(find.byType(ConversationCard), findsWidgets);
      expect(find.byType(CardPaper), findsWidgets);
      expect(find.byType(CircledWord), findsWidgets);
      expect(find.textContaining('#'), findsNothing); // # 꼬리표 대신 동그라미

      final post = FakeData.publicConversations.first;
      final interpretation = tester.widget<Text>(find.text(post.interpretation));
      expect(interpretation.style?.fontFamily, AppFonts.handwriting);
    });

    testWidgets('공감 수(하트)는 카드 머리 줄 오른쪽 끝', (tester) async {
      await _openList(tester);
      final hearts = find.byIcon(Icons.favorite_border);
      expect(hearts, findsWidgets); // 카드가 하나도 안 뜨면 아래 반복이 그냥 통과해 버림 (D 리뷰 #90)
      for (var i = 0; i < hearts.evaluate().length; i++) {
        final row = find.ancestor(of: hearts.at(i), matching: find.byType(Row)).first;
        final count = find.descendant(of: row, matching: find.byType(Text)).last;
        expect(tester.getRect(count).right, closeTo(tester.getRect(row).right, 0.5));
      }
    });

    testWidgets('고른 시 칩은 올리브, 안 열린 시는 자물쇠', (tester) async {
      await _openList(tester);
      final chips = tester.widgetList<ChoiceChip>(find.byType(ChoiceChip)).toList();
      final selected = chips.firstWhere((c) => c.selected);
      expect(selected.selectedColor, AppColors.chipSelected);
      expect(find.byIcon(Icons.lock_outline), findsWidgets);
    });

    for (final size in const [Size(600, 960), Size(390, 844), Size(320, 640)]) {
      testWidgets('${size.width.toInt()} × ${size.height.toInt()}에서 넘치지 않는다', (tester) async {
        await _openList(tester, size: size);
        expect(tester.takeException(), isNull);
        expect(tester.getRect(find.byType(ConversationCard).first).width,
            lessThanOrEqualTo(AppLayout.maxContentWidth));
      });
    }
  });

  group('S09 한 사람의 대화', () {
    testWidgets('제목 · 네 칸 · 형광펜 근거 · 노트 위 해석 · 대화 기록 · 공감', (tester) async {
      await _openDetail(tester);
      expect(find.textContaining(AppStrings.communityDetailHeading), findsOneWidget);
      expect(find.text(AppStrings.communityDetailFirstWord), findsOneWidget);
      expect(find.text(AppStrings.communityDetailSummary), findsOneWidget);
      expect(find.text(AppStrings.communityDetailInterpretation), findsOneWidget);
      expect(find.text(AppStrings.communityDetailTranscript), findsOneWidget);

      expect(find.byType(CircledWord), findsOneWidget);
      expect(find.byType(ConversationFlowCard), findsOneWidget);
      expect(find.text(AppStrings.communityDetailEvidenceLabel), findsOneWidget);
      // 노트 두 장 — 3 해석, 4 대화 기록
      expect(find.byType(NoteSheet), findsNWidgets(2));

      final post = FakeData.publicConversations.first;
      final interpretation = tester.widget<Text>(find.text(post.interpretation));
      expect(interpretation.style?.fontFamily, AppFonts.handwriting);
      expect(find.text(AppStrings.communityDetailEmpathyCount(post.empathyCount)),
          findsOneWidget);
    });

    for (final size in const [Size(600, 960), Size(390, 844), Size(320, 640)]) {
      testWidgets('${size.width.toInt()} × ${size.height.toInt()}에서 넘치지 않는다', (tester) async {
        await _openDetail(tester, size: size);
        expect(tester.takeException(), isNull);
        for (final sheet in tester.widgetList(find.byType(NoteSheet))) {
          expect(tester.getRect(find.byWidget(sheet)).width,
              lessThanOrEqualTo(AppLayout.maxContentWidth));
        }
      });
    }
  });
}
