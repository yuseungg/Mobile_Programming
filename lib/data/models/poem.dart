// 주인: C · 용어: docs/여백-네이밍규칙.md 2장
// 행 번호(lineNo)는 1부터 센다. 배열에서 꺼낼 때만 lines[lineNo - 1].
// 연 구분은 행이 아니다 — lines에는 실제 행만 들어가고, 연이 갈리는 자리는
// stanzaBreakAfter가 「그 행 뒤」로 들고 있다. 그래서 서시의 마지막 행은 9행이다.

class Poem {
  const Poem({
    required this.poemId,
    required this.title,
    required this.author,
    required this.year,
    required this.lines,
    required this.creationBackground,
    this.creationBackgroundEn,
    this.stanzaBreakAfter = const [],
  });

  final String poemId; // 로마자 소문자 · 예: seosi
  final String title;
  final String author;
  final int year;
  final List<String> lines; // 실제 행만. 연 구분 빈 줄은 넣지 않는다

  /// 연이 갈리는 자리를 「그 행 뒤」로 적은 행 번호들. 화면에서 빈 자리로 그린다.
  /// 예: 서시는 8행 뒤에서 연이 갈린다 → `[8]`
  final List<int> stanzaBreakAfter;

  /// 창작 배경 (사실만). `context`라는 이름은 쓰지 않는다.
  final String creationBackground;

  /// 창작 배경 영어판 — EN 화면에서 씀. 없으면 한국어 그대로
  final String? creationBackgroundEn;

  /// 1부터 세는 행 번호로 한 줄을 꺼낸다.
  String lineAt(int lineNo) => lines[lineNo - 1];

  /// 이 행 뒤에서 연이 갈리는가.
  bool breaksAfter(int lineNo) => stanzaBreakAfter.contains(lineNo);
}
