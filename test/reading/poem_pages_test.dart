// S04 노트 디자인 — 쪽 나누기
import 'package:flutter_test/flutter_test.dart';
import 'package:yeobaek/data/fakes/fake_data.dart';
import 'package:yeobaek/data/models/poem.dart';
import 'package:yeobaek/features/reading/poem_pages.dart';

Poem _poem(String poemId) => FakeData.poemById(poemId);
List<String> _rows(String poemId) => poemRows(_poem(poemId));

void main() {
  test('노트에 그릴 줄 — 연이 갈리는 자리에 빈 자리 하나, 행 번호는 차지하지 않는다 (#71)', () {
    final rows = _rows('seosi'); // 9행, 8행 뒤에서 연이 갈린다
    expect(rows, hasLength(10));
    expect(rows[8], isEmpty);
    expect(rows.where((r) => r.isNotEmpty), _poem('seosi').lines);
  });

  test('한 쪽에 다 들어가면 한 쪽 — 서시 9행', () {
    final pages = splitPoemIntoPages(_rows('seosi'), 12);
    expect(pages, hasLength(1));
    expect(pages.single.firstLineNo, 1);
    expect(pages.single.lastLineNo, 9);
    expect(pages.single.lines, _rows('seosi'));
    expect(pages.single.lineNoAt(8), 0); // 빈 자리
    expect(pages.single.lineNoAt(9), 9);
  });

  test('넘치면 연이 끝나는 곳에서 나눈다 — The Road Not Taken 20행을 12줄씩', () {
    final pages = splitPoemIntoPages(_rows('theroadnottaken'), 12);
    expect(pages, hasLength(2));
    // 1 · 2연(1~10행) / 3 · 4연(11~20행) — 사이 빈 자리는 쪽이 바뀌는 것으로
    expect(pages[0].firstLineNo, 1);
    expect(pages[0].lastLineNo, 10);
    expect(pages[1].firstLineNo, 11);
    expect(pages[1].lastLineNo, 20);
  });

  test('진달래꽃 12행을 10줄씩 — 두 연씩', () {
    final pages = splitPoemIntoPages(_rows('jindallae'), 10);
    expect(pages.map((p) => [p.firstLineNo, p.lastLineNo]), [
      [1, 6],
      [7, 12],
    ]);
  });

  test('행 번호는 시 전체 기준 그대로 — 멈춘 줄 · 집계와 맞게', () {
    final poem = _poem('theroadnottaken');
    final second = splitPoemIntoPages(poemRows(poem), 12)[1];
    for (var i = 0; i < second.lines.length; i++) {
      if (second.lines[i].isEmpty) continue;
      expect(second.lines[i], poem.lineAt(second.lineNoAt(i)));
    }
  });

  test('연 하나가 한 쪽보다 길면 줄 수대로 자른다', () {
    final pages = splitPoemIntoPages(['가', '나', '다', '라', '마'], 2);
    expect(pages.map((p) => p.lines), [
      ['가', '나'],
      ['다', '라'],
      ['마'],
    ]);
  });

  test('쪽 앞뒤의 빈 줄은 버린다', () {
    final pages = splitPoemIntoPages(['', '가', '', '', '나', ''], 3);
    for (final page in pages) {
      expect(page.lines.first, isNotEmpty);
      expect(page.lines.last, isNotEmpty);
    }
  });

  test('줄 수 계산 — 적어도 한 줄', () {
    expect(linesPerPageFor(370, 36), 10);
    expect(linesPerPageFor(10, 36), 1);
    expect(linesPerPageFor(double.infinity, 36), 1);
  });
}
