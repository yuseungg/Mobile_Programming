// 주인: B — S06 초안을 모델이 내 말만 가지고 다듬음 (#64)
// 모델 초안은 그대로 저장 못 하고 고쳐야 저장됨. 못 쓰거나 늦으면 모은 말 그대로
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yeobaek/app/strings.dart';
import 'package:yeobaek/data/fakes/fake_data.dart';
import 'package:yeobaek/data/repositories.dart';
import 'package:yeobaek/features/save/save_screen.dart';
import 'package:yeobaek/writers/draft_writer.dart';
import 'package:yeobaek/writers/summary_writer.dart';

// 정해 둔 글 돌려주는 초안 작성기. 뭘 받았는지도 남김
class _DraftWriter implements DraftWriter {
  _DraftWriter(this.text, {this.isFallback = false, this.delay = Duration.zero});

  final String text;
  final bool isFallback;
  final Duration delay;
  DraftRequest? got;

  @override
  Future<DraftText> write(DraftRequest request) async {
    got = request;
    await Future<void>.delayed(delay);
    return DraftText(text, isFallback: isFallback);
  }
}

// 답이 영영 안 오는 요약기
class _NeverSummaryWriter implements SummaryWriter {
  @override
  Future<SummaryText> write(SummaryRequest request) => Completer<SummaryText>().future;
}

void main() {
  // 진달래꽃 가짜 기록에서 내가 한 말은 이거 하나
  const myWords = '떠나는 건 님이고 남는 건 나 같아요.';

  setUp(() {
    Repositories.useFakes();
    SharedPreferences.setMockInitialValues({});
  });

  Widget saveApp(DraftWriter writer, {String poemId = 'jindallae'}) {
    return MaterialApp(home: SaveScreen(poemId: poemId, draftWriter: writer));
  }

  String fieldText(WidgetTester tester) {
    TextField field = tester.widget(find.byType(TextField));
    return field.controller!.text;
  }

  VoidCallback? saveTap(WidgetTester tester) {
    FilledButton button = tester.widget(find.widgetWithText(FilledButton, AppStrings.saveButton));
    return button.onPressed;
  }

  testWidgets('모델 초안이 칸에 들어오고, 그대로는 저장 못 하고 고치면 저장됨', (tester) async {
    _DraftWriter writer = _DraftWriter('나는 떠나는 건 님이고 남는 건 나라고 봤어요.');
    await tester.pumpWidget(saveApp(writer));
    await tester.pumpAndSettle();

    expect(writer.got!.conversation, isNotEmpty);
    expect(writer.got!.myWords, contains(myWords)); // 내 말이 재료로 감
    // 「4행」이 무슨 줄인지 알게 시 원문 · 근거 행도 같이 감
    expect(writer.got!.poemLines, FakeData.poemById('jindallae').lines);
    expect(writer.got!.evidenceLines, FakeData.myReadings['jindallae']!.evidenceLines);
    expect(fieldText(tester), '나는 떠나는 건 님이고 남는 건 나라고 봤어요.');
    expect(find.text(AppStrings.saveDraftWrittenNotice), findsOneWidget);
    expect(saveTap(tester), isNull);
    expect(find.text(AppStrings.saveEditToSave), findsOneWidget); // 왜 안 눌리는지 단추 위에

    await tester.enterText(find.byType(TextField), '떠나는 건 님이고 남는 건 나다.');
    await tester.pump();
    expect(saveTap(tester), isNotNull);
    expect(find.text(AppStrings.saveEditToSave), findsNothing);
  });

  testWidgets('초안 쓰는 동안은 진행 막대 뜨고 칸 · 저장 막힘, 그동안 모은 말 보임', (tester) async {
    _DraftWriter writer = _DraftWriter('초안', delay: const Duration(seconds: 3));
    await tester.pumpWidget(saveApp(writer));
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(find.text(AppStrings.saveDrafting), findsOneWidget);
    TextField field = tester.widget(find.byType(TextField));
    expect(field.readOnly, true);
    expect(saveTap(tester), isNull);
    expect(fieldText(tester), myWords);

    await tester.pump(const Duration(seconds: 3));
    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(fieldText(tester), '초안');
  });

  testWidgets('모델이 못 쓰면(isFallback) 모은 말 그대로 두고 바로 저장 가능', (tester) async {
    await tester.pumpWidget(saveApp(_DraftWriter('사실 문장', isFallback: true)));
    await tester.pumpAndSettle();

    expect(fieldText(tester), myWords);
    expect(find.text(AppStrings.saveDraftNotice), findsOneWidget);
    expect(saveTap(tester), isNotNull);
  });

  testWidgets('15초 걸린 초안은 받고 (Sonnet 실측 6~13초), 20초 넘으면 안 기다리고 모은 말 그대로', (tester) async {
    _DraftWriter slow = _DraftWriter('조금 늦은 초안', delay: const Duration(seconds: 15));
    await tester.pumpWidget(saveApp(slow));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(seconds: 16));
    expect(fieldText(tester), '조금 늦은 초안');
    await tester.pumpWidget(const SizedBox());

    await tester.pumpWidget(saveApp(_DraftWriter('늦은 초안', delay: const Duration(seconds: 40))));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(seconds: 21));

    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(fieldText(tester), myWords);
    expect(saveTap(tester), isNotNull);

    // 늦게 온 초안이 고치던 칸을 덮으면 안 됨
    await tester.pump(const Duration(seconds: 20));
    expect(fieldText(tester), myWords);
  });

  testWidgets('이미 저장한 시는 초안 안 씀', (tester) async {
    _DraftWriter writer = _DraftWriter('초안');
    await tester.pumpWidget(saveApp(writer, poemId: 'seosi'));
    await tester.pumpAndSettle();

    expect(writer.got, isNull);
    expect(fieldText(tester), startsWith('부끄러움을 아는 사람이'));
    // 모은 말이 아니라 전에 써 둔 해석 — 「대화에서 모았어요」면 틀림 (태블릿 12/04)
    expect(find.text(AppStrings.saveEarlierNotice), findsOneWidget);
    expect(find.text(AppStrings.saveDraftNotice), findsNothing);
  });

  testWidgets('초안 작성기 안 넘기면 createDraftWriter — 키 없으면 모은 말 그대로, AI 초안 안내 없고 바로 저장 가능', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SaveScreen(poemId: 'jindallae')));
    await tester.pumpAndSettle();

    expect(fieldText(tester), contains(myWords));
    expect(find.text(AppStrings.saveDraftWrittenNotice), findsNothing);
    expect(saveTap(tester), isNotNull);
  });

  testWidgets('공개 저장 — 요약이 20초 넘게 안 오면 대신 문장으로 저장함', (tester) async {
    await tester.pumpWidget(MaterialApp(
      onGenerateRoute: (_) => MaterialPageRoute<void>(builder: (_) => const SizedBox()),
      home: SaveScreen(poemId: 'jindallae', draftWriter: _DraftWriter('', isFallback: true),
          summaryWriter: _NeverSummaryWriter()),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Checkbox));
    await tester.pump();
    saveTap(tester)!();
    await tester.pump(const Duration(seconds: 19));
    expect((await Repositories.reading.fetchReading(FakeData.myUserId, 'jindallae'))!.isPublic, false);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    final saved = (await Repositories.reading.fetchReading(FakeData.myUserId, 'jindallae'))!;
    expect(saved.isSaved, true);
    expect(saved.isPublic, true);
  });
}
