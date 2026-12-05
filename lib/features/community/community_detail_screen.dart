// S09 대화 보기 — 주인: D (노트 디자인 화면: C, community_note_widgets)
// D의 part-d `S09DialogueDetailScreen`을 이름만 맞춰 옮겼다 (docs/여백-이름대조표.md).
// - 한 사람의 첫 낱말 → 대화 요약 → 최종 해석 → 대화 기록 (AI 질문 + 쓴 사람의 답, 처음부터 끝까지)
// - 닉네임 탭 → S12 남의 프로필
// - 공감 버튼 (정렬·순위에 쓰지 않음). C의 저장소에 쓰고, 다시 열면 그대로 남는다
// - 그 시의 해석을 저장하지 않았으면 내용 대신 잠금 안내 (기획서 5장)
import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/language.dart';
import '../../app/router.dart';
import '../../app/strings.dart';
import '../../app/theme.dart';
import '../../data/models/poem.dart';
import '../../data/models/public_conversation.dart';
import '../../data/models/user_profile.dart';
import '../../ports/repository_reading_source.dart';
import '../../ports/reading_source.dart';
import '../../writers/fake_summary_writer.dart';
import '../../writers/summary_writer.dart';
import '../../shared/widgets/language_toggle.dart';
import '../../shared/widgets/lined_note.dart';
import '../../shared/widgets/note_sheet.dart';
import '../../shared/widgets/paper_background.dart';
import '../chat/chat_note_widgets.dart';
import 'community_note_widgets.dart';
import 'locked_notice.dart';

/// 화면 한 번에 필요한 것
class _DetailData {
  const _DetailData({
    required this.conversation,
    required this.poem,
    required this.author,
    required this.summaryKo,
    required this.summaryEn,
    required this.isLocked,
  });

  final PublicConversation conversation;
  final Poem poem;
  final UserProfile author;

  /// 공개 대화에 담긴 요약 (한국어 · 영어). 비어 있으면 폴백으로 채운다.
  /// 둘 다 들고 있다가 그릴 때 고른다 — 화면을 연 채로 KR / EN을 바꿔도 따라 바뀐다.
  final String summaryKo;
  final String summaryEn;

  /// 그 시의 해석을 저장했을 때만 남의 대화를 볼 수 있다 (기획서 5장).
  /// 화면 분기는 우회할 수 있어, 실제 차단은 C의 보안 규칙이 맡는다.
  final bool isLocked;
}

class CommunityDetailScreen extends StatefulWidget {
  const CommunityDetailScreen({
    super.key,
    required this.conversationId,
    this.source = const RepositoryReadingSource(),
    this.summaryWriter = const FakeSummaryWriter(),
  });

  final String conversationId;
  final ReadingSource source;

  /// 저장할 때 요약이 비어 있었으면 이것으로 채운다. A의 PR이 병합되면
  /// OpenRouter를 쓰는 구현체로 바꾼다.
  final SummaryWriter summaryWriter;

  @override
  State<CommunityDetailScreen> createState() => _CommunityDetailScreenState();
}

class _CommunityDetailScreenState extends State<CommunityDetailScreen> {
  late Future<_DetailData> _data = _load();
  bool _hasEmpathized = false;
  int? _empathyCount; // 읽어 온 뒤에 정해진다
  bool _isSavingEmpathy = false;

  Future<_DetailData> _load() async {
    final source = widget.source;
    final conversation = await source.conversationById(widget.conversationId);
    final reading = await source.readingFor(conversation.poemId);

    // 저장소에 남은 내 공감을 읽어 온다. 이걸 안 읽으면 이미 공감한 대화를
    // 다시 열 때마다 빈 하트로 보인다.
    _hasEmpathized = await source.hasEmpathized(widget.conversationId);
    // 저장소의 수에는 내 공감이 이미 들어 있다 — 여기서 더하지 않는다.
    _empathyCount = conversation.empathyCount;

    return _DetailData(
      conversation: conversation,
      poem: await source.poemById(conversation.poemId),
      author: await source.profileById(conversation.userId),
      summaryKo: await _summaryOf(conversation, AppLanguage.ko),
      summaryEn: await _summaryOf(conversation, AppLanguage.en),
      isLocked: !(reading?.isSaved ?? false),
    );
  }

