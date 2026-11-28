// S04 노트 디자인 — 긴 시를 쪽으로 나눈다 (claude/여백-노트-디자인.md 「페이지 넘기기」)
//
// 노트 안에서 스크롤하지 않고 쪽을 넘긴다. 한 쪽에 들어가는 줄 수는 화면 높이와
// 줄 높이로 정하고, 가능하면 연이 끝나는 곳(빈 줄)에서 나눈다.
import 'dart:math' as math;

/// 시의 한 쪽. 행 번호는 시 전체 기준(1부터)을 그대로 쓴다 — 멈춘 줄 · 집계가 쪽과 상관없이 맞게.
class PoemPage {
  const PoemPage({required this.firstLineNo, required this.lines});

  /// 이 쪽 첫 줄의 행 번호 (시 전체 기준, 1부터)
  final int firstLineNo;

  /// 이 쪽의 줄들. 빈 문자열은 연 구분 (행 번호를 하나 차지한다)
  final List<String> lines;

  int get lastLineNo => firstLineNo + lines.length - 1;

  /// 이 쪽 [index]번째 줄의 행 번호
  int lineNoAt(int index) => firstLineNo + index;
}

/// 높이 [height] 안에 줄 높이 [lineHeight]로 몇 줄 들어가는지 (적어도 한 줄)
int linesPerPageFor(double height, double lineHeight) {
  if (lineHeight <= 0 || height.isNaN || height.isInfinite) return 1;
  return math.max(1, (height / lineHeight).floor());
}

/// [lines]를 한 쪽에 [linesPerPage]줄까지 나눈다.
///
/// - 한 쪽이 넘치면, 그 쪽 안의 마지막 연 구분(빈 줄)에서 자른다
/// - 연 하나가 한 쪽보다 길면 어쩔 수 없이 줄 수대로 자른다
/// - 쪽의 맨 앞 · 맨 뒤 빈 줄은 버린다 (연 구분은 쪽이 바뀌는 것으로 보인다)
List<PoemPage> splitPoemIntoPages(List<String> lines, int linesPerPage) {
  final perPage = math.max(1, linesPerPage);
  final pages = <PoemPage>[];
  var start = 0;
  while (start < lines.length) {
    while (start < lines.length && lines[start].isEmpty) {
      start++;
    }
    if (start >= lines.length) break;

    var end = math.min(start + perPage, lines.length); // 이 쪽은 [start, end)
    // 다음 줄이 연 구분이 아니면 = 연 한가운데서 잘림 → 이 쪽 안의 마지막 빈 줄에서 자른다
    if (end < lines.length && lines[end].isNotEmpty) {
      for (var i = end - 1; i > start; i--) {
        if (lines[i].isEmpty) {
          end = i;
          break;
        }
      }
    }

    var last = end;
    while (last > start && lines[last - 1].isEmpty) {
      last--;
    }
    pages.add(PoemPage(
      firstLineNo: start + 1,
      lines: List.unmodifiable(lines.sublist(start, last)),
    ));
    start = end;
  }
  return pages;
}
