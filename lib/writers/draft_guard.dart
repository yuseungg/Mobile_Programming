// 주인: D — S06 초안 검사 (기획서 F4 · 지침서 제품 원칙 6)
//
// 모델이 다듬은 초안은 **사용자의 해석으로 저장된다.** 그래서 여기서 보는 것은
// 글이 좋은지가 아니라 하나다: **사용자가 하지 않은 말이 섞였는가.**
//
// ── 어떻게 기계로 보나 ──
// 한국어는 조사와 어미가 붙어 낱말이 그대로 남지 않는다 (「부끄러움이」 →
// 「부끄러움을」). 그래서 낱말 단위로 맞추면 멀쩡한 다듬기도 떨어진다.
// 글자 **묶음(n-gram)**으로 본다 — 「부끄러움」의 두 자 묶음(부끄, 끄러, 러움)은
// 조사가 바뀌어도 남는다. 초안의 묶음 가운데 사용자가 쓴 글에 있는 묶음의 비율이
// [minGroundedRatio] 아래로 내려가면, 재료에 없던 내용이 들어온 것으로 본다.
//
// 묶음 길이는 글자에 따라 다르다. 한글은 한 글자에 정보가 많아 두 자,
// 로마자는 「th」「he」처럼 어디에나 있는 쌍이 많아 세 자로 센다. 두 자로 세면
// 영어는 한 문장을 지어내도 0.74가 나와 걸러지지 않았다 (아래 실측).
//
// 실측 (서시, 사용자 말 세 토막 — test/writers/draft_guard_test.dart에 그대로 있다)
//   한국어  그대로 잇기 0.79 · 어미까지 고치기 0.73 · 셋 중 한 문장 지어냄 0.60 · 전부 지어냄 0.03
//   영어    그대로 잇기 0.88 · 바꿔 말하기 0.76 · 셋 중 한 문장 지어냄 0.65 · 전부 지어냄 0.11
//
// 12/02 (B): 재료에 「짚은 줄」의 시 원문을 더하고, 문장을 다시 짜는 것도 허용했다 (draft_prompt.dart).
// 다시 짠 초안은 전체 비율이 0.65쯤으로 내려가서 0.7로는 떨어졌다. 대신 **문장마다** 본다 —
// 지어낸 문장은 그 문장만 재면 0.04~0.22, 다듬은 긴 문장은 0.43 이상이었다 (아래 실측).
//   봄은 고양이로다  다시 짜기 0.65 [0.63 0.80 0.78 0.55] · AI 질문 끌어옴 0.25 · 한 문장 지어냄 0.49 [.. 0.13 ..]
//   서시(위 실측)     한국어 한 문장 지어냄 0.60 [1.00 0.97 0.04] · 영어 0.65 [1.00 0.98 0.14]
//
// #96 D 리뷰: 시 구절까지 기준에 넣으면 「미친 봄의 불길이 흐르도다」는 봄의 생명력이 폭발하는 장면이다」
// 처럼 **시 구절을 끼운 지어낸 문장이 그 글자 덕에 통과**했다. 그래서 비율은 **따옴표 밖의 글만**,
// 사용자 말 · 첫 낱말 · 「N행」 이름표하고만 잰다 (DraftRequest.mySources). 시 구절은 인용 검사에만 쓴다.
// 실측 (봄은 고양이로다 — test/writers/draft_guard_test.dart에 그대로 있다, [ ]는 문장마다)
//   다시 짬 0.62 [0.25 0.77 0.78 0.55] · 태블릿 Sonnet(「가장」 뺀 것) 0.55 [0.90 0.38 0.88 0.25]
//   시 구절 + 지어낸 해석 0.63 [.. 0.00 ..] · 계절이 되어 타오름 [0.18 ..] · 원문 이어 붙임 0.15
//   AI 해석 + 인용 0.36 · AI 질문 끌어옴 0.20 · 한 문장 지어냄 [.. 0.07 ..]
// 그래서 전체 [minGroundedRatio] 0.4 + 문장마다 [minSentenceRatio] 0.2 (따옴표 뺀 15자 넘는 문장만).
// 사용자는 AI 초안을 그대로 저장할 수 없어서(S06) 한 번은 꼭 고친다 — 그래서 다듬기 쪽에 여유를 둔다.
//
// 형태소 분석기 없이 돈다. 완벽하지는 않다 — 짧은 연결어는 재료에 없어도
// 통과하고(그래야 다듬을 수 있다), 아주 짧은 초안은 비율이 흔들린다. 그래서
// [minLengthToCheck]보다 짧은 초안은 보지 않는다.
//
// 따옴표 안의 말은 비율과 따로, **사용자가 쓴 그대로 있는지** 확인한다
// (원칙 6, quote_check.dart). 시 원문은 재료가 아니다 — 사용자가 옮겨 쓰지
// 않은 시구를 모델이 끌어오면 그것도 내 말이 아니다.
//
// 쓰지 않는 말 목록은 A의 OutputGuard에서 가져온다 (한 곳에만 적는다).

