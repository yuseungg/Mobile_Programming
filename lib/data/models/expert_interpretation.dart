// 주인: C · 용어: docs/여백-네이밍규칙.md 2장 「대조」
// 형식: docs/여백-기획서최종.md 7장 「전문가 해석 형식」

class ExpertInterpretation {
  const ExpertInterpretation({
    required this.label,
    required this.stance,
    required this.claims,
    this.labelEn,
    this.stanceEn,
  });

  final String label; // "전문가 해석 A" — 특정 인물 이름을 쓰지 않는다
  final String stance; // 입장
  final List<Claim> claims;

  /// 화면이 EN일 때 쓰는 영어판. 없으면 한국어 그대로 쓴다.
  final String? labelEn;
  final String? stanceEn;

  /// 영어판 — 영어 글이 없는 칸은 한국어 그대로.
  /// 전에는 EN으로 바꿔도 S07 전문가 해석이 한국어로만 나왔다 (태블릿 12/04).
  ExpertInterpretation get english => ExpertInterpretation(
        label: labelEn ?? label,
        stance: stanceEn ?? stance,
        claims: [
          for (final claim in claims)
            Claim(lines: claim.lines, point: claim.pointEn ?? claim.point),
        ],
      );
}

class Claim {
  const Claim({required this.lines, required this.point, this.pointEn});

  final List<int> lines; // 근거 행 번호 (1부터)
  final String point; // 주장 내용
  final String? pointEn; // 주장 내용 영어판
}

/// 내 해석과 전문가 해석의 관계 — 근거 행 겹침으로 코드가 계산한다 (기획서 4장)
enum Relation {
  sameLines, // 같은 곳을 봤어요
  partialOverlap, // 같은 줄에서 출발했어요
  differentLines, // 이 해석은 N행을 중심으로 읽었어요
}
