// 주인: C — 설정(S10 · S11) 선택지와 기본값을 모아두는 곳
//
// 기본값은 요건 (a) 「무료 대형 멀티모달 모델」 — nvidia/nemotron-3.5-super-vl:free.
//   12-02엔 계정 ZDR(데이터 보관 안 함) 때문에 :free가 404였는데, 교수님이 ZDR을 풀어서
//   12-05 갤럭시 탭에서 :free로 네 편 다 대화 · 힌트 · 비교가 됨.
//   :free는 계정 전체가 분당 20회 · 하루 50회(크레딧 $10 이상 산 계정은 1000회)를 나눠 쓴다.
//   다른 팀과 겹치면 429 → 준비된 질문으로 넘어감. 시연 때는 S11에서 아래 유료 모델로.
//   하루 한도 $10은 앱이 아니라 OpenRouter 키의 사용 한도로 건다.
//   - nvidia/nemotron-3.5-super-vl:free — 기본값. 아래 유료판과 같은 모델 (120B MoE, 12B 활성)
//   - nvidia/nemotron-3.5-super-vl — 글 · 이미지 · 영상. 입력 $0.15 · 출력 $0.47 / 1M 토큰.
//     verify_quote · search_poem_lines · compare_with_experts 모두 제대로 부름 (11-25 무료판).
//     유료판은 12-02에 verify_quote 한 번만 확인함
//     속으로 생각하게 두면 질문 하나에 17~35초라 앱은 생각을 끄고 부른다 (OpenRouterClient.reasoningOff)
//   - nvidia/nemotron-3.5-lightning — 글만. 입력 $0.05 · 출력 $0.16 / 1M 토큰. verify_quote 부름 (12-02)
//   - anthropic/claude-sonnet-5.5 — 글 · 이미지. 입력 $2 · 출력 $10 / 1M 토큰 (super-vl의 약 13~20배).
//     생각을 끌 수 없는 모델이다 (끄라고 하면 400 「Reasoning is mandatory」) → 클라이언트가 켠 채로
//     한 번 더 보낸다. 짧은 툴 호출은 켠 채로도 1~2초, 생각 토큰 0 (12-02 실측)
//   뺀 것: dots-studio/dots-3-note-preview(2026-11-25 내려감, 404),
//          baidu/ernie-5.5-flash-preview(글만 받고, 저장 뒤 전문가 해석을 지어냄),
//          google/gemma 계열(호출이 되지 않음, 429)
//   바뀌면 이 파일만 고친다. 저장된 모델이 목록에 없으면 기본값으로 읽힌다 (PrefsSettingsRepository).

import '../app/language.dart';
import 'models/settings.dart';

/// S11 모델 선택지. 질문 모델 · 비교 모델 둘 다 이 목록에서 고른다.
/// 설명은 화면 오른쪽 위 KR / EN을 따른다 — 화면에서는 [modelDescriptionOf]로 꺼낸다.
const modelOptions = <({String model, String description, String descriptionEn})>[
  (
    model: 'nvidia/nemotron-3.5-super-vl:free',
    description: '무료 · 이미지도 읽음 · 신중함',
    descriptionEn: 'Free · reads images too · careful',
  ),
  (
    model: 'nvidia/nemotron-3.5-super-vl',
    description: '유료 · 무료판과 같은 모델',
    descriptionEn: 'Paid · same model as the free one',
  ),
  (
    model: 'nvidia/nemotron-3.5-lightning',
    description: '유료 · 글만 읽음 · 쌈',
    descriptionEn: 'Paid · text only · cheap',
  ),
  (
    model: 'anthropic/claude-sonnet-5.5',
    description: '유료 · 이미지도 읽음 · 비쌈',
    descriptionEn: 'Paid · reads images too · pricey',
  ),
];

/// 모델 이름 → S10 · S11에 함께 보여 줄 짧은 설명 (지금 고른 언어로). 목록에 없으면 ''.
String modelDescriptionOf(String model) {
  for (final option in modelOptions) {
    if (option.model == model) {
      return isEnglish ? option.descriptionEn : option.description;
    }
  }
  return '';
}

/// 처음 설치했을 때의 설정. 질문 · 비교 모두 무료 대형 멀티모달 모델 (요건 a).
const defaultSettings = Settings(
  questionModel: 'nvidia/nemotron-3.5-super-vl:free',
  comparisonModel: 'nvidia/nemotron-3.5-super-vl:free',
  tone: Tone.plain,
);
