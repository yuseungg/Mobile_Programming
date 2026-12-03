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
    this.poemLines = const [],
    this.evidenceLines = const [],
  });

  final String poemId;

  /// 시 원문 (1행이 0번). 다 주지는 않는다 — 그 사람이 짚은 줄([pointedLines])만 재료로 쓴다.
  /// 「4행. 미친 봄」만으로는 4행이 무슨 줄인지 모델이 몰라서 문장을 못 짰다 (B, 태블릿 12/02)
  final List<String> poemLines;

  /// S05에서 확인된 근거 행
  final List<int> evidenceLines;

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

  /// 대화에서 짚은 줄 — 근거 행 + 대화(사용자 말 · AI 질문)에 나온 「N행」 · 「line N」.
  /// 시 안의 번호만, 작은 번호부터. 「좀 다르네」 같은 답은 질문이 가리킨 줄이 있어야 문장이 된다
  List<({int lineNo, String text})> get pointedLines {
    final numbers = <int>{...evidenceLines};
    for (final message in conversation) {
      for (final match in _lineReference.allMatches(message.text)) {
        final listed = match.group(1) ?? match.group(2)!;
        for (final digits in RegExp(r'\d+').allMatches(listed)) {
          numbers.add(int.parse(digits.group(0)!));
        }
      }
    }
    final sorted = numbers.where((n) => n >= 1 && n <= poemLines.length).toList()..sort();
    return [for (final n in sorted) (lineNo: n, text: poemLines[n - 1])];
  }

  /// 비율 검사의 기준 — 첫 낱말 · 사용자 말 · 짚은 줄의 「N행」 이름표.
  /// **시 구절은 넣지 않는다** (#96 D 리뷰): 넣으면 따옴표로 시 구절을 끼운 지어낸 문장이
  /// 그 글자들 덕에 통과했다. **AI 질문도 넣지 않는다** — 맥락으로만 준다
  List<String> get mySources => [
    firstWord,
    ...myWords,
    for (final line in pointedLines) isEnglish ? 'line ${line.lineNo}' : '${line.lineNo}행',
  ];

  /// 따옴표 검사의 기준 — [mySources]에 짚은 줄의 시 원문을 더한다 (시 구절은 인용해도 된다)
  List<String> get sources => [
    ...mySources,
    for (final line in pointedLines) line.text,
  ];
}

// 「6행」 · 영어 「line 6」 · 「lines 2 and 6」 (lib/agent/tools/poem_text.dart와 같은 꼴)
final _lineReference = RegExp(
  r'(\d+)\s*행|\blines?\s+(\d+(?:\s*(?:,|and|or|&)\s*\d+)*)',
  caseSensitive: false,
);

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