import '../agent/output_guard.dart';
import 'draft_writer.dart';
import 'quote_check.dart';

enum DraftViolation {
  empty, // 비어 있음
  forbiddenWord, // 앱에서 쓰지 않는 말
  question, // 물음표 — 초안은 내 해석이지 질문이 아니다
  ungrounded, // 사용자가 쓰지 않은 내용이 섞임
  unknownQuote, // 따옴표 안의 말을 사용자가 쓰지 않았음
  tooLong, // 저장 칸(500자)을 넘음
}

class DraftGuard {
  DraftGuard._();

  /// S06 저장 칸의 상한. 넘으면 저장할 수 없다 (기획서 251).
  static const maxChars = 500;

  /// 초안 전체의 글자 묶음 가운데 재료에 있어야 하는 비율.
  ///
  /// 0.4다. 1.0을 요구하면 다듬기가 불가능하다 — 토막을 이으려면 조사와
  /// 연결어가 새로 생긴다. 한 문장만 지어낸 것은 [minSentenceRatio]가 잡는다 (위 실측).
  static const minGroundedRatio = 0.4;

  /// [minSentenceLength]보다 긴 문장 하나하나가 넘어야 하는 비율. 지어낸 문장은 0.00~0.18이었다.
  static const minSentenceRatio = 0.2;

  /// 이보다 짧은 초안은 비율로 보지 않는다 (쌍이 몇 개뿐이라 흔들린다).
  static const minLengthToCheck = 20;

  static final _questionMark = RegExp(r'[?？]');
  static final _notContent = RegExp(r'''[\s.,!?;:…·"'“”‘’「」『』()\[\]-]+''');

  static String clean(String text) => OutputGuard.clean(text);

  static final _hangul = RegExp(r'[가-힣ㄱ-ㅎㅏ-ㅣ]');
  static final _latin = RegExp(r'[A-Za-z]');

  /// 묶음 길이 — 한글이 로마자보다 많으면 2, 아니면 3.
  static int gramSizeOf(String text) =>
      _hangul.allMatches(text).length >= _latin.allMatches(text).length ? 2 : 3;

  /// 글자 [size]자 묶음. 공백과 문장 부호는 지우고 센다.
  static Set<String> gramsOf(String text, int size) {
    final squashed = text.toLowerCase().replaceAll(_notContent, '');
    return {
      for (var i = 0; i + size <= squashed.length; i++)
        squashed.substring(i, i + size),
    };
  }

  /// 초안의 묶음 가운데 [sources]에 있는 묶음의 비율. 묶음이 없으면 1.
  static double groundedRatio(String draft, Iterable<String> sources) {
    final size = gramSizeOf(draft);
    final draftGrams = gramsOf(draft, size);
    if (draftGrams.isEmpty) return 1;
    final known = <String>{};
    for (final source in sources) {
      known.addAll(gramsOf(source, size));
    }
    final grounded = draftGrams.where(known.contains).length;
    return grounded / draftGrams.length;
  }

  static final _sentenceEnd = RegExp(r'(?<=[.!?。])\s+');

  /// 이보다 긴 문장(따옴표 뺀 길이)은 [minSentenceRatio]로 잰다. 20이면 짧게 지어낸 문장이 빠졌고 (#96 D 리뷰),
  /// 10이면 「4행의 "미친 봄"이 떠올라요」처럼 인용이 대부분인 문장이 글자가 적어 걸렸다.
  /// 더 짧은 문장은 [minShortSentenceGrams]와 [connectives]로 따로 본다.
  static const minSentenceLength = 15;

  /// 짧은 문장도 글자 묶음이 이만큼 있으면 잰다.
  ///
  /// 따옴표를 빼면 짧아지는 단정 — 「「미친 봄」은 생명이다.」 「「미친 봄」 means rebirth.」 — 이
  /// 문장 검사를 건너뛰고 통과했다 (#96 리뷰 후속). 이런 짧은 정의가 AI가 해석을 대신 써 주는
  /// 가장 흔한 모양이다. 묶음이 3개 이하인 문장(「다 좋다.」 「4행. 미친 봄.」)은 흔들려서 보지 않는다.
  static const minShortSentenceGrams = 4;

  /// 짧은 문장이 넘어야 하는 비율 ([connectives]를 재료에 더해서 잰다).
  ///
  /// 긴 문장의 0.2보다 높다 — 짧은 단정은 사용자 말 한 낱말만 빌려도 0.2를 넘는다.
  /// 실측 (봄은 고양이로다, test/writers/draft_guard_test.dart 「짧은 단정」):
  ///   통과해야 — 「4행의 "미친 봄"이 떠올라요」 0.57 · 「나는 고양이가 좋아요」 0.38 ·
  ///             「지옥 같은 느낌이 든다」 0.38 · 「좀 다르긴 하다」 0.80
  ///   걸려야  — 「「미친 봄」은 생명이다」 0.00 · 「「미친 봄」 means rebirth」 0.00 ·
  ///             「고양이는 봄의 화신이다」 0.22 · 「봄은 고양이의 본성이다」 0.22 · 「불길은 열정을 뜻한다」 0.13
  /// 그래서 0.3 — 양쪽에 0.08씩 여유.
  static const minShortSentenceRatio = 0.3;

