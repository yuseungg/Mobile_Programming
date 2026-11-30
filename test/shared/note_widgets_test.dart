import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yeobaek/app/theme.dart';
import 'package:yeobaek/shared/widgets/lined_note.dart';
import 'package:yeobaek/shared/widgets/note_buttons.dart';
import 'package:yeobaek/shared/widgets/paper_background.dart';
import 'package:yeobaek/shared/widgets/sticky_note.dart';

Widget _app(Widget child) => MaterialApp(
      theme: buildAppTheme(),
      home: Scaffold(body: child),
    );

void main() {
  group('형광펜 · 포스트잇 버튼은 속이 Material 버튼이다', () {
    testWidgets('형광펜 버튼은 FilledButton으로 찾히고 눌린다', (tester) async {
      var pressed = 0;
      await tester.pumpWidget(
        _app(HighlighterButton(label: '대화 시작', onPressed: () => pressed++)),
      );

      final button = find.widgetWithText(FilledButton, '대화 시작');
      expect(button, findsOneWidget);
      await tester.tap(button);
      expect(pressed, 1);
    });

    testWidgets('포스트잇 버튼은 OutlinedButton으로 찾히고 눌린다', (tester) async {
      var pressed = 0;
      await tester.pumpWidget(
        _app(StickyButton(label: '끝내기', onPressed: () => pressed++)),
      );

      final button = find.widgetWithText(OutlinedButton, '끝내기');
      expect(button, findsOneWidget);
      await tester.tap(button);
      expect(pressed, 1);
    });

    testWidgets('onPressed가 없으면 둘 다 비활성', (tester) async {
      await tester.pumpWidget(
        _app(const Column(
          children: [
            HighlighterButton(label: '가'),
            StickyButton(label: '나', icon: Icons.edit),
          ],
        )),
      );

      expect(
        tester.widget<FilledButton>(find.byType(FilledButton)).enabled,
        isFalse,
      );
      expect(
        tester.widget<OutlinedButton>(find.byType(OutlinedButton)).enabled,
        isFalse,
      );
    });
  });

  group('줄 노트', () {
    test('줄은 한 줄 높이마다 하나씩, 글씨 줄 아래에서 조금 올라간 자리에 긋는다', () {
      const painter = NoteLinesPainter(
        lineHeight: 36,
        color: AppColors.noteLine,
        top: 10,
        baselineGap: 4,
      );

      expect(painter.lineYs(120), [42.0, 78.0, 114.0]);
    });

    test('아래 여백 안에는 줄을 긋지 않는다', () {
      const painter = NoteLinesPainter(
        lineHeight: 36,
        color: AppColors.noteLine,
        bottom: 20,
      );

      expect(painter.lineYs(120), [32.0, 68.0]);
    });

    test('시 · 내 글 손글씨 스타일의 줄 높이가 노트 줄 높이와 같다', () {
      for (final style in [AppText.poemHand, AppText.myHand]) {
        expect(style.fontSize! * style.height!, AppText.noteLineHeight);
      }
    });

    test('시와 내 글은 폰트와 잉크 색으로 구분된다', () {
      for (final style in [
        AppText.poemHand,
        AppText.poemTitleHand,
        AppText.poemHandSmall,
      ]) {
        expect(style.fontFamily, AppFonts.poem);
      }
      for (final style in [AppText.myHand, AppText.myHandLarge]) {
        expect(style.fontFamily, AppFonts.handwriting);
      }
      expect(AppText.poemHand.color, isNot(AppText.myHand.color));
    });

    test('손글씨 폰트 파일이 pubspec에 등록돼 있다', () {
      final pubspec = File('pubspec.yaml').readAsStringSync();
      for (final family in [AppFonts.poem, AppFonts.handwriting]) {
        expect(pubspec, contains('family: $family'));
      }
      expect(File('assets/fonts/KyoboHandwriting2020-pdy.ttf').existsSync(), isTrue);
      expect(File('assets/fonts/OwnglyphBeomjun-Regular.ttf').existsSync(), isTrue);
    });

    testWidgets('글씨를 그대로 보여 준다', (tester) async {
      await tester.pumpWidget(
        _app(const LinedNote(
          padding: EdgeInsets.all(16),
          child: Text('죽는 날까지 하늘을 우러러', style: AppText.poemHand),
        )),
      );

      expect(find.text('죽는 날까지 하늘을 우러러'), findsOneWidget);
    });
  });

  testWidgets('포스트잇은 안의 글씨를 보여 준다 (기울여도)', (tester) async {
    await tester.pumpWidget(
      _app(const StickyNote(angle: 0.05, child: Text('우투'))),
    );

    expect(find.text('우투'), findsOneWidget);
  });

  testWidgets('종이 배경의 햇빛은 아래 버튼 터치를 막지 않는다', (tester) async {
    var pressed = 0;
    await tester.pumpWidget(
      _app(PaperBackground(
        child: Align(
          alignment: Alignment.topLeft,
          child: TextButton(
            onPressed: () => pressed++,
            child: const Text('왼쪽 위 버튼'),
          ),
        ),
      )),
    );

    await tester.tap(find.text('왼쪽 위 버튼'));
    expect(pressed, 1);
  });

  test('노트 이미지 경로가 모두 실제 파일이다 (pubspec에 assets/images/note/ 등록)', () {
    const paths = [
      AppImages.paper,
      AppImages.sunlight,
      AppImages.desk,
      AppImages.noteHome,
      AppImages.mascotReading,
      AppImages.stickySmall,
      AppImages.bookRibbon,
      AppImages.shelf,
      AppImages.bookOlive,
      AppImages.bookRed,
      AppImages.bookSlate,
      AppImages.bookBurgundy,
    ];
    for (final path in paths) {
      expect(File(path).existsSync(), isTrue, reason: path);
    }
    expect(
      File('pubspec.yaml').readAsStringSync(),
      contains('- assets/images/note/'),
    );
  });
}
