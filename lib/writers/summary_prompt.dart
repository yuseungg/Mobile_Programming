// 주인: D — 요약 모델에게 주는 지시문 (기획서 F7 「AI 요약」)
//
// 요약은 공개 대화 문서에 담겨 **남이 읽는다.** 그래서 지시문이 막는 것이
// 비교 문장보다 많다: 평가하지 않기(원칙 3), 대화를 그대로 옮기지 않기,
// 대화에 없는 것을 넣지 않기(원칙 6).
//
// 걸러내는 쪽은 summary_guard.dart다. 지시문만으로는 새어 나온다.
//
// 12/08 (B): 「어디서 시작해 어디로 갔는지」 대신 **그 사람이 시를 어떻게 읽었는지**를 적게 함.
// 대답만 모아 적으니 남이 읽으면 무슨 말인지 몰랐음 — AI 질문은 대답의 맥락으로 재료에 이미 들어가 있음
//
// 요청의 언어(SummaryRequest.language)로 쓰게 한다. S06은 한국어 · 영어를 한 번씩
// 따로 청하고, 공개 대화에는 두 벌이 함께 남는다 — 보는 사람의 KR / EN에 맞춰 고른다.

import '../agent/output_guard.dart';
import '../data/models/poem.dart';
import '../data/models/settings.dart';
import 'summary_guard.dart';
import 'summary_writer.dart';

/// 요약 하나를 쓰게 하는 메시지 묶음 (툴 없이 한 번 부른다)
List<Map<String, Object?>> buildSummaryMessages({
  required SummaryRequest request,
  required Poem poem,
  required Tone tone,
}) =>
    [
      {'role': 'system', 'content': _systemPrompt(request, tone)},
      {'role': 'user', 'content': _materials(request, poem)},
    ];

String _systemPrompt(SummaryRequest request, Tone tone) => request.isEnglish
    ? _englishSystemPrompt(request, tone)
    : _koreanSystemPrompt(request, tone);

String _englishSystemPrompt(SummaryRequest request, Tone tone) {
  final forbiddenWords = [
    ...OutputGuard.forbiddenWordsEnglish,
    ...OutputGuard.forbiddenWords,
  ].map((word) => '"$word"').join(', ');
  final toneRule = switch (tone) {
    Tone.plain => '- Keep the tone plain.',
    Tone.gentle => '- Keep the tone gentle.',
  };

  return '''
You turn a conversation that a person had with AI after reading a poem into a short summary
of **how that person read the poem**, attached to their public post. Other people will read it.

Rules
- Write in English.
- Write **only what actually happened** in the conversation. Do not add guesses.
- Write how this person read the poem: which lines they looked at and what they took from them.
- Use the AI's questions as material: they show what each answer was responding to.
  An answer cut off from its question makes no sense, so write the person's reading with that context.
  Do not restate the questions themselves.
- Do not copy the conversation.
- Do not judge the interpretation. Never use words that rate it, such as good, deep or lacking.
  This app never scores or ranks interpretations.
- Put in quotation marks only words that appear exactly in the materials below, in their original language.
  Never put a translation inside quotation marks.
- The conversation started from the first word "${request.firstWord}". Start from there.
- Do not ask questions. Do not use a question mark.
- Do not state meanings, such as "this means ..." or "this symbolizes ...".
- Never use words like $forbiddenWords.
- Finish within ${SummaryGuard.maxSentences} sentences and ${SummaryGuard.maxCharsEnglish} characters. Write only the summary, nothing else.
$toneRule
''';
}

