// S05 대화 — 노트 디자인 조각 (주인: A, 노트 디자인 C)
//
// 시안: S05 대화 시안 (2026-11-29)
// - 위에 테이프로 붙인 시 쪽지: 행 번호, 근거 행 = 노란 형광펜, AI가 가리키는 행 = 연필 점선
// - 노트 위 대화: AI 질문 = 테이프로 붙인 메모지(좌우 번갈아), 내 답 = 파란 잉크 손글씨(노트 줄 위)
// - 아래 노란 포스트잇에 입력칸 · 글자 수 · 보내기
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/strings.dart';
import '../../app/theme.dart';
import '../../data/models/chat_message.dart';
import '../../data/models/poem.dart';
import '../../shared/widgets/char_counter.dart';
import '../../shared/widgets/lined_note.dart';
import '../../shared/widgets/sticky_note.dart';

/// 위에 테이프로 붙인 시 쪽지 — 스크롤만 되고 줄은 누를 수 없다 (확대 단추만)
class PinnedPoemSlip extends StatefulWidget {
  const PinnedPoemSlip({
    super.key,
    required this.poem,
    this.evidenceLines = const {},
    this.pointingLine,
    this.maxHeight = 150,
    this.onExpand,
    this.large = false,
  });

  final Poem poem;

  /// 있으면 오른쪽 아래에 확대 단추 — 누르면 시를 크게 (S05 팝업)
  final VoidCallback? onExpand;

  /// 팝업용 큰 글씨 (S04 시 글씨 크기)
  final bool large;

  /// 확인된 근거 행 — 노란 형광펜
  final Set<int> evidenceLines;

  /// AI가 지금 가리키는 행 — 연필 점선
  final int? pointingLine;
  final double maxHeight;

  @override
  State<PinnedPoemSlip> createState() => _PinnedPoemSlipState();
}

class _PinnedPoemSlipState extends State<PinnedPoemSlip> {
  final _pointingKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _showPointing();
  }

  @override
  void didUpdateWidget(PinnedPoemSlip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.pointingLine != oldWidget.pointingLine) _showPointing();
  }

  // 가리키는 행이 쪽지 밖이면 연필 점선이 안 보였음 — The Road Not Taken 첫 질문이 20행을 짚는데
  // 쪽지는 1~5행에 머물러 있었음 (태블릿 12/04). 바뀔 때만 내려가서 손으로 올려 보는 건 안 막음
  void _showPointing() {
    if (widget.pointingLine == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final line = _pointingKey.currentContext;
      if (line == null) return;
      Scrollable.ensureVisible(line, alignment: 0.5, duration: const Duration(milliseconds: 300));
    });
  }

  @override
  Widget build(BuildContext context) {
    final poem = widget.poem;
    final large = widget.large;
    final onExpand = widget.onExpand;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          constraints: BoxConstraints(maxHeight: widget.maxHeight),
          decoration: BoxDecoration(
            color: AppColors.paper,
            image: const DecorationImage(
              image: AssetImage(AppImages.pageSingle),
              fit: BoxFit.cover,
            ),
            boxShadow: const [
              BoxShadow(
                color: AppColors.stickyShadow,
                blurRadius: 8,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: Scrollbar(
            child: SingleChildScrollView(
              // 확대 단추가 있으면 아래를 비워 둠 — 끝까지 내리면 마지막 줄이 단추 위로 올라옴 (A 리뷰 #88)
              padding: EdgeInsets.fromLTRB(14, 14, 18, onExpand == null ? 10 : 48),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 연 구분은 행이 아니다 (#71) — 행을 그린 뒤 연이 갈리면 빈 자리
                  for (var i = 0; i < poem.lines.length; i++) ...[
                    PoemSlipLine(
                      key: widget.pointingLine == i + 1 ? _pointingKey : null,
                      lineNo: i + 1,
                      text: poem.lines[i],
                      isEvidence: widget.evidenceLines.contains(i + 1),
                      isPointing: widget.pointingLine == i + 1,
                      large: large,
                    ),
                    if (poem.breaksAfter(i + 1) && i < poem.lines.length - 1)
                      SizedBox(height: large ? 18 : 10),
                  ],
                ],
              ),
            ),
          ),
        ),
        // 위 가운데 긴 테이프
        Positioned(
          top: -10,
          left: 0,
          right: 0,
          child: IgnorePointer(
            child: Center(
              child: Image.asset(
                AppImages.tapeLong,
                width: 120,
                errorBuilder: (context, error, stack) => const SizedBox.shrink(),
              ),
            ),
          ),
        ),
        // 오른쪽 아래 확대 단추 — 쪽지엔 몇 줄만 보여서 대화하다 시 전체를 잠깐 보게
        if (onExpand != null)
          Positioned(
            right: 4,
            bottom: 4,
            child: Material(
              color: AppColors.paper.withValues(alpha: 0.9),
              shape: const CircleBorder(),
              elevation: 1,
              child: IconButton(
                icon: const Icon(Icons.open_in_full, size: 16),
                visualDensity: VisualDensity.compact, // 48 → 40, 긴 줄 끝 글자를 덜 가림
                color: AppColors.poemInk,
                tooltip: AppStrings.chatFullPoem,
                onPressed: onExpand,
              ),
            ),
          ),
      ],
    );
  }
}

