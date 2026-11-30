// S01 로그인 · S02 가입 노트 디자인 (11/30 수정 시안) — 세로 제목 · 밑줄 입력칸 · 흰 붓 자국 버튼
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yeobaek/app/language.dart';
import 'package:yeobaek/app/strings.dart';
import 'package:yeobaek/app/theme.dart';
import 'package:yeobaek/data/repositories.dart';
import 'package:yeobaek/features/auth/auth_note_widgets.dart';
import 'package:yeobaek/features/auth/sign_in_screen.dart';
import 'package:yeobaek/features/auth/sign_up_screen.dart';
import 'package:yeobaek/shared/widgets/note_buttons.dart';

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

  testWidgets('S01 — 세로 제목, 밑줄 입력칸 둘, 흰 붓 자국 로그인 · 구글 알약', (tester) async {
    await _open(tester, const SignInScreen());
    expect(find.byType(VerticalTitle), findsOneWidget);
    expect(find.text('여\n백'), findsOneWidget);
    expect(find.byType(NoteInputField), findsNWidgets(2));
    final button = tester.widget<HighlighterButton>(find.byType(HighlighterButton));
    expect(button.image, AppImages.brushWhite);
    expect(find.byWidgetPredicate((w) => _isAsset(w, AppImages.brushWhite)),
        findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, AppStrings.signInGoogleButton),
        findsOneWidget);

    // 쓴 글씨는 파란 손글씨
    final field = tester.widget<TextField>(find.byType(TextField).first);
    expect(field.style?.fontFamily, AppFonts.handwriting);
    expect(field.style?.color, AppColors.myInk);
  });

  testWidgets('S01 EN — 제목은 그대로 세로 「여백」, 부제만 90도 돌려 위에서 아래로', (tester) async {
    appLanguage.value = AppLanguage.en;
    addTearDown(() => appLanguage.value = AppLanguage.ko);
    await _open(tester, const SignInScreen());

    expect(find.text('여\n백'), findsOneWidget);
    expect(find.text('Yeobaek'), findsNothing); // 가로 영어 제목은 없다
    final rotated = find.ancestor(
      of: find.text(AppStrings.appVerticalSubtitle),
      matching: find.byType(RotatedBox),
    );
    expect(rotated, findsOneWidget);
    expect(tester.widget<RotatedBox>(rotated).quarterTurns, 1);

    // 세로선은 부제 길이만큼 — 돌린 부제의 높이와 같다
    final subH = tester.getSize(rotated).height;
    final line = find.byKey(VerticalTitle.lineKey);
    expect(tester.getSize(line).height, closeTo(subH + 8, 1)); // 위아래 여백 4씩
    expect(tester.takeException(), isNull);
  });

  testWidgets('S01 KR — 부제는 한 글자씩 세로로, 돌리지 않는다', (tester) async {
    await _open(tester, const SignInScreen());
    expect(find.byType(RotatedBox), findsNothing);
    expect(find.text('보'), findsOneWidget);
    expect(find.text('퀴'), findsOneWidget);
  });

  testWidgets('S02 — 입력칸 셋, 닉네임은 종이 쪽지 (입력칸 아님)', (tester) async {
    await _open(tester, const SignUpScreen());
    expect(find.byType(NoteInputField), findsNWidgets(3));
    expect(find.byType(TextField), findsNWidgets(3));
    expect(find.byType(NicknameSlip), findsOneWidget);
    expect(find.byTooltip(AppStrings.signUpNicknameRefresh), findsOneWidget);
    expect(tester.widget<HighlighterButton>(find.byType(HighlighterButton)).image,
        AppImages.brushWhite);
  });

  for (final size in const [Size(600, 960), Size(390, 844), Size(320, 640)]) {
    testWidgets('${size.width.toInt()} × ${size.height.toInt()}에서 S01 · S02가 넘치지 않는다', (tester) async {
      await _open(tester, const SignInScreen(), size: size);
      expect(tester.takeException(), isNull);
      expect(tester.getRect(find.byType(NoteInputField).first).width,
          lessThanOrEqualTo(AppLayout.maxContentWidth));

      await _open(tester, const SignUpScreen(), size: size);
      expect(tester.takeException(), isNull);
    });
  }
}
