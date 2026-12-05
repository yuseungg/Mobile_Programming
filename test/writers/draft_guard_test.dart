// 주인: D — S06 초안 검사. 사용자가 하지 않은 말이 섞였는지 본다.
// 비율 문턱(0.7)이 왜 그 값인지를 실제 예문으로 고정해 둔다 — 문턱을 바꾸면
// 여기서 어느 쪽이 깨지는지 바로 보인다.
import 'package:flutter_test/flutter_test.dart';
import 'package:yeobaek/app/language.dart';
import 'package:yeobaek/data/fakes/fake_data.dart';
import 'package:yeobaek/data/models/chat_message.dart';
import 'package:yeobaek/writers/draft_guard.dart';
import 'package:yeobaek/writers/draft_writer.dart';

DraftRequest _request(
  String firstWord,
  List<String> mine, {
  AppLanguage language = AppLanguage.ko,
  String? aiAsked,
}) => DraftRequest(
  poemId: 'seosi',
  firstWord: firstWord,
  language: language,
  conversation: [
    if (aiAsked != null) ChatMessage(role: ChatRole.assistant, text: aiAsked),
    for (final text in mine) ChatMessage(role: ChatRole.user, text: text),
  ],
);

void main() {
  const aiQuestion = "'별'이 나오는 두 줄 가운데 어느 쪽이 먼저 눈에 들어왔나요?";
  final ko = _request('부끄러움', const [
    '부끄러움이요. 하늘을 보면서 부끄럽다는 게 이상했어요.',
    '잎새에 이는 바람에도 괴로워했다는 줄이 그 부끄러움이랑 이어진 것 같아요.',
    '결국 걸어가야겠다는 말은 다짐처럼 들렸어요.',
  ], aiAsked: aiQuestion);
  final en = _request('shame', const [
    'Shame. It felt strange to feel ashamed while looking at the sky.',
    'The line about suffering even at the wind in the leaves seemed tied to that shame.',
    'Walking the path given to me sounded like a vow.',
  ], language: AppLanguage.en);

  group('재료는 사용자가 한 말뿐', () {
    test('AI의 말은 재료가 아니다', () {
      expect(ko.myWords, hasLength(3));
      expect(ko.sources.join(), isNot(contains('눈에 들어왔나요')));
      expect(ko.sources.first, '부끄러움');
    });

    test('AI의 질문을 끌어 쓴 초안은 걸린다', () {
      const draft = '별이 나오는 두 줄 가운데 어느 쪽이 먼저 눈에 들어왔는지 생각해 보니, 별을 노래하는 마음이 남았다.';
      expect(DraftGuard.check(draft, ko), contains(DraftViolation.ungrounded));
    });
  });

  group('비율 — 다듬기는 통과, 지어내기는 걸린다', () {
    final cases = <String, (DraftRequest, String, bool)>{
      '한국어 그대로 잇기': (
        ko,
        '부끄러움이 먼저 남았다. 하늘을 보면서 부끄럽다는 게 이상했는데, 잎새에 이는 바람에도 괴로워했다는 줄이 그 부끄러움과 이어진 것 같다. 결국 걸어가야겠다는 말은 다짐처럼 들렸다.',
        true,
      ),
      '한국어 어미까지 고치기': (
        ko,
        '하늘을 보면서 부끄러웠던 게 이상했다. 잎새에 이는 바람에도 괴로워했다는 줄이 그 부끄러움과 이어져 보였고, 걸어가야겠다는 말은 다짐으로 들렸다.',
        true,
      ),
      '한국어 셋 중 한 문장 지어냄': (
        ko,
        '하늘을 보면서 부끄럽다는 게 이상했다. 잎새에 이는 바람에도 괴로워했다는 줄이 그 부끄러움이랑 이어진 것 같다. 시인은 식민지 시대의 지식인으로서 순결한 양심을 지키려 했다.',
        false,
      ),
      '한국어 전부 지어냄': (
        ko,
        '이 시는 식민지 시대 지식인의 고뇌와 순결한 양심을 노래한다. 별은 희망과 이상을 상징한다.',
        false,
      ),
      '영어 그대로 잇기': (
        en,
        'Shame came first. It felt strange to feel ashamed while looking at the sky, and the line about suffering even at the wind in the leaves seemed tied to that shame. Walking the path given to me sounded like a vow.',
        true,
      ),
      '영어 바꿔 말하기': (
        en,
        'Looking at the sky, I felt a strange shame. The wind in the leaves and the suffering in that line seemed tied to it, and walking the path given to me sounded like a vow.',
        true,
      ),
      '영어 셋 중 한 문장 지어냄': (
        en,
        'It felt strange to feel ashamed while looking at the sky. The line about the wind in the leaves seemed tied to that shame. The poet wanted to keep a pure conscience under colonial rule.',
        false,
      ),
      '영어 전부 지어냄': (
        en,
        'This poem expresses the conscience of an intellectual under colonial rule, and the stars symbolize hope.',
        false,
      ),
    };
    for (final MapEntry(key: name, value: (request, draft, passes))
        in cases.entries) {
      test('$name → ${passes ? '통과' : '걸림'}', () {
        final ratio = DraftGuard.groundedRatio(draft, request.mySources);
        expect(
          DraftGuard.isGrounded(draft, request.mySources),
          passes,
          reason: '전체 비율 ${ratio.toStringAsFixed(3)} (문장마다도 봄)',
        );
        expect(
          DraftGuard.check(draft, request).contains(DraftViolation.ungrounded),
          !passes,
        );
      });
    }
  });

  test('묶음 길이는 한글이면 2, 로마자면 3', () {
    expect(DraftGuard.gramSizeOf('부끄러움'), 2);
    expect(DraftGuard.gramSizeOf('shame'), 3);
    expect(DraftGuard.gramSizeOf('shame은 부끄러움'), 2);
  });

  test('짧은 초안은 비율로 보지 않는다', () {
    expect(DraftGuard.check('별이 남았다.', ko), isEmpty);
  });

  test('빈 초안', () {
    expect(DraftGuard.check('  ', ko), [DraftViolation.empty]);
  });

  test('물음표 — 초안은 질문이 아니다', () {
    const draft = '하늘을 보면서 부끄럽다는 게 이상했어요. 왜 부끄러움이랑 이어진 것 같아요?';
    expect(DraftGuard.check(draft, ko), contains(DraftViolation.question));
  });

  test('따옴표 안 말은 사용자가 쓴 그대로여야 한다', () {
    const grounded = '「잎새에 이는 바람에도 괴로워했다는 줄」이 그 부끄러움이랑 이어진 것 같다.';
    const invented = '「잎새에 이는 바람에도 나는 괴로워했다」가 그 부끄러움이랑 이어진 것 같다.';
    expect(
      DraftGuard.check(grounded, ko),
      isNot(contains(DraftViolation.unknownQuote)),
    );
    expect(
      DraftGuard.check(invented, ko),
      contains(DraftViolation.unknownQuote),
    );
  });

  test('쓰지 않는 말', () {
    const draft = '하늘을 보면서 부끄럽다는 게 이상했는데 이게 정답 같아요.';
    expect(DraftGuard.check(draft, ko), contains(DraftViolation.forbiddenWord));
  });

  test('500자를 넘으면 걸린다', () {
    final long = List.filled(60, '부끄러움이랑 이어진 것 같아요.').join(' ');
    expect(long.length, greaterThan(DraftGuard.maxChars));
    expect(DraftGuard.check(long, ko), contains(DraftViolation.tooLong));
  });

  test('이유는 요청 언어로', () {
    for (final violation in DraftViolation.values) {
      expect(
        draftViolationReason(violation, english: true),
        isNot(matches(RegExp(r'[가-힣]'))),
      );
      expect(
        draftViolationReason(violation, english: false),
        matches(RegExp(r'[가-힣]')),
      );
    }
  });

  // 12/02 (B): 짚은 줄의 시 원문을 재료에 넣고, 문장을 다시 짜는 것도 허용했다.
  // 태블릿에서 본 대화 그대로 — 한 말을 이어 붙이기만 하던 초안을 다시 짜도 통과해야 한다
  group('짚은 줄 · 다시 짜기 — 봄은 고양이로다', () {
    ChatMessage ai(String text) => ChatMessage(role: ChatRole.assistant, text: text);
    ChatMessage me(String text) => ChatMessage(role: ChatRole.user, text: text);
    final cat = DraftRequest(
      poemId: 'bomgoyangi',
      firstWord: '봄',
      language: AppLanguage.ko,
      poemLines: FakeData.poemById('bomgoyangi').lines,
      evidenceLines: const [4],
      conversation: [
        ai("'봄'이 남았군요. 어느 행에서 떠올랐나요?"), me('4행. 미친 봄'),
        ai("4행의 '미친'이 어떻게 들렸나요?"), me('미친 이라는 단어가 담고있는 부정적 의미때문인듯'),
        ai('그 뒤에 이어지는 말은 어떤 느낌인가요?'), me('ㅇㅇ. 불길이 흐른다. 약간 지옥? 느낌'),
        ai("'미친'을 고양이를 얼마나 강렬하게 본 표시로 읽었네요. 7행도 비슷한 강렬함인가요?"),
        me('미친이라는 단어인데, 그만큼 고양이를 강렬하게 본건가'),
        ai('7행과 4행을 나란히 두면 무엇이 다르게 느껴지나요?'), me('좀 다르긴 하네'),
      ],
    );

    test('짚은 줄 — 근거 행과 대화에 나온 행 (AI 질문이 가리킨 7행 포함)', () {
      expect([for (final line in cat.pointedLines) line.lineNo], [4, 7]);
      expect(cat.mySources, contains('4행'));
      // 시 구절은 인용 검사 기준(sources)에만, 비율 기준(mySources)에는 없다 (#96 D 리뷰)
      expect(cat.sources, contains(FakeData.poemById('bomgoyangi').lines[3]));
      expect(cat.mySources, isNot(contains(FakeData.poemById('bomgoyangi').lines[3])));
      expect(cat.sources.join(), isNot(contains('강렬한 표시')));
    });

    test('다시 짠 초안은 통과 — 시 구절 인용 · 질문이 가리킨 행 번호 · 이음말', () {
      const draft = "4행의 「미친 봄의 불길이 흐르도다」에서 '미친'이라는 말이 걸렸다. "
          '미친이라는 단어가 담고 있는 부정적 의미 때문인지 불길이 흐르는 게 약간 지옥 느낌이다. '
          '그런데 그만큼 고양이를 강렬하게 본 건가 싶다. 7행은 4행과 좀 다르긴 하다.';
      expect(DraftGuard.check(draft, cat), isEmpty);
    });

    test('태블릿 Sonnet 초안 (「가장」 뺀 것) — 시 구절 인용 · 이음말, 통과', () {
      const draft = '4행의 "미친 봄"이 떠올라요. "미친"이라는 단어가 담고 있는 부정적 의미 때문인 듯해요. '
          '게다가 "불길이 흐르도다"는 불길이 흐른다는 말이라서 약간 지옥 같은 느낌이 들어요. '
          '미친이라는 단어인데, 그만큼 고양이를 강렬하게 본 건가 싶어요. '
          '그런데 7행 "날카롭게 쭉 뻗은 고양이의 수염에"는 4행과 좀 다르게 느껴져요. 나는 고양이가 좋아요.';
      expect(DraftGuard.check(draft, cat), isEmpty);
    });

    test('말하지 않은 정도(「가장」)를 덧붙인 문장은 걸린다 — 태블릿 Sonnet 초안 첫 문장', () {
      const draft = '봄을 떠올리면 4행의 "미친 봄"이 가장 가깝게 느껴져요. "미친"이라는 단어가 담고 있는 부정적 의미 때문인 듯해요.';
      expect(DraftGuard.check(draft, cat), contains(DraftViolation.ungrounded));
    });

    // #96 D 리뷰 — 시 구절을 따옴표로 끼워 넣어 지어낸 해석을 통과시키던 구멍
    group('시 구절을 끼운 지어내기는 걸린다', () {
      final everything = DraftRequest(
        poemId: 'bomgoyangi',
        firstWord: '고양이',
        language: AppLanguage.ko,
        poemLines: FakeData.poemById('bomgoyangi').lines,
        conversation: [ai('1행, 2행, 3행, 5행, 6행 가운데 어디가 남나요?'), me('응 다 좋아')],
      );
      final cases = <String, (DraftRequest, String)>{
        '시 구절 + 지어낸 해석 한 문장': (cat,
            '4행. 미친 봄. 미친이라는 단어가 담고 있는 부정적 의미 때문인 듯하다. '
            '「미친 봄의 불길이 흐르도다」는 봄의 생명력이 폭발하는 장면이다. 그만큼 고양이를 강렬하게 본 건가 싶다.'),
        '시 구절 + 계절이 되어 타오름': (cat,
            '「미친 봄의 불길이 흐르도다」에서 고양이는 계절 그 자체가 되어 타오른다. 미친이라는 단어가 담고 있는 부정적 의미 때문인 듯하다.'),
        '「다 좋아」뿐인데 원문을 이어 붙임': (everything,
            '「꽃가루와 같이 부드러운 고양이의 털에」 「고운 봄의 향기가 어리우도다」 「금방울과 같이 호동그란 고양이의 눈에」 모두 봄의 고양이를 부드럽게 그려 낸 줄이라 다 좋다.'),
        '「다 좋아」뿐인데 인용 + 감각으로 그려진다': (everything,
            '「꽃가루와 같이 부드러운 고양이의 털에」와 「고운 봄의 향기가 어리우도다」에서 봄의 고양이가 감각으로 그려진다. 다 좋다.'),
        'AI 질문의 해석 + 4행 인용': (cat,
            "「미친 봄의 불길이 흐르도다」의 '미친'은 고양이를 얼마나 강렬하게 본 표시다. 7행도 그렇다."),
      };
      for (final MapEntry(key: name, value: (request, draft)) in cases.entries) {
        test(name, () {
          expect(DraftGuard.check(draft, request), contains(DraftViolation.ungrounded));
        });
      }
    });

    // #96 리뷰 후속 — 따옴표를 빼면 15자보다 짧아지는 단정이 문장 검사를 건너뛰던 구멍
    group('짧은 단정도 걸린다', () {
      const lead = '미친이라는 단어가 담고 있는 부정적 의미 때문인 듯하다. ';
      const tail = ' 그만큼 고양이를 강렬하게 본 것 같다.';
      final cases = <String, String>{
        '시 구절 + 짧은 정의': "4행의 「미친 봄의 불길이 흐르도다」에서 미친이라는 단어가 담고 있는 부정적 의미가 걸렸다. "
            '「미친 봄의 불길이 흐르도다」는 생명력이다.$tail',
        '짧은 정의 여러 개': '$lead「미친 봄」은 생명이다. 「불길」은 사랑이다. 「봄」은 희망이다.$tail',
        '영어로 짧은 정의': '$lead「미친 봄」 means rebirth.$tail',
        '인용 없이 짧은 단정 (사용자 말 「고양이」를 빌림)': '$lead고양이는 봄의 화신이다.$tail',
        '시어를 빌린 짧은 단정': '$lead봄은 고양이의 본성이다.$tail',
        '짧게 뜻 풀이': '$lead불길은 열정을 뜻한다.$tail',
      };
      for (final MapEntry(key: name, value: draft) in cases.entries) {
        test(name, () {
          expect(DraftGuard.check(draft, cat), contains(DraftViolation.ungrounded));
        });
      }
    });

    group('짧은 문장이라도 이음말 · 사용자 말이면 통과', () {
      final cases = <String, String>{
        '「떠올라요」로 잇기': '4행의 "미친 봄"이 떠올라요. 미친이라는 단어가 담고 있는 부정적 의미 때문인 듯해요.',
        '「느껴져요」로 잇기': '"불길이 흐르도다"가 지옥 같이 느껴져요. 미친이라는 단어가 담고 있는 부정적 의미 때문인 듯해요.',
        '사용자 말 그대로 짧게': '불길이 흐른다. 약간 지옥 느낌. 미친이라는 단어가 담고 있는 부정적 의미 때문인 듯하다.',
        '사용자 말에 이음말을 붙인 짧은 문장': '미친이라는 단어가 담고 있는 부정적 의미 때문인 듯하다. 지옥 같은 느낌이 든다. 나는 고양이가 좋아요.',
        '묶음 셋 이하 짧은 문장': '4행. 미친 봄. 미친이라는 단어가 담고 있는 부정적 의미 때문인 듯하다. 좀 다르다.',
      };
      for (final MapEntry(key: name, value: draft) in cases.entries) {
        test(name, () {
          expect(DraftGuard.check(draft, cat), isEmpty);
        });
      }
    });

    test('AI 질문의 해석을 끌어온 초안은 걸린다', () {
      const draft = "4행의 '미친'은 고양이를 얼마나 강렬하게 본 표시로 읽힌다. "
          '7행도 비슷한 강렬함이 있고, 나란히 두면 무엇이 다르게 느껴지는지 보인다.';
      expect(DraftGuard.check(draft, cat), contains(DraftViolation.ungrounded));
    });

    test('한 문장만 지어내도 걸린다', () {
      const draft = "4행의 「미친 봄의 불길이 흐르도다」에서 미친이라는 단어가 담고 있는 부정적 의미가 걸렸다. "
          '봄의 생명력이 고양이의 몸 곳곳에 깃들어 화자가 계절을 감각으로 붙잡는다. '
          '그만큼 고양이를 강렬하게 본 것 같다.';
      expect(DraftGuard.check(draft, cat), contains(DraftViolation.ungrounded));
    });

    test('짚지 않은 줄의 시 구절을 따옴표에 넣으면 걸린다', () {
      const draft = '4행에서 미친이라는 단어가 담고 있는 부정적 의미가 걸렸고 「고요히 다물은 고양이의 입술에」도 떠올랐다.';
      expect(DraftGuard.check(draft, cat), contains(DraftViolation.unknownQuote));
    });
  });
}