/// 쪽지 위 시 한 줄 — 행 번호 + 글씨. 근거 행은 형광펜, AI가 가리키는 행은 연필 점선
class PoemSlipLine extends StatelessWidget {
  const PoemSlipLine({
    super.key,
    required this.lineNo,
    required this.text,
    this.isEvidence = false,
    this.isPointing = false,
    this.large = false,
  });

  final int lineNo;
  final String text;
  final bool isEvidence;
  final bool isPointing;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final style = (large ? AppText.poemHand : AppText.poemHandSmall).copyWith(
      decoration: isPointing && !isEvidence ? TextDecoration.underline : null,
      decorationStyle: TextDecorationStyle.dashed,
      decorationColor: AppColors.pencil,
      decorationThickness: 1.5,
    );
    Widget line = Text(text, style: style);
    if (isEvidence) {
      // 근거 행은 글씨 뒤에 형광펜
      line = Stack(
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
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: line,
          ),
        ],
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 26,
            child: Text('$lineNo', style: AppText.lineNumber),
          ),
          Flexible(child: line),
        ],
      ),
    );
  }
}

/// 노트 위 대화 한 줄 — AI 질문은 테이프로 붙인 메모지, 내 답은 파란 잉크 손글씨
class NoteChatMessage extends StatelessWidget {
  const NoteChatMessage({
    super.key,
    required this.message,
    this.memoOnRight = false,
    this.isMine = true,
  });

  final ChatMessage message;

  /// 내 답이면 파란 잉크, 남의 답(S09 대화 기록)이면 검은 잉크 — 손글씨 규칙
  final bool isMine;

  /// AI 메모지를 오른쪽에 붙일지 — 번갈아 붙여서 노트에 붙인 쪽지처럼 보이게
  final bool memoOnRight;

  @override
  Widget build(BuildContext context) {
    if (message.isUser) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(12, 6, 8, 6),
        child: LinedNote(
          child: Text(
            message.text,
            style: isMine
                ? AppText.myHand
                : AppText.myHand.copyWith(color: AppColors.poemInk),
          ),
        ),
      );
    }
    return TapedMemo(text: message.text, onRight: memoOnRight);
  }
}

/// 테이프로 붙인 메모지 (AI 질문)
class TapedMemo extends StatelessWidget {
  const TapedMemo({super.key, required this.text, this.onRight = false});

  final String text;
  final bool onRight;

