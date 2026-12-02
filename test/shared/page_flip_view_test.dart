// 노트 쪽 넘기기
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yeobaek/app/strings.dart';
import 'package:yeobaek/app/theme.dart';
import 'package:yeobaek/shared/widgets/page_flip_view.dart';

Widget _app({required int pages, ValueChanged<int>? onChanged, bool reduced = false}) {
  return MaterialApp(
    theme: buildAppTheme(),
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
      child: child!,
    ),
    home: Scaffold(
          body: SizedBox(
            width: 360,
            height: 500,
            child: PageFlipView(
              pageCount: pages,
              onPageChanged: onChanged,
              pageBuilder: (context, i) => ColoredBox(
                color: AppColors.paper,
                child: Center(child: Text('쪽 ${i + 1}')),
              ),
            ),
          ),
        ),
  );
}

void main() {
  testWidgets('한 쪽짜리 시에는 넘기기 단추가 없다', (tester) async {
    await tester.pumpWidget(_app(pages: 1));
    expect(find.text('쪽 1'), findsOneWidget);
    expect(find.byTooltip(AppStrings.pageNext), findsNothing);
    expect(find.byTooltip(AppStrings.pagePrevious), findsNothing);
  });

  testWidgets('모서리를 누르면 다음 쪽, 다시 앞 쪽', (tester) async {
    final changes = <int>[];
    await tester.pumpWidget(_app(pages: 2, onChanged: changes.add));
    expect(find.byTooltip(AppStrings.pagePrevious), findsNothing);

    await tester.tap(find.byTooltip(AppStrings.pageNext));
    await tester.pump(const Duration(milliseconds: 150)); // 넘기는 중엔 두 쪽이 겹친다
    expect(find.text('쪽 2'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('쪽 2'), findsOneWidget);
    expect(find.text('쪽 1'), findsNothing);
    expect(find.byTooltip(AppStrings.pageNext), findsNothing);

    await tester.tap(find.byTooltip(AppStrings.pagePrevious));
    await tester.pumpAndSettle();
    expect(find.text('쪽 1'), findsOneWidget);
    expect(changes, [1, 0]);
  });

  testWidgets('왼쪽으로 밀면 다음 쪽', (tester) async {
    await tester.pumpWidget(_app(pages: 3));
    await tester.fling(find.text('쪽 1'), const Offset(-200, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('쪽 2'), findsOneWidget);
  });

  testWidgets('넘기는 중에 또 눌러도 한 쪽만 넘어간다', (tester) async {
    await tester.pumpWidget(_app(pages: 3));
    await tester.tap(find.byTooltip(AppStrings.pageNext));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byTooltip(AppStrings.pageNext), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(find.text('쪽 2'), findsOneWidget);
  });

  testWidgets('모션 줄이기면 돌리지 않고 바로 바뀐다', (tester) async {
    await tester.pumpWidget(_app(pages: 2, reduced: true));
    await tester.tap(find.byTooltip(AppStrings.pageNext));
    await tester.pump(); // 기다리는 시간 없이 바로 다음 쪽 (짧은 페이드만)
    expect(find.text('쪽 2'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('쪽 1'), findsNothing);
  });
}
