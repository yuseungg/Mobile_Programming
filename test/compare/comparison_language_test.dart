// 주인: D — S07이 KR / EN 전환을 따라오는지, 저장 전에는 열리지 않는지
//
// 전에는 비교 문장을 **화면을 열 때의 언어로 한 번만** 썼다. KR로 열고 EN으로
// 바꾸면 제목과 단추만 영어가 되고 비교 문장은 한국어로 남았다. S09는 요약을
// 두 언어로 준비해 두고 그릴 때 고르는데(community_detail_screen.dart), S07은
// 모델이 쓰는 문장이라 쓴 언어를 기억해 두고 바뀐 언어에서 다시 쓴다.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yeobaek/app/language.dart';
import 'package:yeobaek/app/theme.dart';
import 'package:yeobaek/data/fakes/fake_data.dart';
import 'package:yeobaek/data/models/reading.dart';
import 'package:yeobaek/features/community/locked_notice.dart';
import 'package:yeobaek/features/compare/comparison_screen.dart';
import 'package:yeobaek/shared/widgets/app_loading.dart';
import 'package:yeobaek/shared/widgets/language_toggle.dart';
import 'package:yeobaek/writers/comparison_writer.dart';

import '../support/pump.dart';
import '../support/stub_reading_source.dart';

/// 지금 언어로 비교 문장을 쓰는 가짜 쪽 — 모델이 하는 일을 한 줄로 흉내 낸다.
class _LanguageAwareWriter implements ComparisonWriter {
  const _LanguageAwareWriter();

  @override
  Future<ComparisonText> write(ComparisonRequest request) async =>
      ComparisonText(isEnglish ? 'EN-SENTENCE' : 'KR-SENTENCE');
}

/// 끝나지 않는 쪽 — 모델이 비교 문장을 쓰는 중인 화면을 붙잡아 둔다.
class _HangingWriter implements ComparisonWriter {
  final _never = Completer<ComparisonText>();

  @override
  Future<ComparisonText> write(ComparisonRequest request) => _never.future;
}

/// 쓰다가 실패하는 쪽
class _FailingWriter implements ComparisonWriter {
  const _FailingWriter();

  @override
  Future<ComparisonText> write(ComparisonRequest request) async =>
      throw StateError('model down');
}

/// YeobaekApp이 언어가 바뀔 때 하는 일 — 화면을 전부 다시 그린다 (main.dart).
/// 같은 위젯 **인스턴스**를 다시 밀면 Flutter가 하위 트리를 건너뛰어, 앱에서는
/// 바뀌는 화면도 테스트에서는 낡은 채로 보인다. 그래서 매번 새로 만든다.
Widget redrawOnLanguage(Widget Function() screen) =>
    ValueListenableBuilder<AppLanguage>(
      valueListenable: appLanguage,
      builder: (context, _, _) =>
          MaterialApp(theme: buildAppTheme(), home: screen()),
    );

StubReadingSource savedSeosi() => StubReadingSource(
  readings: {'seosi': FakeData.myReadings['seosi']!},
  experts: {'seosi': FakeData.expertInterpretations['seosi']!},
);

