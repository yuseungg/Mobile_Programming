// 주인: A — 툴들이 같이 쓰는 글자 다듬기
import '../../data/models/poem.dart';

const _quoteMarks = '\'"‘’“”「」『』';
const _edgePunctuation = '.,!?…·';
final _spaces = RegExp(r'\s+');
// "6행" · 영어 "line 6" · "lines 2 and 6" · "Lines 2, 6"
final _lineReference = RegExp(
  r'(\d+)\s*행|\blines?\s+(\d+(?:\s*(?:,|and|or|&)\s*\d+)*)',
  caseSensitive: false,
);
final _digits = RegExp(r'\d+');

/// 공백을 한 칸으로 줄이고, 앞뒤의 따옴표 · 문장부호를 뗀다.
String normalizeQuote(String text) {
  var result = collapseSpaces(text);
  bool isEdge(String char) =>
      char == ' ' || _quoteMarks.contains(char) || _edgePunctuation.contains(char);
  while (result.isNotEmpty && isEdge(result[0])) {
    result = result.substring(1);
  }
  while (result.isNotEmpty && isEdge(result[result.length - 1])) {
    result = result.substring(0, result.length - 1);
  }
  return result;
}

/// 공백만 한 칸으로 줄인다. 사용자 말 안에 구절이 들어 있는지 볼 때 쓴다.
String collapseSpaces(String text) => text.replaceAll(_spaces, ' ').trim();

/// 글에서 "N행"(영어는 "line N")으로 짚은 번호 전부. 시에 있는지는 보지 않는다
List<int> lineNumbersNamed(String text) => [
      for (final match in _lineReference.allMatches(text))
        if (match.group(1) case final korean?)
          ?int.tryParse(korean)
        else
          for (final number in _digits.allMatches(match.group(2)!))
            ?int.tryParse(number.group(0)!),
    ];

/// 글에서 "N행"(영어는 "line N")으로 짚은 행 번호. 나온 순서대로, 시에 실제로 있는 행만 (1부터)
List<int> lineNosMentioned(String text, Poem poem) {
  final lineNos = <int>[];
  for (final lineNo in lineNumbersNamed(text)) {
    final isRealLine = lineNo >= 1 &&
        lineNo <= poem.lines.length &&
        poem.lineAt(lineNo).isNotEmpty;
    if (isRealLine && !lineNos.contains(lineNo)) lineNos.add(lineNo);
  }
  return lineNos;
}
