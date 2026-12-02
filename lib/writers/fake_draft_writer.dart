// 주인: D — 모델 없이 초안을 채우는 구현 (기획서 9장 「오프라인·실패 처리」)
//
// 기획서의 MVP 동작 그대로다: 대화에서 **사용자가 한 말만** 모은다.
// 다듬지 않는다 — 말을 바꾸는 것은 모델이 하는 일이고, 여기는 모델이 없을 때
// 들어오는 자리다. 지어내는 것보다 토막난 내 말이 낫다.
//
// 모은 말이 아예 없으면 빈 글을 돌려준다. S06은 그때 빈 칸을 보여 준다 —
// 사용자가 한 말이 없는데 초안이 생기면 그게 지어낸 것이다.

import 'draft_writer.dart';

class FakeDraftWriter implements DraftWriter {
  const FakeDraftWriter();

  @override
  Future<DraftText> write(DraftRequest request) async =>
      DraftText(joinMyWords(request.myWords), isFallback: true);
}

/// 사용자가 한 말을 말한 순서대로 잇는다.
///
/// 문장 끝이 없는 말에는 마침표를 붙인다 — 토막을 그냥 이으면 어디서 끊기는지
/// 알 수 없다. 글자를 바꾸거나 빼지는 않는다.
String joinMyWords(List<String> myWords) {
  final parts = [
    for (final word in myWords)
      if (word.trim().isNotEmpty) _endSentence(word.trim()),
  ];
  return parts.join(' ');
}

const _sentenceEnds = ['.', '!', '?', '。', '！', '？', '…'];

String _endSentence(String text) =>
    _sentenceEnds.any(text.endsWith) ? text : '$text.';
