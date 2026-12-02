// 주인: D — 타원 안의 첫 낱말이 한글·영어에서 같은 자리에 앉는지
//
// 손글씨 글꼴의 라틴 소문자는 x-높이가 0.275em뿐인데 한글은 0.73em을 채운다.
// 타원은 글자 상자를 둘러 그리므로, 같은 상자에 넣으면 영어 낱말이 한글보다
// 아래에 앉아 보인다 (17px에서 2~4px). 수치는 CircledWord 주석에 적어 뒀다.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yeobaek/features/community/community_note_widgets.dart';

void main() {
  test('한글 낱말은 올리지 않는다', () {
    expect(CircledWord.hasHangul('부끄러움'), isTrue);
    expect(CircledWord.liftOf('부끄러움', large: false), 0);
    expect(CircledWord.liftOf('부끄러움', large: true), 0);
  });

  test('영어 낱말은 글자 크기의 0.12만큼 올린다', () {
    expect(CircledWord.hasHangul('sorrow'), isFalse);
    expect(CircledWord.liftOf('sorrow', large: false), closeTo(17 * 0.12, 0.01));
    expect(CircledWord.liftOf('sorrow', large: true), closeTo(26 * 0.12, 0.01));
  });

  test('한글이 섞인 낱말은 한글로 본다', () {
    expect(CircledWord.liftOf('봄spring', large: false), 0);
    // 낱자만 쓴 낱말도 한글이다
    expect(CircledWord.hasHangul('ㅋㅋ'), isTrue);
  });

  testWidgets('올려도 타원 크기는 그대로다 (칸이 밀리지 않는다)', (tester) async {
    Future<Size> sizeOf(String word) async {
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: Center(child: CircledWord(word: word))),
      ));
      await tester.pump();
      return tester.getSize(find.byType(CircledWord));
    }

    // 같은 글자 수 · 같은 폭의 낱말이면 높이가 같아야 한다
    final korean = await sizeOf('부끄러움');
    final english = await sizeOf('shame');
    expect(english.height, korean.height);
  });

  testWidgets('영어 낱말은 글자가 타원 안에서 위로 올라간다', (tester) async {
    Future<double> textTop(String word) async {
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: Center(child: CircledWord(word: word))),
      ));
      await tester.pump();
      final circle = tester.getRect(find.byType(CircledWord));
      final text = tester.getRect(find.text(word));
      return text.top - circle.top; // 타원 위쪽에서 글자 상자까지
    }

    final korean = await textTop('부끄러움');
    final english = await textTop('shame');

    // 고치기 전에는 둘이 같았다 (상자만 보고 그렸다)
    expect(english, lessThan(korean));
    expect(korean - english, closeTo(17 * 0.12, 0.01));
  });
}
