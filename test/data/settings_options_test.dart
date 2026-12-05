// 설정(S10 · S11)의 모델 설명도 KR / EN을 따른다 — 폰에서 EN인데 「신중함 · 느림」이 남아 있었다
import 'package:flutter_test/flutter_test.dart';
import 'package:yeobaek/app/language.dart';
import 'package:yeobaek/data/settings_options.dart';

void main() {
  tearDown(() => appLanguage.value = AppLanguage.ko);

  test('모델 설명은 고른 언어로 나온다', () {
    const multimodal = 'nvidia/nemotron-3.5-super-vl:free';

    expect(modelDescriptionOf(multimodal), '무료 · 이미지도 읽음 · 신중함');

    appLanguage.value = AppLanguage.en;
    expect(modelDescriptionOf(multimodal), 'Free · reads images too · careful');
  });

  test('기본 모델은 목록에 있다 — 없으면 S10에 설명이 비고, 저장된 값도 기본값으로 못 돌아간다', () {
    final models = modelOptions.map((option) => option.model);
    expect(models, contains(defaultSettings.questionModel));
    expect(models, contains(defaultSettings.comparisonModel));
  });

  test('내려간 모델은 목록에 없다 (dots — 2026-11-25 404)', () {
    expect(
      modelOptions.map((option) => option.model),
      isNot(contains('dots-studio/dots-3-note-preview:free')),
    );
  });

  test('기본값은 무료 대형 멀티모달 모델 (요건 a), 유료 모델은 고를 수만 있다', () {
    expect(defaultSettings.questionModel, 'nvidia/nemotron-3.5-super-vl:free');
    expect(defaultSettings.comparisonModel, 'nvidia/nemotron-3.5-super-vl:free');
    final paid = modelOptions.where((o) => !o.model.endsWith(':free'));
    expect(paid.map((o) => o.model),
        containsAll(['nvidia/nemotron-3.5-super-vl', 'anthropic/claude-sonnet-5.5']));
    for (final option in paid) {
      expect(option.description, startsWith('유료'), reason: option.model);
    }
  });

  test('Sonnet 5.5는 고를 수 있지만 기본값은 아니다 (비쌈)', () {
    const sonnet = 'anthropic/claude-sonnet-5.5';
    expect(modelOptions.map((option) => option.model), contains(sonnet));
    expect(defaultSettings.questionModel, isNot(sonnet));
    expect(defaultSettings.comparisonModel, isNot(sonnet));
  });

  test('모든 선택지에 영어 설명이 있다', () {
    for (final option in modelOptions) {
      expect(option.descriptionEn, isNotEmpty, reason: option.model);
    }
  });

  test('목록에 없는 모델은 설명이 없다', () {
    appLanguage.value = AppLanguage.en;
    expect(modelDescriptionOf('unknown/model'), '');
  });
}
