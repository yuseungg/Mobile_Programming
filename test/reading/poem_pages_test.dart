// S04 노트 디자인 — 쪽 나누기
import 'package:flutter_test/flutter_test.dart';
import 'package:yeobaek/data/fakes/fake_data.dart';
import 'package:yeobaek/features/reading/poem_pages.dart';

List<String> _lines(String poemId) => FakeData.poemById(poemId).lines;

void main() {
  test('한 쪽에 다 들어가면 한 쪽 — 서시 10줄', () {
    final pages = splitPoemIntoPages(_lines('seosi'), 12);
    expect(pages, hasLength(1));
    expect(pages.single.firstLineNo, 1);
    expect(pages.single.lines, _lines('seosi'));
  });

  test('넘치면 연이 끝나는 곳에서 나눈다 — The Road Not Taken 23줄을 12줄씩', () {
    final pages = splitPoemIntoPages(_lines('theroadnottaken'), 12);
    expect(pages, hasLength(2));
    // 1 · 2연(1~11행, 6행은 연 구분) / 3 · 4연(13~23행) — 12행 빈 줄은 쪽이 바뀌는 것으로
    expect(pages[0].firstLineNo, 1);
    expect(pages[0].lastLineNo, 11);
    expect(pages[1].firstLineNo, 13);
    expect(pages[1].lastLineNo, 23);
  });

  test('진달래꽃 15줄을 10줄씩 — 두 연씩', () {
    final pages = splitPoemIntoPages(_lines('jindallae'), 10);
    expect(pages.map((p) => [p.firstLineNo, p.lastLineNo]), [
      [1, 7],
      [9, 15],
    ]);
  });

  test('행 번호는 시 전체 기준 그대로 — 멈춘 줄 · 집계와 맞게', () {
    final lines = _lines('theroadnottaken');
    final second = splitPoemIntoPages(lines, 12)[1];
    for (var i = 0; i < second.lines.length; i++) {
      expect(second.lines[i], lines[second.lineNoAt(i) - 1]);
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
