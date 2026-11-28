// S09 대화 보기 — 주인: D
// D의 part-d `S09DialogueDetailScreen`을 이름만 맞춰 옮겼다 (docs/여백-이름대조표.md).
// - 한 사람의 첫 낱말 → 대화 요약 → 최종 해석 → 대화 기록 (AI 질문 + 쓴 사람의 답, 처음부터 끝까지)
// - 닉네임 탭 → S12 남의 프로필
// - 공감 버튼 (정렬·순위에 쓰지 않음). C의 저장소에 쓰고, 다시 열면 그대로 남는다
// - 그 시의 해석을 저장하지 않았으면 내용 대신 잠금 안내 (기획서 5장)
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
import '../../shared/widgets/chat_bubble.dart';
import '../../shared/widgets/language_toggle.dart';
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
  late final Future<_DetailData> _data = _load();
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
          return const Scaffold(
            backgroundColor: AppColors.background,
            appBar: LanguageToggleAppBar(),
            body: Center(child: UnavailableNotice()),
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

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(AppStrings.communityDetailTitle(poem.title)),
        actions: const [LanguageToggle()],
      ),
      body: data.isLocked
          ? LockedNotice(poemId: conversation.poemId)
          : SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 작성자 정보 카드 (닉네임 누르면 프로필)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: AppColors.accentBg,
                    child: Text(
                      author.nickname.characters.first,
                      // S12 프로필의 동그라미와 같은 글자, 크기만 작다
                      style: AppText.avatarInitial.copyWith(fontSize: 16),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: InkWell(
                      onTap: () => _openAuthorProfile(author.userId),
                      borderRadius: BorderRadius.circular(4),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            Text(
                              author.nickname,
                              style: AppText.sectionTitle,
                            ),
                            const SizedBox(width: 4),
                            const Icon(
                              Icons.chevron_right,
                              size: 18,
                              color: AppColors.textFaint,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  Text(
                    AppStrings.monthDay(conversation.createdAt),
                    style: AppText.caption,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // 1. 첫 낱말 (대화의 출발점)
            _SectionHeader(
              title: AppStrings.communityDetailFirstWord,
              subtitle: AppStrings.communityDetailFirstWordCaption,
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.accentBg,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      conversation.firstWord,
                      style: AppText.cardTitle.copyWith(color: AppColors.accent),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      AppStrings.communityDetailFirstWordNote,
                      style: AppText.caption
                          .copyWith(fontSize: 13, color: AppColors.textSub),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // 2. 대화 요약 & 근거 구절
            _SectionHeader(
              title: AppStrings.communityDetailSummary,
              subtitle: AppStrings.communityDetailSummaryCaption,
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isEnglish ? data.summaryEn : data.summaryKo,
                    style: AppText.aiMessage,
                  ),
                  if (conversation.evidenceLines.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: AppColors.input,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.check_circle_outline,
                            size: 16,
                            color: AppColors.confirmed,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            AppStrings.communityDetailEvidence(
                                conversation.evidenceLines),
                            style: AppText.evidenceTag,
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 24),

            // 3. 최종 해석 — 요약으로 가늠하고, 그 사람이 도달한 문장을 읽고,
            //    더 보고 싶으면 4번에서 과정을 본다 (S08 카드는 이것을 두 줄로만 보여 준다)
            _SectionHeader(
              title: AppStrings.communityDetailInterpretation,
              subtitle: AppStrings.communityDetailInterpretationCaption,
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.accentBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                    color: AppColors.accent.withValues(alpha: 0.3)),
              ),
              child: Text(
                conversation.interpretation,
                style: AppText.interpretationSmall,
              ),
            ),
            const SizedBox(height: 24),

            // 4. 대화 기록 — AI 질문과 쓴 사람의 답, 처음부터 끝까지 (S05와 같은 말풍선)
            _SectionHeader(
              title: AppStrings.communityDetailTranscript,
              subtitle: AppStrings.communityDetailTranscriptCaption,
            ),
            const SizedBox(height: 8),
            if (conversation.conversation.isEmpty)
              Text(
                AppStrings.communityDetailTranscriptEmpty,
                style: AppText.caption,
              )
            else
              for (final message in conversation.conversation)
                ChatBubble(message: message),
            const SizedBox(height: 32),

            // 공감 버튼 (정렬에 쓰이지 않는 순수한 공감)
            Center(
              child: OutlinedButton.icon(
                onPressed: _isSavingEmpathy ? null : _toggleEmpathy,
                icon: Icon(
                  _hasEmpathized ? Icons.favorite : Icons.favorite_border,
                  size: 20,
                  color: _hasEmpathized ? AppColors.accent : AppColors.textSub,
                ),
                label: Text(
                  AppStrings.communityDetailEmpathyCount(empathyCount),
                  style: AppText.badgeCount.copyWith(
                    color:
                        _hasEmpathized ? AppColors.accent : AppColors.textSub,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 44),
                  backgroundColor:
                      _hasEmpathized ? AppColors.accentBg : AppColors.card,
                  side: BorderSide(
                    color: _hasEmpathized ? AppColors.accent : AppColors.border,
                  ),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(24),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Center(
              child: Text(
                AppStrings.communityDetailEmpathyNote,
                style: AppText.lineNumber,
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          title,
          style: AppText.cardTitle,
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            subtitle,
            style: AppText.caption,
          ),
        ),
      ],
    );
  }
}
