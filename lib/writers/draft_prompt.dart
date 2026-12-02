// 주인: D — 초안 모델에게 주는 지시문 (S06 「정리 · 저장」)
//
// 초안은 **사용자의 해석으로 저장된다.** 모델의 일은 생각을 보태는 것이 아니라
// 사용자가 흩어 놓은 말을 한 덩어리로 잇는 것이다. 그래서 재료에는 첫 낱말과
// **사용자가 한 말만** 넣는다 — AI의 질문도, 시 원문도 넣지 않는다. 넣으면
// 그 말을 끌어 쓴다.
//
// 걸러내는 쪽은 draft_guard.dart다. 지시문만으로는 새어 나온다.

import '../agent/output_guard.dart';
import '../data/models/settings.dart';
import 'draft_guard.dart';
import 'draft_writer.dart';

/// 초안 하나를 쓰게 하는 메시지 묶음 (툴 없이 한 번 부른다)
List<Map<String, Object?>> buildDraftMessages({
  required DraftRequest request,
  required Tone tone,
}) => [
  {'role': 'system', 'content': _systemPrompt(request, tone)},
  {'role': 'user', 'content': _materials(request)},
];

String _systemPrompt(DraftRequest request, Tone tone) =>
    request.isEnglish ? _englishSystemPrompt(tone) : _koreanSystemPrompt(tone);

String _englishSystemPrompt(Tone tone) {
  final forbiddenWords = [
    ...OutputGuard.forbiddenWordsEnglish,
    ...OutputGuard.forbiddenWords,
  ].map((word) => '"$word"').join(', ');
  final toneRule = switch (tone) {
    Tone.plain => '- Keep the tone plain.',
    Tone.gentle => '- Keep the tone gentle.',
  };

  return '''
A person read a poem and wrote down scattered thoughts. You join those thoughts
into one short paragraph that the person will save as their own interpretation.

Rules
- Use **only what the person wrote** below. Do not add ideas, feelings or meanings of your own.
- Keep the person's words. You may reorder them, join them and smooth the grammar between them.
- Write in the first person, as the person. Do not write about the person.
- Do not translate. If the person wrote in Korean, keep those words in Korean.
- Put in quotation marks only words the person wrote, exactly as written.
- Do not ask questions. Do not use a question mark.
- Do not judge the interpretation, and never use words like $forbiddenWords.
- Finish within ${DraftGuard.maxChars} characters. Write only the paragraph, nothing else.
$toneRule
''';
}

String _koreanSystemPrompt(Tone tone) {
  final forbiddenWords = OutputGuard.forbiddenWords
      .map((word) => '"$word"')
      .join(', ');
  final toneRule = switch (tone) {
    Tone.plain => '- 말투는 담백하게.',
    Tone.gentle => '- 말투는 부드럽게.',
  };

  return '''
한 사람이 시를 읽고 생각을 토막토막 적었다. 너는 그 토막들을 이어
그 사람이 자기 해석으로 저장할 짧은 한 문단을 만든다.

규칙
- 아래에 **그 사람이 쓴 말만** 쓴다. 네 생각 · 느낌 · 의미를 보태지 않는다.
- 그 사람의 낱말을 살린다. 순서를 바꾸고, 잇고, 조사와 어미를 다듬는 것까지만 한다.
- 그 사람이 말하듯 1인칭으로 적는다. 그 사람에 대해 적지 않는다.
- 번역하지 않는다. 영어로 쓴 말은 영어 그대로 둔다.
- 그 사람이 쓴 말이 아니면 따옴표에 넣지 않는다. 인용은 쓴 그대로 옮긴다.
- 질문하지 않는다. 물음표를 쓰지 않는다.
- 해석을 평가하지 않는다. $forbiddenWords 같은 말은 쓰지 않는다.
- ${DraftGuard.maxChars}자 안에서 끝낸다. 문단만 적고 다른 말을 붙이지 않는다.
$toneRule
''';
}

String _materials(DraftRequest request) {
  final english = request.isEnglish;
  final words = [
    for (var i = 0; i < request.myWords.length; i++)
      '${i + 1}. ${request.myWords[i]}',
  ].join('\n');
  return english
      ? 'First word: ${request.firstWord}\n\n[What the person wrote]\n$words\n'
      : '첫 낱말: ${request.firstWord}\n\n[그 사람이 쓴 말]\n$words\n';
}

/// 걸렸을 때 이유를 알려 주고 다시 쓰게 하는 안내 — [request]의 언어로
String draftRewriteInstruction(
  List<DraftViolation> violations,
  DraftRequest request,
) {
  final reasons = violations
      .map(
        (violation) =>
            draftViolationReason(violation, english: request.isEnglish),
      )
      .join(', ');
  if (request.isEnglish) {
    return '(App note) Your last draft broke the rules: $reasons. '
        'Write it again using only what the person wrote, '
        'within ${DraftGuard.maxChars} characters.';
  }
  return '(앱 안내) 방금 초안은 규칙에 맞지 않았다: $reasons. '
      '그 사람이 쓴 말만으로, ${DraftGuard.maxChars}자 안에서 다시 적어 줘.';
}
