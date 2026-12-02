// 주인: D — S06 초안 검사. 사용자가 하지 않은 말이 섞였는지 본다.
// 비율 문턱(0.7)이 왜 그 값인지를 실제 예문으로 고정해 둔다 — 문턱을 바꾸면
// 여기서 어느 쪽이 깨지는지 바로 보인다.
import 'package:flutter_test/flutter_test.dart';
import 'package:yeobaek/app/language.dart';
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
        final ratio = DraftGuard.groundedRatio(draft, request.sources);
        expect(
          ratio >= DraftGuard.minGroundedRatio,
          passes,
          reason: '비율 ${ratio.toStringAsFixed(3)}',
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
}