void main() {
  testWidgets('언어를 바꾸면 비교 문장도 그 언어로 다시 쓰인다', (tester) async {
    await tester.pumpWidget(
      redrawOnLanguage(
        () => ComparisonScreen(
          poemId: 'seosi',
          source: savedSeosi(),
          writer: const _LanguageAwareWriter(),
        ),
      ),
    );
    await pumpUntilLoaded(tester);

    expect(find.text('KR-SENTENCE'), findsWidgets);
    expect(find.text('EN-SENTENCE'), findsNothing);

    appLanguage.value = AppLanguage.en;
    await tester.pump();
    await pumpUntilLoaded(tester);

    // 고치기 전에는 여기서 KR-SENTENCE가 그대로 남아 있었다
    expect(find.text('EN-SENTENCE'), findsWidgets);
    expect(find.text('KR-SENTENCE'), findsNothing);
  });

  testWidgets('돌아온 언어는 다시 쓰지 않고 그대로 쓴다', (tester) async {
    final source = savedSeosi();
    await tester.pumpWidget(
      redrawOnLanguage(
        () => ComparisonScreen(
          poemId: 'seosi',
          source: source,
          writer: const _LanguageAwareWriter(),
        ),
      ),
    );
    await pumpUntilLoaded(tester);

    appLanguage.value = AppLanguage.en;
    await tester.pump();
    await pumpUntilLoaded(tester);
    appLanguage.value = AppLanguage.ko;
    await tester.pump();
    await pumpUntilLoaded(tester);

    expect(find.text('KR-SENTENCE'), findsWidgets);
    // 전문가 해석은 두 언어에서 한 번씩만 읽는다 — 토글마다 다시 읽지 않는다
    expect(source.calls.where((c) => c == 'expertsFor:seosi'), hasLength(1));
  });

  // 기획서 5장 「잠금 한 곳」: 저장해야 S07·S08·S09가 열린다.
  // 전문가 해석은 앱 번들에 있어서 C의 보안 규칙이 막아 주지 못한다 — 화면이 막는다.
  testWidgets('저장하지 않은 시는 잠금 안내만 보인다', (tester) async {
    final source = StubReadingSource(
      readings: const {'seosi': Reading(poemId: 'seosi')},
      experts: {'seosi': FakeData.expertInterpretations['seosi']!},
    );

    await tester.pumpWidget(
      MaterialApp(
        home: ComparisonScreen(poemId: 'seosi', source: source),
      ),
    );
    await pumpUntilLoaded(tester);

    expect(find.byType(LockedNotice), findsOneWidget);
    // 해석 수정 잠금을 걸지 않는다 — 아직 저장하지 않았다
    expect(source.calls, isNot(contains('markComparisonOpened:seosi')));
  });

  // S07에서는 KR / EN을 어디에도 두지 않는다 (#95). 모델이 문장을 쓰는 도중에 바꾸면
  // 쓰던 문장이 버려지고 다시 쓰인다. 언어는 앞 화면이나 설정에서 바꾼다 — 바꾸고
  // 돌아오면 위 테스트처럼 S07도 그 언어로 다시 쓴다.
  group('KR / EN 버튼은 S07 어디에도 없다', () {
    testWidgets('비교 문장을 쓰는 중', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: ComparisonScreen(
            poemId: 'seosi',
            source: savedSeosi(),
            writer: _HangingWriter(),
          ),
        ),
      );
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }

      expect(find.byType(LoadingPage), findsOneWidget);
      expect(find.byType(LanguageToggle), findsNothing);
    });

    testWidgets('비교 문장을 못 썼을 때', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: ComparisonScreen(
            poemId: 'seosi',
            source: savedSeosi(),
            writer: const _FailingWriter(),
          ),
        ),
      );
      await pumpUntilLoaded(tester);

      expect(find.byType(UnavailableNotice), findsOneWidget);
      expect(find.byType(LanguageToggle), findsNothing);
    });

    testWidgets('저장하지 않아 잠긴 시', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: ComparisonScreen(
            poemId: 'seosi',
            source: StubReadingSource(
              readings: const {'seosi': Reading(poemId: 'seosi')},
              experts: {'seosi': FakeData.expertInterpretations['seosi']!},
            ),
          ),
        ),
      );
      await pumpUntilLoaded(tester);

      expect(find.byType(LockedNotice), findsOneWidget);
      expect(find.byType(LanguageToggle), findsNothing);
    });

    testWidgets('다 뜬 뒤', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: ComparisonScreen(
            poemId: 'seosi',
            source: savedSeosi(),
            writer: const _LanguageAwareWriter(),
          ),
        ),
      );
      await pumpUntilLoaded(tester);

      expect(find.text('KR-SENTENCE'), findsWidgets);
      expect(find.byType(LanguageToggle), findsNothing);
    });
  });
}
