// 주인: B — S06에서 고친 해석을 저장 안 하고 뒤로 가면 한 번 물어봄
// 태블릿 12/04: 500자 고쳐 놓고 뒤로 누르니 아무 말 없이 다 날아갔음
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yeobaek/app/strings.dart';
import 'package:yeobaek/data/repositories.dart';
import 'package:yeobaek/features/save/save_screen.dart';
import 'package:yeobaek/writers/draft_writer.dart';

// 초안 못 씀 → 모은 말 그대로 (기다릴 것 없게)
class _NoDraft implements DraftWriter {
  @override
  Future<DraftText> write(DraftRequest request) async => const DraftText('', isFallback: true);
}

void main() {
  setUp(() {
    Repositories.useFakes();
    SharedPreferences.setMockInitialValues({});
  });

  // 앞 화면에서 S06을 열어 둠 — 뒤로 가면 '앞 화면'이 보여야 함
  Future<void> openSave(WidgetTester tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => SaveScreen(poemId: 'jindallae', draftWriter: _NoDraft()))),
          child: const Text('앞 화면'),
        ),
      ),
    ));
    await tester.tap(find.text('앞 화면'));
    await tester.pumpAndSettle();
  }

  testWidgets('안 고쳤으면 안 묻고 바로 나감', (tester) async {
    await openSave(tester);
    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.saveLeaveMessage), findsNothing);
    expect(find.byType(SaveScreen), findsNothing);
  });

  testWidgets('고치고 뒤로 가면 물어봄 — 계속 쓰기면 글 그대로, 나가기면 나감', (tester) async {
    await openSave(tester);
    await tester.enterText(find.byType(TextField), '떠나는 건 님이고 남는 건 나다. 길게 고친 글');
    await tester.pump();

    // 위 화살표
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.saveLeaveMessage), findsOneWidget);

    await tester.tap(find.text(AppStrings.saveLeaveStay));
    await tester.pumpAndSettle();
    expect(find.byType(SaveScreen), findsOneWidget);
    expect(find.text('떠나는 건 님이고 남는 건 나다. 길게 고친 글'), findsOneWidget);

    // 기기 뒤로
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.saveLeaveMessage), findsOneWidget);

    await tester.tap(find.text(AppStrings.saveLeaveGo));
    await tester.pumpAndSettle();
    expect(find.byType(SaveScreen), findsNothing);
    expect(find.text('앞 화면'), findsOneWidget);
  });
}