  /// 짧은 문장을 잴 때만 재료로 쳐 주는 이음말 — 사용자 말을 문장으로 이으려면 쓸 수밖에 없고,
  /// 해석을 담지 않는 말이다. 없으면 「4행의 "미친 봄"이 떠올라요.」가 0.14로 걸린다.
  /// 긴 문장과 전체 비율에는 넣지 않는다 (그쪽 기준은 실측으로 맞춰 둔 그대로).
  static const connectives = [
    '떠올라요',
    '떠올랐다',
    '떠오른다',
    '떠올랐어요',
    '느껴져요',
    '느껴진다',
    '느껴졌다',
    '느껴졌어요',
    '걸렸다',
    '걸려요',
    '걸렸어요',
    '남았다',
    '남아요',
    '남았어요',
    '들어요',
    '든다',
    '같아요',
    '같다',
    '싶어요',
    '싶다',
    'comes to mind',
    'came to mind',
    'feels',
    'felt',
    'stands out',
    'stood out',
    'seems',
    'seemed',
  ];

  /// 짧은 문장 하나가 재료 없이 지어낸 단정인가
  static bool _isShortClaim(String sentence, Iterable<String> sources) {
    if (gramsOf(sentence, gramSizeOf(sentence)).length <
        minShortSentenceGrams) {
      return false;
    }
    return groundedRatio(sentence, [...sources, ...connectives]) <
        minShortSentenceRatio;
  }

  /// 재료에 기댄 글인가 — **따옴표 밖의 글만** 재료([DraftRequest.mySources])와 대조한다.
  /// 인용(시 구절 · 사용자 말)이 맞는지는 [quotesAreGrounded]가 따로 본다.
  /// 전체 비율, 긴 문장 하나하나의 비율, 짧은 문장의 단정 여부([_isShortClaim])를 본다.
  static bool isGrounded(String draft, Iterable<String> sources) {
    final unquoted = withoutQuotes(draft, replacement: '');
    final longEnough = unquoted.trim().length >= minLengthToCheck;
    if (longEnough && groundedRatio(unquoted, sources) < minGroundedRatio) {
      return false;
    }
    for (final sentence in unquoted.split(_sentenceEnd)) {
      final trimmed = sentence.trim();
      if (trimmed.length >= minSentenceLength) {
        if (groundedRatio(trimmed, sources) < minSentenceRatio) return false;
      } else if (longEnough && _isShortClaim(trimmed, sources)) {
        // 초안 전체가 짧으면 비율로 보지 않는다 ([minLengthToCheck]) — 짧은 문장도 마찬가지
        return false;
      }
    }
    return true;
  }

  static List<DraftViolation> check(String text, DraftRequest request) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return const [DraftViolation.empty];

    final sources = request.sources;

    return [
      if (OutputGuard.hasForbiddenWord(trimmed)) DraftViolation.forbiddenWord,
      if (_questionMark.hasMatch(withoutQuotes(trimmed)))
        DraftViolation.question,
      if (!isGrounded(trimmed, request.mySources)) DraftViolation.ungrounded,
      if (!quotesAreGrounded(trimmed, sources)) DraftViolation.unknownQuote,
      if (trimmed.length > maxChars) DraftViolation.tooLong,
    ];
  }
}

/// 걸린 이유를 모델에게 알려 줄 말. [english]면 영어로.
String draftViolationReason(
  DraftViolation violation, {
  required bool english,
}) => english
    ? switch (violation) {
        DraftViolation.empty => 'the draft was empty',
        DraftViolation.forbiddenWord => 'it used a word the app never uses',
        DraftViolation.question =>
          'it had a question mark (a draft is not a question)',
        DraftViolation.ungrounded =>
          'most of it was not in what the reader actually wrote',
        DraftViolation.unknownQuote => 'it quoted words the reader never wrote',
        DraftViolation.tooLong =>
          'it was longer than ${DraftGuard.maxChars} characters',
      }
    : switch (violation) {
        DraftViolation.empty => '초안이 비어 있음',
        DraftViolation.forbiddenWord => '쓰지 않는 말이 있음',
        DraftViolation.question => '물음표가 있음 (초안은 질문이 아니다)',
        DraftViolation.ungrounded => '사용자가 쓰지 않은 내용이 많음',
        DraftViolation.unknownQuote => '사용자가 쓰지 않은 말을 따옴표에 넣었음',
        DraftViolation.tooLong => '${DraftGuard.maxChars}자를 넘음',
      };
