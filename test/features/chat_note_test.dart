// S05 대화 노트 디자인 (11/29) — 시 쪽지 · 테이프 메모지 · 파란 잉크 · 포스트잇 입력
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yeobaek/app/strings.dart';
import 'package:yeobaek/app/theme.dart';
import 'package:yeobaek/data/fakes/fake_data.dart';
import 'package:yeobaek/data/repositories.dart';
import 'package:yeobaek/features/chat/chat_note_widgets.dart';
import 'package:yeobaek/features/chat/chat_screen.dart';
import 'package:yeobaek/shared/widgets/language_toggle.dart';
import 'package:yeobaek/shared/widgets/note_buttons.dart';
import 'package:yeobaek/shared/widgets/note_sheet.dart';

Future<void> _open(WidgetTester tester, String poemId,
    {Size size = const Size(600, 960)}) async {
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  tester.view.padding = const FakeViewPadding(top: 24 * 3, bottom: 48 * 3);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
      MaterialApp(theme: buildAppTheme(), home: ChatScreen(poemId: poemId)));
  await tester.pump(const Duration(seconds: 1)); // 가짜 에이전트 첫 질문
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    Repositories.useFakes(signedInUserId: FakeData.myUserId);
  });

  testWidgets('위에 시 쪽지(행 번호), AI 질문은 테이프 메모지, 내 답은 노트 위 손글씨', (tester) async {
    await _open(tester, 'jindallae'); // 가짜 데이터: 대화 중인 시
    expect(find.byType(PinnedPoemSlip), findsOneWidget);
    expect(find.text('1'), findsWidgets); // 행 번호
    expect(find.byType(TapedMemo), findsWidgets);

    final user = FakeData.myReadings['jindallae']!.conversation
        .firstWhere((m) => m.isUser);
    final text = tester.widget<Text>(find.text(user.text).first);
    expect(text.style?.fontFamily, AppFonts.handwriting);
    expect(text.style?.color, AppColors.myInk);
  });

  testWidgets('쪽지 오른쪽 아래 확대 단추 → 팝업에 큰 글씨로 긴 시도 끝까지, 닫으면 대화 그대로', (tester) async {
    await _open(tester, 'theroadnottaken'); // 가장 긴 시 — 위 쪽지엔 몇 줄만 보임
    final slip = tester.getRect(find.byType(PinnedPoemSlip));
    final expand = tester.getCenter(find.byTooltip(AppStrings.chatFullPoem));
    expect(expand.dx, greaterThan(slip.center.dx)); // 오른쪽
    expect(expand.dy, greaterThan(slip.center.dy)); // 아래
    // 쪽지를 끝까지 내리면 마지막 줄이 확대 단추에 안 가림
    final lastLine = FakeData.poemById('theroadnottaken').lines.last;
    await tester.scrollUntilVisible(find.text(lastLine), 200,
        scrollable: find.descendant(of: find.byType(PinnedPoemSlip), matching: find.byType(Scrollable)));
    await tester.drag(find.byType(PinnedPoemSlip), const Offset(0, -500));
    await tester.pumpAndSettle();
    expect(tester.getRect(find.text(lastLine)).bottom,
        lessThanOrEqualTo(tester.getRect(find.byTooltip(AppStrings.chatFullPoem)).top));
    await tester.tap(find.byTooltip(AppStrings.chatFullPoem));
    await tester.pumpAndSettle();

    expect(find.byType(Dialog), findsOneWidget);
    final slips = find.byType(PinnedPoemSlip);
    expect(slips, findsNWidgets(2));
    // 위 쪽지보다 훨씬 크게, 글씨도 크게. 그래도 넘치면 그 안에서 내려서 마지막 줄까지
    expect(tester.getSize(slips.last).height, greaterThan(tester.getSize(slips.first).height * 2));
    final first = FakeData.poemById('theroadnottaken').lines.first;
    expect(tester.widget<Text>(find.text(first).last).style?.fontSize,
        greaterThan(tester.widget<Text>(find.text(first).first).style!.fontSize!));
    final last = FakeData.poemById('theroadnottaken').lines.last;
    await tester.scrollUntilVisible(find.text(last).last, 300,
        scrollable: find.descendant(of: slips.last, matching: find.byType(Scrollable)));
    expect(tester.getRect(find.text(last).last).bottom, lessThanOrEqualTo(960));

    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsNothing);
    expect(find.byType(TapedMemo), findsWidgets);
  });

  // 답이 1분 안 와도 「질문을 고르는 중…」만 떠 있어서 멈춘 줄 알았음 (삼성 12/05)
  testWidgets('답이 6초 넘게 안 오면 늦어지고 있다고 알린다', (tester) async {
    await tester.pumpWidget(MaterialApp(theme: buildAppTheme(), home: const Scaffold(body: NoteChatPending())));
    expect(find.text(AppStrings.chatResponding), findsOneWidget);
    await tester.pump(NoteChatPending.slowAfter);
    expect(find.text(AppStrings.chatResponding), findsNothing);
    expect(find.text(AppStrings.chatRespondingLong), findsOneWidget);
  });

  testWidgets('정리하기는 형광펜(속은 FilledButton), 힌트는 글씨 단추', (tester) async {
    await _open(tester, 'seosi');
    expect(
      find.widgetWithText(FilledButton, AppStrings.chatSummarizeButton),
      findsOneWidget,
    );
    expect(find.byType(HighlighterButton), findsOneWidget);
    expect(find.text(AppStrings.chatHintButton), findsOneWidget);
    expect(find.text(AppStrings.chatSendButton), findsOneWidget);
  });

  for (final size in const [Size(600, 960), Size(800, 1280), Size(390, 844), Size(360, 640)]) {
    testWidgets('${size.width.toInt()} × ${size.height.toInt()}에서 넘치지 않고 입력 · 버튼이 화면 안에', (tester) async {
      await _open(tester, 'theroadnottaken', size: size);
      expect(tester.takeException(), isNull);
      final summarize = tester.getRect(find.byType(HighlighterButton));
      expect(summarize.bottom, lessThanOrEqualTo(size.height - 48 + 0.5));
    });
  }

  // 키보드 뜨면 대화 칸이 줄어듦 — 레노버에선 한 줄 남짓만 남아 AI 질문이 잘렸고,
  // 삼성에선 스크롤이 그대로라 맨 위 첫 질문만 보였음 (태블릿 12/04). 키보드 높이는 실기기로 잰 약 320
  for (final size in const [Size(600, 1006), Size(533, 853)]) {
    testWidgets('키보드가 떠도 마지막 AI 질문이 대화 칸 안에 보임 — ${size.width.toInt()} × ${size.height.toInt()}', (tester) async {
      await _open(tester, 'jindallae', size: size);
      for (final answer in ['떠나는 건 님 같아요', '꽃을 뿌리는 게 이상해요', '마지막 연이 첫 연이랑 비슷해요']) {
        await tester.enterText(find.byType(TextField), answer);
        await tester.pump();
        await tester.tap(find.text(AppStrings.chatSendButton));
        await tester.pump(const Duration(seconds: 1));
        await tester.pumpAndSettle();
      }
      final slip = tester.getSize(find.byType(PinnedPoemSlip)).height;

      // 실기기처럼 키보드가 몇 프레임에 걸쳐 올라옴
      for (var i = 1; i <= 10; i++) {
        tester.view.viewInsets = FakeViewPadding(bottom: 32.0 * i * 3);
        await tester.pump(const Duration(milliseconds: 16));
      }
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.byType(PinnedPoemSlip)).height, lessThan(slip));
      expect(find.byType(HighlighterButton), findsNothing); // 정리하기 줄은 접힘
      final chat = tester.getRect(find.descendant(of: find.byType(NoteSheet), matching: find.byType(Scrollable)));
      final lastQuestion = tester.getRect(find.byType(TapedMemo).last);
      expect(lastQuestion.top, greaterThanOrEqualTo(chat.top - 0.5));
      expect(lastQuestion.bottom, lessThanOrEqualTo(chat.bottom + 0.5));

      // 키보드 뜬 채로 긴 답을 쓰면 입력 칸이 세 줄로 늘며 대화 칸이 또 줄어듦 — 그때도 질문이 밑으로 가려졌음 (태블릿 12/04)
      await tester.enterText(find.byType(TextField), '바람' * 90);
      await tester.pumpAndSettle();
      final shrunk = tester.getRect(find.descendant(of: find.byType(NoteSheet), matching: find.byType(Scrollable)));
      expect(shrunk.height, lessThan(chat.height));
      final stillLast = tester.getRect(find.byType(TapedMemo).last);
      expect(stillLast.bottom, lessThanOrEqualTo(shrunk.bottom + 0.5));

      // 키보드 닫으면 쪽지 · 정리하기 그대로
      tester.view.viewInsets = FakeViewPadding.zero;
      await tester.pumpAndSettle();
      expect(tester.getSize(find.byType(PinnedPoemSlip)).height, slip);
      expect(find.byType(HighlighterButton), findsOneWidget);
    });
  }

  testWidgets('KR / EN 버튼이 없다 — 대화 도중 바꾸면 말이 섞여서', (tester) async {
    await _open(tester, 'seosi');
    expect(find.byType(LanguageToggle), findsNothing);
  });
}
