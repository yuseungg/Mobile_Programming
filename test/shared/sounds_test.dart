// 효과음을 부르는 자리 — 책 펼치기 · 쪽 넘기기 (lib/app/sounds.dart)
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yeobaek/app/sounds.dart';
import 'package:yeobaek/app/strings.dart';
import 'package:yeobaek/shared/widgets/book_open_route.dart';
import 'package:yeobaek/shared/widgets/page_flip_view.dart';

class _RecordingSounds implements AppSounds {
  final played = <String>[];

  @override
  void bookOpen() => played.add('bookOpen');

  @override
  void pageTurn() => played.add('pageTurn');
}

void main() {
  late _RecordingSounds sounds;
  setUp(() => appSounds = sounds = _RecordingSounds());
  tearDown(() => appSounds = const SilentSounds());

  testWidgets('책을 펼치면 표지가 열리기 시작할 때 한 번, 닫을 때는 없음', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => Navigator.of(context).push(BookOpenRoute<void>(
              args: const BookOpenArgs(
                from: Rect.fromLTWH(40, 400, 60, 80),
                cover: SizedBox(),
              ),
              builder: (_) => const Scaffold(body: Text('읽기 화면')),
            )),
            child: const Text('책'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('책'));
    await tester.pump();

    // 앞 절반(커지는 중)에는 아직 소리가 없다
    await tester.pump(BookOpenRoute.duration * 0.4);
    expect(sounds.played, isEmpty);

    // 표지가 열리기 시작하면 한 번
    await tester.pump(BookOpenRoute.duration * 0.2);
    expect(sounds.played, ['bookOpen']);

    await tester.pumpAndSettle();
    expect(sounds.played, ['bookOpen']);

    // 뒤로 가며 닫힐 때는 내지 않는다
    Navigator.of(tester.element(find.text('읽기 화면'))).pop();
    await tester.pumpAndSettle();
    expect(sounds.played, ['bookOpen']);
  });

  testWidgets('쪽을 넘길 때마다 한 번, 더 넘길 쪽이 없으면 없음', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SizedBox(
          width: 360,
          height: 500,
          child: PageFlipView(
            pageCount: 2,
            pageBuilder: (context, i) => Center(child: Text('쪽 ${i + 1}')),
          ),
        ),
      ),
    ));

    await tester.tap(find.byTooltip(AppStrings.pageNext));
    await tester.pumpAndSettle();
    expect(sounds.played, ['pageTurn']);

    // 마지막 쪽에서 왼쪽으로 밀어도 넘어가지 않으니 소리도 없다
    await tester.fling(find.text('쪽 2'), const Offset(-300, 0), 1000);
    await tester.pumpAndSettle();
    expect(sounds.played, ['pageTurn']);

    await tester.tap(find.byTooltip(AppStrings.pagePrevious));
    await tester.pumpAndSettle();
    expect(sounds.played, ['pageTurn', 'pageTurn']);
  });
}
