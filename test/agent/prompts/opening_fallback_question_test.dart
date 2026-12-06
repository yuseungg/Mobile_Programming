import 'package:flutter_test/flutter_test.dart';
import 'package:yeobaek/agent/prompts/fallback_questions.dart';
import 'package:yeobaek/app/language.dart';

void main() {
  setUp(() => appLanguage.value = AppLanguage.ko);
  tearDown(() => appLanguage.value = AppLanguage.ko);

  group('첫 질문 대체문 — 낱말 받침에 맞는 조사', () {
    test('받침 있는 낱말엔 「이라는」', () {
      expect(openingFallbackQuestion('별'), startsWith("'별'이라는 낱말이"));
      expect(openingFallbackQuestion('부끄러움'), startsWith("'부끄러움'이라는 낱말이"));
      expect(openingFallbackQuestion('봄'), startsWith("'봄'이라는 낱말이"));
    });

    test('받침 없는 낱말엔 「라는」', () {
      expect(openingFallbackQuestion('바다'), startsWith("'바다'라는 낱말이"));
      expect(openingFallbackQuestion('나비'), startsWith("'나비'라는 낱말이"));
    });

    test('한글이 아닌 낱말은 「라는」 그대로', () {
      expect(openingFallbackQuestion('spring'), startsWith("'spring'라는 낱말이"));
    });

    test('뒷문장은 그대로', () {
      expect(openingFallbackQuestion('별'), endsWith('어느 행을 읽을 때 그 낱말이 떠올랐나요?'));
    });
  });
}
