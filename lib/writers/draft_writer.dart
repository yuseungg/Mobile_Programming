// 주인: D — S06 초안 다듬기 (기획서 F4 「정리 · 저장」, 이슈 #64)
//
// ── 무엇을 다듬나 ──
// S06은 대화에서 **사용자가 한 말만** 모아 초안을 만든다. 모아만 두면 말이
// 토막토막이라(「부끄러움이 걸렸어」 「6행이 다짐처럼 들려」) 사람이 다시 쓰게 된다.
// 그 재료를 **그 사람의 말 그대로** 한 문단으로 잇는 것이 이 포트다.
//
// ── 모델이 해도 되는 것과 안 되는 것 ──
// 되는 것: 순서 바꾸기 · 이어 붙이기 · 조사와 어미 다듬기 · 겹치는 말 줄이기.
// 안 되는 것: **사용자가 하지 않은 말을 보태는 것.** 해석을 대신 쓰는 것이
// 아니다 (기획서 4장 「내가 쓴 것을 가장 무겁게」).
//
// 그래서 재료는 **사용자가 한 말뿐이다.** AI가 한 말은 재료에 넣지 않는다 —
// 넣으면 AI의 문장이 「내 해석」으로 저장된다. 검사(draft_guard.dart)도 같은
// 기준으로 본다.
//
// ── 실패해도 저장은 막지 않는다 ──
// 키가 없거나 호출이 늦거나 검사에 걸리면 [DraftText.isFallback]이 참인 값을
// 돌려준다. 그때 S06은 「모은 말 그대로」를 쓰면 된다 — 그것이 기획서의 MVP
// 동작이다. 그래서 write는 예외를 던지지 않는다 (기획서 9장).
//
// 구현은 둘이다.
//  - [OpenRouterDraftWriter] (openrouter_draft_writer.dart) — 모델이 다듬는다
//  - [FakeDraftWriter] (fake_draft_writer.dart) — 한 말을 그대로 모은다

import '../app/language.dart';
import '../data/models/chat_message.dart';

/// 초안 하나를 다듬기 위해 필요한 것
class DraftRequest {
  const DraftRequest({
    required this.poemId,
    required this.firstWord,
    required this.conversation,
    required this.language,
  });

  final String poemId;

  /// S04에서 고른 첫 낱말. 사용자가 고른 말이라 재료에 들어간다.
  final String firstWord;

  /// 대화 전체. 재료로 쓰는 것은 이 중 **사용자가 한 말뿐이다** ([myWords]).
  final List<ChatMessage> conversation;

  /// 지시문과 대체 문장의 언어. 화면 언어를 그대로 받는다.
  ///
  /// **사용자가 쓴 말을 이 언어로 옮기지는 않는다.** 한국어로 말한 사람의
  /// 초안이 영어가 되면 「내 말」이 아니다 — 지시문이 그것을 막고, 검사는
  /// 사용자가 쓴 글자에 기대어 본다.
  final AppLanguage language;

  bool get isEnglish => language == AppLanguage.en;

  /// 재료 — 사용자가 한 말만, 말한 순서대로
  List<String> get myWords => [
    for (final message in conversation)
      if (message.isUser && message.text.trim().isNotEmpty) message.text.trim(),
  ];

  /// 검사와 지시문이 기대는 글. 첫 낱말도 사용자가 고른 말이다.
  List<String> get sources => [firstWord, ...myWords];
}

/// 다듬어진 초안
class DraftText {
  const DraftText(this.text, {this.isFallback = false});

  final String text;

  /// 모델이 다듬은 것이 아니라 한 말을 그대로 모은 것인가.
  /// S06은 이 값이 참이면 「AI 초안」이라고 말하지 않는다 —
  /// 모델이 쓴 초안만 「그대로는 저장 못 함」 규칙에 걸린다.
  final bool isFallback;
}

abstract interface class DraftWriter {
  /// 초안 하나를 다듬는다. 실패해도 예외를 던지지 않는다 —
  /// 저장은 잠금 해제와 뱃지의 분기점이라, 초안 때문에 막히면 안 된다.
  Future<DraftText> write(DraftRequest request);
}
