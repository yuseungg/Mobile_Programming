// 주인: D — S07 맨 위 「내 해석」 노트가 낮은 태블릿에서 전문가 해석을 밀어내지 않는다
// 실기기: Lenovo TB301FU (800×1280 @240dpi → 533×853dp, 2026-12-03 확인).
// 고치기 전에는 노트가 9줄로 화면 절반을 차지해 전문가 해석 A가 첫 화면 맨 아래에 걸렸다.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yeobaek/app/language.dart';
import 'package:yeobaek/app/strings.dart';
import 'package:yeobaek/data/fakes/fake_data.dart';
import 'package:yeobaek/features/compare/compare_note_widgets.dart';
import 'package:yeobaek/features/compare/comparison_screen.dart';

import '../support/pump.dart';
import '../support/stub_reading_source.dart';

void main() {
  group('myNoteLinesFor — 화면 높이에 따른 노트 줄 수', () {
    test('높이 960dp 이상 태블릿은 10줄 그대로', () {
      expect(myNoteLinesFor(960), 10);
      expect(myNoteLinesFor(1280), 10);
    });

    test('853dp 태블릿(TB301FU)은 5줄 — 전에는 9줄', () {
      expect(myNoteLinesFor(853), 5);
    });

    test('아주 낮은 화면도 5줄 밑으로 내려가지 않는다', () {
      expect(myNoteLinesFor(640), 5);
      expect(myNoteLinesFor(480), 5);
    });
  });

  testWidgets('TB301FU 크기에서 전문가 해석 A가 첫 화면 안에 들어온다', (tester) async {
    // 800×1280 픽셀, 밀도 1.5 → 533×853dp
    tester.view.physicalSize = const Size(800, 1280);
    tester.view.devicePixelRatio = 1.5;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: ComparisonScreen(
          poemId: 'seosi',
          source: StubReadingSource(
            readings: {'seosi': FakeData.myReadings['seosi']!},
            experts: {'seosi': FakeData.expertInterpretations['seosi']!},
          ),
        ),
      ),
    );
    await pumpUntilLoaded(tester);

    final note = tester.widget<MyInterpretationNote>(
      find.byType(MyInterpretationNote),
    );
    expect(note.linesPerPage, 5);

    // 전문가 해석 A 종이의 위쪽 절반이 화면 안에 보인다
    final paper = tester.getRect(find.byType(ExpertPaper).first);
    expect(paper.top + paper.height / 2, lessThan(853));
  });

  group('프로필 표지의 읽은 날 — 영어 단수 · 복수', () {
    setUp(() => appLanguage.value = AppLanguage.en);

    test('1일은 day, 그 밖은 days', () {
      expect(AppStrings.profileReadDays(1), 'Read poems on 1 day so far');
      expect(AppStrings.profileReadDays(0), 'Read poems on 0 days so far');
      expect(AppStrings.profileReadDays(3), 'Read poems on 3 days so far');
    });

    test('한국어는 그대로', () {
      appLanguage.value = AppLanguage.ko;
      expect(AppStrings.profileReadDays(1), '지금까지 1일 시를 읽었어요');
    });
  });
}
