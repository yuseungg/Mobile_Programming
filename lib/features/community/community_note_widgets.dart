// S08 · S09 노트 디자인 조각 — 주인: C (화면 로직은 community_*_screen, 주인 D)
import 'package:flutter/material.dart';

import '../../app/language.dart';
import '../../app/strings.dart';
import '../../app/theme.dart';
import '../../data/models/poem.dart';
import '../../data/models/public_conversation.dart';
import '../../shared/widgets/lined_note.dart';
import '../../shared/widgets/nine_slice_image.dart';

/// 그림자 진 종이 카드 (card_paper · card_paper_short를 9조각으로 늘린 것).
/// 가장자리 그림자는 그대로 두고 가운데만 늘어난다. 그림을 못 읽으면 종이 색만 남는다.
class CardPaper extends StatelessWidget {
  const CardPaper({super.key, required this.child, this.short = false});

  final Widget child;

  /// 낮은 카드(card_paper_short) — S09 대화의 흐름
  final bool short;

  static const _imageWidth = 1239.0;
  // 종이 바깥 투명 · 그림자 폭 (그림 픽셀): 왼쪽 18, 위 6, 오른쪽 28, 아래 40
  static const _inset = EdgeInsets.fromLTRB(18, 6, 28, 40);

  @override
  Widget build(BuildContext context) {
    final imageH = short ? 440.0 : 640.0;
    final slice = Rect.fromLTRB(60, 40, _imageWidth - 60, imageH - 80);
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = _imageWidth / constraints.maxWidth;
        return Stack(
          children: [
            Positioned.fill(
              child: NineSliceImage(
                asset: short ? AppImages.cardPaperShort : AppImages.cardPaper,
                imageWidth: _imageWidth,
                centerSlice: slice,
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                _inset.left / scale + 18,
                _inset.top / scale + 16,
                _inset.right / scale + 16,
                _inset.bottom / scale + 12,
              ),
              child: child,
            ),
          ],
        );
      },
    );
  }
}

/// 손으로 동그라미 친 낱말 — 첫 낱말
///
/// ── 영어 낱말을 조금 올려 그리는 이유 ──
/// 손글씨 글꼴(OwnglyphBeomjun)의 수치를 그대로 적는다 (1000 units/em).
///   글꼴: ascent 801, descent 404 → height 1.2로 그리면 줄 상자의 가운데는
///         기준선 위 **0.198em**에 온다.
///   한글 「부끄러움」의 잉크: y −125 ~ 730 → 가운데가 기준선 위 **0.303em**
///   영어 「sorrow」의 잉크:   y −150 ~ 299 → 가운데가 기준선 위 **0.075em**
///   영어 「shame」의 잉크:    y −150 ~ 573 → 가운데가 기준선 위 **0.212em**
/// 라틴 소문자의 x-높이가 0.275em뿐인데 한글은 0.73em을 채우기 때문이다.
/// 타원은 **글자 상자**를 둘러 그리므로, 같은 상자에 넣으면 영어 낱말의 잉크가
/// 한글보다 0.1~0.23em 아래에 앉는다. 17px에서 2~4px — 「살짝 내려간」 그 양이다.
///
/// 그래서 한글이 없는 낱말만 0.12em 올려 그린다. 그 값이면 소문자 낱말
/// (sorrow)의 잉크 가운데가 타원 가운데에 오고, 위로 뻗는 글자가 있는 낱말
/// (shame)은 한글이 앉는 자리와 비슷해진다. 한글은 건드리지 않는다 —
/// 지금 자리가 맞게 보인다는 피드백이었다.
///
/// [Transform.translate]로 옮기므로 타원 크기는 그대로다 (칸이 밀리지 않는다).
class CircledWord extends StatelessWidget {
  const CircledWord({super.key, required this.word, this.large = false});

  final String word;
  final bool large;

  /// 한글이 없는 낱말을 올리는 양 (글자 크기에 대한 비율). 위 주석 참고.
  static const latinLiftEm = 0.12;

  /// 한글(완성형 · 낱자)이 들어 있나. 없으면 라틴·숫자 낱말로 본다.
  static bool hasHangul(String word) =>
      RegExp(r'[가-힣ㄱ-ㅎㅏ-ㅣ]').hasMatch(word);

  /// 이 낱말을 몇 픽셀 올려 그릴지.
  static double liftOf(String word, {required bool large}) =>
      hasHangul(word) ? 0 : fontSizeOf(large: large) * latinLiftEm;

  static double fontSizeOf({required bool large}) => large ? 26 : 17;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: large ? 12 : 9,
        vertical: large ? 8 : 3,
      ),
      decoration: BoxDecoration(
        border: Border.all(color: AppColors.poemInk, width: 1.2),
        borderRadius: const BorderRadius.all(Radius.elliptical(40, 30)),
      ),
      child: Transform.translate(
        offset: Offset(0, -liftOf(word, large: large)),
        child: Text(
          word,
          style: AppText.myHand.copyWith(
            color: AppColors.poemInk,
            fontSize: fontSizeOf(large: large),
            height: 1.2,
          ),
        ),
      ),
    );
  }
}

