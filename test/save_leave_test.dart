// 주인: B — S06에서 고친 해석을 저장 안 하고 뒤로 가면 한 번 물어봄
// 태블릿 12/04: 500자 고쳐 놓고 뒤로 누르니 아무 말 없이 다 날아갔음
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:yeobaek/app/strings.dart';
import 'package:yeobaek/data/fakes/fake_reading_repository.dart';
import 'package:yeobaek/data/fakes/fake_store.dart';
import 'package:yeobaek/data/models/reading.dart';
import 'package:yeobaek/data/repositories.dart';
import 'package:yeobaek/features/save/save_screen.dart';
import 'package:yeobaek/writers/draft_writer.dart';

// 초안 못 씀 → 모은 말 그대로 (기다릴 것 없게)
class _NoDraft implements DraftWriter {
  @override
  Future<DraftText> write(DraftRequest request) async => const DraftText('', isFallback: true);
}

// 망이 끊긴 것처럼 — 저장이 실패해서 기기에 보관됨
class _NetworkDown extends FakeReadingRepository {
  _NetworkDown(super.store);

  @override
  Future<String?> saveInterpretation(String userId, Reading reading, {required ({String ko, String en})? summary}) async {
    throw Exception('network');
  }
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

  // 레노버 12/04: 와이파이 끄고 저장 → 「기기에 보관」 떴는데 뒤로 가니 「고친 거 사라져요」라고 물음.
  // 보관한 건 앱 다시 켜면 저장되니까 안 사라짐 — 묻지 말아야 함
  testWidgets('기기에 보관한 뒤엔 안 묻고 나감', (tester) async {
    Repositories.reading = _NetworkDown(FakeStore());
    await openSave(tester);
    await tester.enterText(find.byType(TextField), '떠나는 건 님이고 남는 건 나다');
    await tester.pump();
    await tester.tap(find.text(AppStrings.saveButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text(AppStrings.saveKeptForLater), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.saveLeaveMessage), findsNothing);
    expect(find.byType(SaveScreen), findsNothing);
  });
}