  /// 요약은 저장할 때 한 번 쓰여 문서에 담긴다. 화면이 열릴 때마다 모델을
  /// 부르지 않는다. 그때 못 썼으면(키 없음·실패) 여기서 사실만으로 채운다.
  Future<String> _summaryOf(
    PublicConversation conversation,
    AppLanguage language,
  ) async {
    final stored =
        conversation.summaryIn(english: language == AppLanguage.en);
    if (stored.trim().isNotEmpty) return stored;
    final written = await widget.summaryWriter.write(
      SummaryRequest(
        poemId: conversation.poemId,
        firstWord: conversation.firstWord,
        // 대화는 넘기지 않는다 — 대화가 있으면 모델로 쓰는 구현은 모델을 부른다.
        // 남의 대화를 열 때마다 모델이 돌면 안 된다 (요약은 저장할 때 한 번).
        conversation: const [],
        interpretation: conversation.interpretation,
        language: language,
      ),
    );
    return written.text;
  }

  /// 먼저 화면을 바꾸고 저장한다 (누르면 바로 반응해야 한다). 저장이 실패하면
  /// 되돌리고 알린다 — 눌린 모양만 남으면 공감한 줄로 알게 된다.
  Future<void> _toggleEmpathy() async {
    if (_isSavingEmpathy) return; // 연타로 두 번 보내지 않는다

    final next = !_hasEmpathized;
    final previousCount = _empathyCount ?? 0;
    setState(() {
      _isSavingEmpathy = true;
      _hasEmpathized = next;
      _empathyCount = previousCount + (next ? 1 : -1);
    });

    try {
      await widget.source
          .setEmpathy(widget.conversationId, hasEmpathized: next);
    } on TimeoutException {
      // 제한 시간은 **기다리기를 포기한 것**이지 쓰기를 취소한 것이 아니다
      // (RepositoryReadingSource.readTimeout). 트랜잭션이 서버에서 커밋됐는데
      // 응답만 늦게 오는 경우가 있어, 되돌리면 화면과 서버가 어긋난다.
      // 그래서 짐작하지 않고 저장소에 다시 묻는다.
      bool? stored;
      try {
        stored = await widget.source.hasEmpathized(widget.conversationId);
      } catch (_) {
        stored = null; // 다시 읽기도 안 되면 되돌린다 (아래)
      }
      if (!mounted) return;
      if (stored == next) return; // 들어갔다 — 화면이 이미 맞다
      setState(() {
        _hasEmpathized = !next;
        _empathyCount = previousCount;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.communityDetailEmpathyFailed)),
      );
      return;
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _hasEmpathized = !next;
        _empathyCount = previousCount;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppStrings.communityDetailEmpathyFailed)),
      );
      return;
    } finally {
      if (mounted) {
        setState(() {
          _isSavingEmpathy = false;
        });
      }
    }
  }

  void _openAuthorProfile(String userId) {
    Navigator.of(context).pushNamed(AppRoutes.profile(userId));
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_DetailData>(
      future: _data,
      builder: (context, snapshot) {
        final data = snapshot.data;
        if (snapshot.hasError) {
          // C의 저장소는 저장하지 않은 시의 대화를 읽으면 예외를 던진다.
          // 네트워크 실패도 같은 자리로 오므로 다시 시도할 길을 둔다 (S08과 같다).
          return Scaffold(
            backgroundColor: AppColors.background,
            appBar: const LanguageToggleAppBar(),
            body: Center(
              child: UnavailableNotice(
                onRetry: () {
                  // 또 실패해도 받지 않은 에러를 안 남긴다 (FutureBuilder는 그대로 받는다)
                  final data = _load()..ignore();
                  // 중괄호로 쓴다 — 화살표면 대입식 값(Future)이 돌아가 setState가 막는다
                  setState(() {
                    _data = data;
                  });
                },
              ),
            ),
          );
        }
        if (data == null) {
          return const Scaffold(
            backgroundColor: AppColors.background,
            appBar: LanguageToggleAppBar(),
            body: Center(child: CircularProgressIndicator()),
          );
        }
        return _content(context, data);
      },
    );
  }

  Widget _content(BuildContext context, _DetailData data) {
    final conversation = data.conversation;
    final poem = data.poem;
    final author = data.author;
    final empathyCount = _empathyCount ?? conversation.empathyCount;

    // 노트 디자인 (11/29): 종이 배경을 AppBar 뒤까지 — 햇빛이 다른 화면과 같은 자리에
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: AppStrings.communityDetailHeading,
                style: AppText.screenTitle,
              ),
              TextSpan(
                // S06 · S07과 같은 문구 — KR 「」, EN “”
                text: '   ${AppStrings.readingAppBarTitle(poem.author, poem.title)}',
                style: AppText.bodySub,
              ),
            ],
          ),
          overflow: TextOverflow.ellipsis,
        ),
        actions: const [LanguageToggle()],
      ),
      body: PaperBackground(
        child: SafeArea(
          child: data.isLocked
              ? LockedNotice(poemId: conversation.poemId)
              : Align(
                  // 태블릿에서는 가운데 한 폭으로. 위로 붙임 — Center면 짧은 대화가 세로로도
                  // 가운데로 가서 제목 위가 비었음 (태블릿 12/04)
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                        maxWidth: AppLayout.maxContentWidth),
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // 닉네임 (누르면 프로필) · 날짜
                          Row(
                            children: [
                              Flexible(
                                child: InkWell(
                                  onTap: () =>
                                      _openAuthorProfile(author.userId),
                                  borderRadius: BorderRadius.circular(4),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 6),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Flexible(
                                          child: Text(
                                            author.nickname,
                                            style: AppText.poemTitleSmall
                                                .copyWith(fontSize: 26),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                        const SizedBox(width: 4),
                                        const Icon(
                                          Icons.chevron_right,
                                          size: 20,
                                          color: AppColors.textSub,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              const Spacer(),
                              Text(
                                AppStrings.monthDay(conversation.createdAt),
                                style: AppText.caption,
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),

                          // 1. 처음 떠오른 낱말 (대화의 출발점)
                          DetailSectionTitle(
                              AppStrings.communityDetailFirstWord),
                          Padding(
                            padding: const EdgeInsets.only(left: 8),
                            child: Row(
                              children: [
                                CircledWord(
                                  word: conversation.firstWord,
                                  large: true,
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Text(
                                    AppStrings.communityDetailFirstWordNote,
                                    style: AppText.bodySub,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 22),

                          // 2. 대화의 흐름 & 확인된 근거 — 오른쪽 위에 책 읽는 마스코트
                          Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    DetailSectionTitle(
                                        AppStrings.communityDetailSummary),
                                    ConversationFlowCard(
                                      summary: isEnglish
                                          ? data.summaryEn
                                          : data.summaryKo,
                                      poem: poem,
                                      evidenceLines:
                                          conversation.evidenceLines,
                                    ),
                                  ],
                                ),
                              ),
                              Positioned(
                                right: 28,
                                top: -58,
                                child: IgnorePointer(
                                  child: Image.asset(
                                    AppImages.mascotReading,
                                    width: 66,
                                    errorBuilder: (context, error, stack) =>
                                        const SizedBox.shrink(),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),

                          // 3. 끝에 남긴 해석 — 노트 위 손글씨 (남의 글이라 검은 잉크)
                          DetailSectionTitle(
                              AppStrings.communityDetailInterpretation),
                          NoteSheet(
                            child: Padding(
                              padding:
                                  const EdgeInsets.fromLTRB(12, 14, 10, 18),
                              child: LinedNote(
                                child: Text(
                                  conversation.interpretation,
                                  style: AppText.myHand
                                      .copyWith(color: AppColors.poemInk),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 22),

                          // 4. 대화 기록 — AI 질문과 쓴 사람의 답, 처음부터 끝까지.
                          //    S05와 같은 모양 (질문은 테이프 메모지, 답은 손글씨) — 남의 글이라 검은 잉크
                          DetailSectionTitle(
                              AppStrings.communityDetailTranscript),
                          if (conversation.conversation.isEmpty)
                            Padding(
                              padding: const EdgeInsets.only(left: 8),
                              child: Text(
                                AppStrings.communityDetailTranscriptEmpty,
                                style: AppText.caption,
                              ),
                            )
                          else
                            NoteSheet(
                              child: Padding(
                                padding:
                                    const EdgeInsets.fromLTRB(8, 12, 8, 16),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    for (final (i, message)
                                        in conversation.conversation.indexed)
                                      NoteChatMessage(
                                        message: message,
                                        isMine: false,
                                        memoOnRight: conversation.conversation
                                            .take(i)
                                            .where((m) => !m.isUser)
                                            .length
                                            .isOdd,
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          const SizedBox(height: 28),

                          // 공감 버튼 (정렬에 쓰이지 않는 순수한 공감)
                          Center(
                            child: OutlinedButton.icon(
                              onPressed:
                                  _isSavingEmpathy ? null : _toggleEmpathy,
                              icon: Icon(
                                _hasEmpathized
                                    ? Icons.favorite
                                    : Icons.favorite_border,
                                size: 20,
                                color: AppColors.accent,
                              ),
                              label: Text(
                                AppStrings.communityDetailEmpathyCount(
                                    empathyCount),
                                style: AppText.bodyStrong.copyWith(
                                  color: AppColors.poemInk,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(170, 48),
                                backgroundColor: _hasEmpathized
                                    ? AppColors.accentBg
                                    : AppColors.input,
                                side: const BorderSide(
                                  color: AppColors.poemInk,
                                  width: 1.4,
                                ),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 28, vertical: 12),
                                shape: const StadiumBorder(),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Center(
                            child: Text(
                              AppStrings.communityDetailEmpathyNote,
                              style: AppText.caption,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}
