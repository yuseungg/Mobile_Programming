// S04 노트 디자인 — 긴 시를 쪽으로 나눈다 (claude/여백-노트-디자인.md 「페이지 넘기기」)
//
// 노트 안에서 스크롤하지 않고 쪽을 넘긴다. 한 쪽에 들어가는 줄 수는 화면 높이와
// 줄 높이로 정하고, 가능하면 연이 끝나는 곳에서 나눈다.
//
// 연 구분은 행이 아니다 (#71). Poem.lines에는 실제 행만 있고 연이 갈리는 자리는
// Poem.stanzaBreakAfter가 들고 있다. 노트에는 그 자리를 빈 줄 하나로 그리므로,
// 여기서는 「노트에 그릴 줄」(행 + 빈 자리)로 펼친 뒤 나누고, 빈 자리는 행 번호를 받지 않는다.
import 'dart:math' as math;

import '../../data/models/poem.dart';

/// 노트에 그릴 줄 — 실제 행은 그 글, 연 사이 빈 자리는 빈 문자열.
/// (빈 자리는 행 번호를 차지하지 않는다)
List<String> poemRows(Poem poem) => [
      for (var i = 0; i < poem.lines.length; i++) ...[
        poem.lines[i],
        if (poem.breaksAfter(i + 1) && i < poem.lines.length - 1) '',
      ],
    ];

/// 시의 한 쪽. 행 번호는 시 전체 기준(1부터)을 그대로 쓴다 — 멈춘 줄 · 집계가 쪽과 상관없이 맞게.
class PoemPage {
  const PoemPage({required this.lines, required this.lineNos});

  /// 이 쪽에 그릴 줄들. 빈 문자열은 연 사이 빈 자리
  final List<String> lines;

  /// [lines]와 같은 길이 — 그 줄의 행 번호. 빈 자리는 0
  final List<int> lineNos;

  /// 이 쪽 첫 행의 행 번호
  int get firstLineNo => lineNos.firstWhere((n) => n > 0, orElse: () => 0);

  /// 이 쪽 마지막 행의 행 번호
  int get lastLineNo => lineNos.lastWhere((n) => n > 0, orElse: () => 0);

  /// 이 쪽 [index]번째 줄의 행 번호 (빈 자리는 0)
  int lineNoAt(int index) => lineNos[index];
}

/// 높이 [height] 안에 줄 높이 [lineHeight]로 몇 줄 들어가는지 (적어도 한 줄)
int linesPerPageFor(double height, double lineHeight) {
  if (lineHeight <= 0 || height.isNaN || height.isInfinite) return 1;
  return math.max(1, (height / lineHeight).floor());
}

/// 노트에 그릴 줄 [rows](빈 문자열 = 연 사이 빈 자리)를 한 쪽에 [linesPerPage]줄까지 나눈다.
///
/// - 한 쪽이 넘치면, 그 쪽 안의 마지막 빈 자리에서 자른다
/// - 연 하나가 한 쪽보다 길면 어쩔 수 없이 줄 수대로 자른다
/// - 쪽의 맨 앞 · 맨 뒤 빈 자리는 버린다 (연 구분은 쪽이 바뀌는 것으로 보인다)
/// - 행 번호는 빈 자리를 세지 않고 1부터 매긴다
List<PoemPage> splitPoemIntoPages(List<String> rows, int linesPerPage) {
  // 줄마다 행 번호 (빈 자리는 0)
  final numbers = <int>[];
  var next = 1;
  for (final row in rows) {
    numbers.add(row.isEmpty ? 0 : next++);
  }

  final perPage = math.max(1, linesPerPage);
  final pages = <PoemPage>[];
  var start = 0;
  while (start < rows.length) {
    while (start < rows.length && rows[start].isEmpty) {
      start++;
    }
    if (start >= rows.length) break;

    var end = math.min(start + perPage, rows.length); // 이 쪽은 [start, end)
    // 다음 줄이 빈 자리가 아니면 = 연 한가운데서 잘림 → 이 쪽 안의 마지막 빈 자리에서 자른다
    if (end < rows.length && rows[end].isNotEmpty) {
      for (var i = end - 1; i > start; i--) {
        if (rows[i].isEmpty) {
          end = i;
          break;
        }
      }
    }

    var last = end;
    while (last > start && rows[last - 1].isEmpty) {
      last--;
    }
    pages.add(PoemPage(
      lines: List.unmodifiable(rows.sublist(start, last)),
      lineNos: List.unmodifiable(numbers.sublist(start, last)),
    ));
    start = end;
  }
  return pages;
}