String _koreanSystemPrompt(SummaryRequest request, Tone tone) {
  final forbiddenWords =
      OutputGuard.forbiddenWords.map((word) => '"$word"').join(', ');
  final toneRule = switch (tone) {
    Tone.plain => '- 말투는 담백하게.',
    Tone.gentle => '- 말투는 부드럽게.',
  };

  return '''
너는 한 사람이 시를 읽고 AI와 나눈 대화를 보고, 그 사람이 **시를 어떻게 읽었는지**를
공개 글에 붙는 짧은 요약으로 적는 사람이다. 이 글은 다른 사람들이 읽는다.

규칙
- 대화에 **실제로 있었던 것만** 적는다. 짐작해서 보태지 않는다.
- 이 사람이 시를 어떻게 읽었는지 적는다. 어느 행에서 무엇을 보았고 어떻게 받아들였는지.
- AI 질문은 재료다. 사용자 말이 무엇에 대한 대답인지 알려 준다. 대답만 떼어 놓으면 뜻이 안 통하니
  질문의 맥락을 살려 그 사람의 읽기를 적는다. 질문 자체를 옮기지는 않는다.
- 대화를 그대로 옮기지 않는다.
- 해석을 평가하지 않는다. 좋다 · 깊다 · 아쉽다처럼 값을 매기는 말을 쓰지 않는다.
  이 앱은 해석의 질로 점수나 순위를 주지 않는다.
- 아래 재료에 없는 말을 따옴표에 넣지 않는다. 인용은 재료에 있는 그대로만 옮긴다.
- 첫 낱말 「${request.firstWord}」에서 시작한 대화다. 거기서 출발해 적는다.
- 질문하지 않는다. 물음표를 쓰지 않는다.
- "~을 뜻한다", "~을 상징한다"처럼 단정하지 않는다. "~입니다" 대신 "~요"로 적는다.
- $forbiddenWords 같은 말은 쓰지 않는다.
- ${SummaryGuard.maxSentences}문장 안에서, ${SummaryGuard.maxCharsKorean}자 안에서 끝낸다. 요약만 적고 다른 말을 붙이지 않는다.
$toneRule
''';
}

String _materials(SummaryRequest request, Poem poem) => request.isEnglish
    ? _englishMaterials(request, poem)
    : _koreanMaterials(request, poem);

String _englishMaterials(SummaryRequest request, Poem poem) {
  final numberedLines = [
    for (var lineNo = 1; lineNo <= poem.lines.length; lineNo++)
      if (poem.lineAt(lineNo).isNotEmpty) 'Line $lineNo: ${poem.lineAt(lineNo)}',
  ].join('\n');
  final transcript = [
    for (final message in request.conversation)
      '${message.isUser ? 'User' : 'AI'}: ${message.text}',
  ].join('\n');

  return '''
Poem: ${poem.author}, "${poem.title}"
$numberedLines

First word: ${request.firstWord}

[Conversation]
$transcript

[Final interpretation the user saved]
${request.interpretation.trim().isEmpty ? '(empty)' : request.interpretation.trim()}
''';
}

String _koreanMaterials(SummaryRequest request, Poem poem) {
  final numberedLines = [
    for (var lineNo = 1; lineNo <= poem.lines.length; lineNo++)
      if (poem.lineAt(lineNo).isNotEmpty) '$lineNo행: ${poem.lineAt(lineNo)}',
  ].join('\n');
  final transcript = [
    for (final message in request.conversation)
      '${message.isUser ? '사용자' : 'AI'}: ${message.text}',
  ].join('\n');

  return '''
시: ${poem.author} 「${poem.title}」
$numberedLines

첫 낱말: ${request.firstWord}

[대화]
$transcript

[사용자가 저장한 최종 해석]
${request.interpretation.trim().isEmpty ? '(비어 있음)' : request.interpretation.trim()}
''';
}

/// 걸렸을 때 이유를 알려 주고 다시 쓰게 하는 안내 — [request]의 언어로
String summaryRewriteInstruction(
  List<SummaryViolation> violations,
  SummaryRequest request,
) {
  final reasons = violations
      .map((violation) =>
          summaryViolationReason(violation, english: request.isEnglish))
      .join(', ');
  if (request.isEnglish) {
    return '(App note) Your last summary broke the rules: $reasons. '
        'Write it again in English with only what was in the conversation, '
        'within ${SummaryGuard.maxSentences} sentences, without judging.';
  }
  return '(앱 안내) 방금 요약은 규칙에 맞지 않았다: $reasons. '
      '대화에 있던 것만, ${SummaryGuard.maxSentences}문장 안에서, 평가하지 말고 다시 적어 줘.';
}