/// S08 시 고르기 칩 — 고른 칩은 올리브, 아직 안 열린 시는 자물쇠 (속은 ChoiceChip)
class PoemChip extends StatelessWidget {
  const PoemChip({
    super.key,
    required this.title,
    required this.selected,
    required this.unlocked,
    required this.onSelected,
  });

  final String title;
  final bool selected;
  final bool unlocked;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? AppColors.bookTitle : AppColors.poemInk;
    return ChoiceChip(
      label: Text(title),
      labelStyle: AppText.button.copyWith(color: fg),
      avatar: unlocked
          ? null
          : Icon(Icons.lock_outline, size: 16, color: fg),
      showCheckmark: false,
      selected: selected,
      onSelected: (_) => onSelected(),
      selectedColor: AppColors.chipSelected,
      backgroundColor: AppColors.input,
      side: BorderSide(
        color: selected ? AppColors.chipSelected : AppColors.border,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
    );
  }
}

/// S08 대화 카드 — 테이프로 붙인 종이 한 장: 닉네임 · 동그라미 친 첫 낱말 · 공감 수,
/// 요약 두 줄, 그 사람이 남긴 해석 두 줄(손글씨). 누르면 S09
class ConversationCard extends StatelessWidget {
  const ConversationCard({
    super.key,
    required this.conversation,
    required this.authorNickname,
    required this.onTap,
  });

  final PublicConversation conversation;
  final String authorNickname;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 6),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // 카드 전체가 눌린다 — 글씨 위를 덮지 않고 바깥에서 감싼다
          Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: onTap,
              child: CardPaper(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        // 닉네임 · 낱말을 한 덩어리로 남는 폭을 다 가져야 공감 수가 오른쪽 끝에 붙음
                        // (전엔 닉네임 Flexible이랑 Spacer가 남는 폭을 반씩 나눠서 공감 수가 가운데쯤 떴음)
                        Expanded(
                          child: Row(
                            children: [
                              Flexible(
                                child: Text(
                                  authorNickname,
                                  style: AppText.poemTitleSmall.copyWith(fontSize: 21),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 10),
                              CircledWord(word: conversation.firstWord),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        // 공감 수 — 순위에 쓰지 않는다 (정렬은 최신순)
                        const Icon(
                          Icons.favorite_border,
                          size: 18,
                          color: AppColors.textSub,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${conversation.empathyCount}',
                          style: AppText.caption.copyWith(
                            color: AppColors.textSub,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    // AI 요약 미리보기
                    Text(
                      // 보는 사람이 고른 KR / EN으로 (#67)
                      conversation.summaryIn(english: isEnglish),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.poemQuote,
                    ),
                    const SizedBox(height: 10),
                    // 그 사람이 남긴 해석 — 줄 위 손글씨 (남의 글이라 검은 잉크)
                    LinedNote(
                      child: Text(
                        conversation.interpretation,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.myHand.copyWith(
                          color: AppColors.poemInk,
                          fontSize: 20,
                          height: AppText.noteLineHeight / 20, // 노트 줄 높이에 맞춘다
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // 위 왼쪽 종이테이프
          Positioned(
            top: -12,
            left: 40,
            child: IgnorePointer(
              child: Image.asset(
                AppImages.tapeShort,
                width: 76,
                errorBuilder: (context, error, stack) => const SizedBox.shrink(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// S09 소제목 — 「1  처음 떠오른 낱말」
class DetailSectionTitle extends StatelessWidget {
  const DetailSectionTitle(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(title, style: AppText.label.copyWith(fontSize: 15)),
    );
  }
}

/// S09 「2 대화의 흐름」 — 낮은 종이 카드에 요약, 아래에 확인된 근거 줄을 형광펜으로
class ConversationFlowCard extends StatelessWidget {
  const ConversationFlowCard({
    super.key,
    required this.summary,
    required this.poem,
    required this.evidenceLines,
  });

  final String summary;
  final Poem poem;
  final List<int> evidenceLines;

  @override
  Widget build(BuildContext context) {
    return CardPaper(
      short: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(summary, style: AppText.interpretationSmall),
          if (evidenceLines.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  AppStrings.communityDetailEvidenceLabel,
                  style: AppText.caption.copyWith(color: AppColors.textSub),
                ),
                for (final lineNo in evidenceLines)
                  _HighlightedLine(
                    label: AppStrings.lineLabel(lineNo),
                    text: lineNo >= 1 && lineNo <= poem.lines.length
                        ? poem.lineAt(lineNo)
                        : '',
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// 형광펜 칠한 시 한 줄 — 「9행 오늘 밤에도 별이 바람에 스치운다.」
class _HighlightedLine extends StatelessWidget {
  const _HighlightedLine({required this.label, required this.text});

  final String label;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: Image.asset(
            AppImages.highlighter,
            fit: BoxFit.fill,
            errorBuilder: (context, error, stack) =>
                const ColoredBox(color: AppColors.highlighter),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(text: '$label  ', style: AppText.lineNumber),
                TextSpan(text: text, style: AppText.poemHandSmall),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
