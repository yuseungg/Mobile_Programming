// 주인: D — 초안 모델에게 주는 지시문 (S06 「정리 · 저장」)
//
// 초안은 **사용자의 해석으로 저장된다.** 모델의 일은 생각을 보태는 것이 아니라
// 사용자가 흩어 놓은 말을 한 덩어리로 짜는 것이다. 재료는 첫 낱말 · **사용자가 한 말** ·
// 사용자가 짚은 시의 줄이다.
//
// AI의 질문은 **맥락으로만** 준다 (12/02 B). 답만 주면 「좀 다르긴 하네」가 무엇이
// 무엇과 다르다는 건지 몰라서, 모델이 한 말을 마침표로 이어 붙이기만 했다. 질문의
// 표현 · 생각은 옮기지 말라고 하고, 검사(draft_guard.dart)도 질문을 기준에 넣지 않는다 —
// 질문의 말을 끌어오면 비율이 떨어져 걸린다. 질문이 가리킨 행 번호 · 시 구절은 쓸 수 있다.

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
A person read a poem and talked with an AI, answering in scattered pieces. You turn
those answers into one short paragraph that the person will save as their own interpretation.

Rules
- Your material is **only the person's answers and the poem lines they pointed to.** Do not add ideas, feelings or meanings of your own.
- Read the AI's questions only to understand what a short answer is about. Do not carry the questions' wording or ideas into the draft.
  You may use the line numbers and poem words the question pointed to. (If the question was "Does line 7 feel as intense as line 4?" and the answer was "a bit different", write "Line 7 feels a bit different from line 4.")
- Build complete sentences from the pieces: reorder them, merge what overlaps, and connect them with words like "so" or "but". Keep the person's words.
- Do not add comparisons, reasons or degrees the person did not say. (Do not stretch "I like cats" into "I like cats, so the cat stands out more.")
- Leave out what is not about the poem (small talk, greetings, questions to the AI).
- The first word is a hint about the topic. Do not write it as a sentence of its own.
- Write in the first person, as the person. Do not write about the person.
- Do not translate. If the person wrote in Korean, keep those words in Korean.
- Put in quotation marks only the person's own words or the poem's words from the lines they pointed to, exactly as written.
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
한 사람이 시를 읽고 AI와 이야기하며 생각을 토막토막 답했다. 너는 그 답들을 모아
그 사람이 자기 해석으로 저장할 짧은 한 문단을 만든다.

규칙
- 재료는 **그 사람이 한 답과 그 사람이 짚은 시의 줄뿐이다.** 네 생각 · 느낌 · 의미를 보태지 않는다.
- AI 질문은 짧은 답이 무엇에 대한 말인지 알기 위해서만 본다. 질문의 표현이나 생각을 초안에 옮기지 않는다.
  질문이 가리킨 행 번호와 시 구절은 써도 된다. (예: 질문이 「7행도 4행처럼 강렬한가요?」이고 답이 「좀 다르네」면 「7행은 4행과 좀 다르다」)
- 토막을 합쳐 완성된 문장으로 짠다. 순서를 바꾸고, 겹치는 말을 줄이고, 「그래서」 「그런데」 같은 이음말로 잇는다. 그 사람의 낱말은 살린다.
- 그 사람이 말하지 않은 비교 · 이유 · 정도를 덧붙이지 않는다. (「고양이가 좋아」를 「고양이가 좋아서 더 눈에 들어온다」로 늘리지 않는다)
- 시와 상관없는 말(잡담, 인사, AI에게 한 질문)은 뺀다.
- 첫 낱말은 주제를 알려 주는 힌트다. 첫 낱말만 따로 한 문장으로 쓰지 않는다.
- 그 사람이 말하듯 1인칭으로 적는다. 그 사람에 대해 적지 않는다.
- 번역하지 않는다. 영어로 쓴 말은 영어 그대로 둔다.
- 따옴표에는 그 사람이 쓴 말이나 짚은 줄의 시 구절만 쓴 그대로 넣는다.
- 질문하지 않는다. 물음표를 쓰지 않는다.
- 해석을 평가하지 않는다. $forbiddenWords 같은 말은 쓰지 않는다.
- ${DraftGuard.maxChars}자 안에서 끝낸다. 문단만 적고 다른 말을 붙이지 않는다.
$toneRule
''';
}

String _materials(DraftRequest request) {
  final english = request.isEnglish;
  final lines = [
    for (final line in request.pointedLines)
      english ? 'Line ${line.lineNo}: ${line.text}' : '${line.lineNo}행: ${line.text}',
  ].join('\n');
  // 대화 순서 그대로. AI 질문은 앞에 표시를 달아 「참고」임을 알린다
  final flow = [
    for (final message in request.conversation)
      if (message.text.trim().isNotEmpty)
        message.isUser
            ? '${english ? 'The person' : '그 사람'}: ${message.text.trim()}'
            : '(${english ? 'AI question, for context only' : 'AI 질문 — 참고만'}) ${message.text.trim()}',
  ].join('\n');
  return english
      ? 'First word (a topic hint): ${request.firstWord}\n\n'
          '[Lines the person pointed to — quote them exactly as written]\n${lines.isEmpty ? '(none)' : lines}\n\n'
          '[The conversation — use only what the person said]\n$flow\n'
      : '첫 낱말 (주제 힌트): ${request.firstWord}\n\n'
          '[그 사람이 짚은 줄 — 인용은 이대로]\n${lines.isEmpty ? '(없음)' : lines}\n\n'
          '[대화 — 그 사람이 한 말만 재료]\n$flow\n';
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
        'Write it again using only what the person said and the lines they pointed to, '
        'without the AI questions\' wording, within ${DraftGuard.maxChars} characters.';
  }
  return '(앱 안내) 방금 초안은 규칙에 맞지 않았다: $reasons. '
      '그 사람이 한 말과 짚은 줄만으로, AI 질문의 표현은 빼고 ${DraftGuard.maxChars}자 안에서 다시 적어 줘.';
}
