// S01 로그인 · S02 가입 노트 디자인 (11/29) — 노트 위 입력칸 · 마스코트 · 형광펜 버튼
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yeobaek/app/strings.dart';
import 'package:yeobaek/app/theme.dart';
import 'package:yeobaek/data/repositories.dart';
import 'package:yeobaek/features/auth/auth_note_widgets.dart';
import 'package:yeobaek/features/auth/sign_in_screen.dart';
import 'package:yeobaek/features/auth/sign_up_screen.dart';
import 'package:yeobaek/shared/widgets/note_buttons.dart';
import 'package:yeobaek/shared/widgets/note_sheet.dart';

Future<void> _open(WidgetTester tester, Widget screen,
    {Size size = const Size(600, 960)}) async {
  tester.view.physicalSize = size * 3;
  tester.view.devicePixelRatio = 3;
  tester.view.padding = const FakeViewPadding(top: 24 * 3, bottom: 48 * 3);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(theme: buildAppTheme(), home: screen));
  await tester.pumpAndSettle();
}

bool _isAsset(Widget w, String path) =>
    w is Image && w.image is AssetImage && (w.image as AssetImage).assetName == path;

void main() {
  setUp(() => Repositories.useFakes(signedOut: true));

  testWidgets('S01 — 노트 위 입력칸 둘, 마스코트, 형광펜 로그인 · 구글 알약', (tester) async {
    await _open(tester, const SignInScreen());
    expect(find.byType(NoteSheet), findsOneWidget);
    expect(find.byType(NoteInputField), findsNWidgets(2));
    expect(find.byWidgetPredicate((w) => _isAsset(w, AppImages.mascotReading)),
        findsOneWidget);
    expect(find.byType(HighlighterButton), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, AppStrings.signInGoogleButton),
        findsOneWidget);

    // 쓴 글씨는 파란 손글씨
    final field = tester.widget<TextField>(find.byType(TextField).first);
    expect(field.style?.fontFamily, AppFonts.handwriting);
    expect(field.style?.color, AppColors.myInk);
  });

  testWidgets('S02 — 입력칸 셋, 닉네임은 종이 쪽지 (입력칸 아님)', (tester) async {
    await _open(tester, const SignUpScreen());
    expect(find.byType(NoteInputField), findsNWidgets(3));
    expect(find.byType(TextField), findsNWidgets(3));
    expect(find.byType(NicknameSlip), findsOneWidget);
    expect(find.byTooltip(AppStrings.signUpNicknameRefresh), findsOneWidget);
  });

  for (final size in const [Size(600, 960), Size(390, 844), Size(320, 640)]) {
    testWidgets('${size.width.toInt()} × ${size.height.toInt()}에서 S01 · S02가 넘치지 않는다', (tester) async {
      await _open(tester, const SignInScreen(), size: size);
      expect(tester.takeException(), isNull);
      expect(tester.getRect(find.byType(NoteSheet)).width,
          lessThanOrEqualTo(AppLayout.maxContentWidth));

      await _open(tester, const SignUpScreen(), size: size);
      expect(tester.takeException(), isNull);
    });
  }
}