  @override
  Widget build(BuildContext context) {
    final maxWidth = math.min(MediaQuery.sizeOf(context).width, 600.0) * 0.72;
    return Align(
      alignment: onRight ? Alignment.centerRight : Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              DecoratedBox(
                decoration: const BoxDecoration(
                  color: AppColors.memo,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.stickyShadow,
                      blurRadius: 6,
                      offset: Offset(1, 3),
                    ),
                  ],
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
                  child: Text(text, style: AppText.aiMessage),
                ),
              ),
              // 왼쪽 위 모서리의 짧은 테이프 — 메모지가 어느 쪽에 붙든 같은 자리
              Positioned(
                top: -10,
                left: 18,
                child: IgnorePointer(
                  child: Transform.rotate(
                    angle: -0.04,
                    child: Image.asset(
                      AppImages.tapeShort,
                      width: 64,
                      errorBuilder: (context, error, stack) =>
                          const SizedBox.shrink(),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// AI가 답을 고르는 동안 — 노트 오른쪽 아래 작은 글씨.
/// 오래 걸리면 늦어지고 있다고 바꿔 씀 (답은 60초까지 기다리고, 넘으면 준비한 질문으로)
class NoteChatPending extends StatefulWidget {
  const NoteChatPending({super.key});

  /// 힌트 기다릴 때와 같은 6초
  static const slowAfter = Duration(seconds: 6);

  @override
  State<NoteChatPending> createState() => _NoteChatPendingState();
}

class _NoteChatPendingState extends State<NoteChatPending> {
  Timer? _timer;
  bool _isSlow = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(NoteChatPending.slowAfter, () => setState(() => _isSlow = true));
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 10, 16, 10),
      child: Align(
        alignment: Alignment.centerRight,
        child: Text(
          _isSlow ? AppStrings.chatRespondingLong : AppStrings.chatResponding,
          style: AppText.caption,
          textAlign: TextAlign.right,
        ),
      ),
    );
  }
}

/// 노란 포스트잇 위 입력칸 — 200자까지, AI가 답하는 동안은 막히고 보내기 자리에 중단.
/// (예전 MessageInput과 같은 동작, 모양만 포스트잇)
class StickyMessageInput extends StatelessWidget {
  const StickyMessageInput({
    super.key,
    required this.controller,
    required this.onSend,
    this.onStop,
    this.isResponding = false,
    this.maxLength = 200,
  });

  final TextEditingController controller;
  final VoidCallback onSend;
  final VoidCallback? onStop;
  final bool isResponding;
  final int maxLength;

  @override
  Widget build(BuildContext context) {
    final linkStyle = TextButton.styleFrom(
      foregroundColor: AppColors.myInk,
      textStyle: AppText.button.copyWith(
        decoration: TextDecoration.underline,
        decorationColor: AppColors.myInk,
      ),
      minimumSize: const Size(64, 48),
    );
    return StickyNote(
      image: AppImages.stickyLarge,
      padding: const EdgeInsets.fromLTRB(18, 8, 10, 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                TextField(
                  controller: controller,
                  enabled: !isResponding,
                  minLines: 1,
                  maxLines: 3,
                  style: AppText.myHand.copyWith(height: 1.3),
                  inputFormatters: [
                    LengthLimitingTextInputFormatter(maxLength),
                  ],
                  decoration: InputDecoration(
                    hintText: AppStrings.chatInputHint,
                    hintStyle: AppText.myHand.copyWith(
                      color: AppColors.textFaint,
                      height: 1.3,
                    ),
                    filled: false,
                    contentPadding: const EdgeInsets.symmetric(vertical: 8),
                    border: const UnderlineInputBorder(
                      borderSide: BorderSide(color: AppColors.poemInk),
                    ),
                    enabledBorder: const UnderlineInputBorder(
                      borderSide: BorderSide(color: AppColors.poemInk),
                    ),
                    disabledBorder: const UnderlineInputBorder(
                      borderSide: BorderSide(color: AppColors.textFaint),
                    ),
                    focusedBorder: const UnderlineInputBorder(
                      borderSide: BorderSide(color: AppColors.myInk, width: 2),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                CharCounter(controller: controller, max: maxLength),
              ],
            ),
          ),
          const SizedBox(width: 8),
          isResponding
              ? TextButton(
                  style: linkStyle,
                  onPressed: onStop,
                  child: Text(AppStrings.chatStopButton),
                )
              : ValueListenableBuilder<TextEditingValue>(
                  valueListenable: controller,
                  builder: (context, value, _) => TextButton(
                    style: linkStyle,
                    onPressed: value.text.trim().isEmpty ? null : onSend,
                    child: Text(AppStrings.chatSendButton),
                  ),
                ),
        ],
      ),
    );
  }
}
