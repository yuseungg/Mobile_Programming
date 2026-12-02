// S07 대조 — 주인: D (노트 디자인 화면: C, compare_note_widgets)
// D의 part-d `S07ComparisonScreen`을 이름만 맞춰 옮겼다 (docs/여백-이름대조표.md).
// - 순서: 내 해석 → 전문가 해석 A → 전문가 해석 B (기획서 4장)
// - 관계는 코드가 근거 행을 대조해 계산 (lib/compare/relation.dart)
// - 창작 배경 보기 (바텀시트) · 다른 사람의 대화 보기 (S08 탭)
// - 해석 본문은 주장(claims)으로 그린다. part-d의 fullText는 용어 사전에 없어 뺐다
import 'package:flutter/material.dart';

import '../../app/router.dart';
import '../../app/strings.dart';
import '../community/locked_notice.dart';
import '../../app/theme.dart';
import '../../compare/relation.dart';
import '../../data/models/expert_interpretation.dart';
import '../../data/models/poem.dart';
import '../../ports/repository_reading_source.dart';
import '../../ports/reading_source.dart';
import '../../shared/widgets/app_loading.dart';
import '../../writers/comparison_writer.dart';
import '../../writers/fake_comparison_writer.dart';
import '../../writers/openrouter_comparison_writer.dart';
import '../../shared/widgets/note_buttons.dart';
import '../../shared/widgets/paper_background.dart';
import 'compare_note_widgets.dart';

/// 화면 한 번에 필요한 것
class _ComparisonData {
  const _ComparisonData({
    required this.poem,
    required this.myInterpretation,
    required this.myEvidenceLines,
    required this.experts,
    required this.comparisons,
  });

  final Poem poem;
  final String myInterpretation;
  final List<int> myEvidenceLines;
  final List<ExpertInterpretation> experts;

  /// 전문가 해석과 같은 순서. 모델이 못 썼으면 isFallback이 참이다.
  final List<ComparisonText> comparisons;
}

class ComparisonScreen extends StatefulWidget {
  const ComparisonScreen({
    super.key,
    required this.poemId,
    this.source = const RepositoryReadingSource(),
    this.writer,
  });

  final String poemId;
  final ReadingSource source;

  /// 비교 문장을 쓰는 쪽. 비워 두면 키가 있을 때 모델이 쓰고(OpenRouter),
  /// 키가 없거나 호출이 실패하면 미리 쓴 문장과 관계 한 줄로 채운다.
  /// 테스트는 여기에 정해진 문장을 쓰는 구현을 끼운다.
  final ComparisonWriter? writer;

  @override
  State<ComparisonScreen> createState() => _ComparisonScreenState();
}

class _ComparisonScreenState extends State<ComparisonScreen> {
  late final Future<_ComparisonData> _data = _load();

  Future<_ComparisonData> _load() async {
    final source = widget.source;
    final poemId = widget.poemId;
    final reading = await source.readingFor(poemId);
    // 대조를 본 뒤에는 해석을 고칠 수 없다 (기획서 4장) — 그 잠금을 여기서 건다
    await source.markComparisonOpened(poemId);
    final myInterpretation = reading?.interpretation ?? '';
    final myEvidenceLines = reading?.evidenceLines ?? const <int>[];
    final experts = await source.expertsFor(poemId);
    // 시 원문은 비교 문장을 쓰는 쪽도 쓴다 (인용이 원문에 있는지 확인한다)
    final poem = await source.poemById(poemId);

    // 미리 쓴 문장은 폴백의 재료다. 모델이 쓰면 그것이 이긴다.
    final prewritten = FakeComparisonWriter(
      prewritten: {poemId: await source.comparisonTextsFor(poemId)},
    );
    final writer =
        widget.writer ?? await createComparisonWriter(fallback: prewritten);

    final comparisons = <ComparisonText>[];
    for (var i = 0; i < experts.length; i++) {
      comparisons.add(
        await writer.write(
          ComparisonRequest(
            poem: poem,
            myInterpretation: myInterpretation,
            myEvidenceLines: myEvidenceLines,
            expert: experts[i],
            relation: computeRelation(myEvidenceLines, experts[i]),
            expertIndex: i,
          ),
        ),
      );
    }

    return _ComparisonData(
      poem: poem,
      myInterpretation: myInterpretation,
      myEvidenceLines: myEvidenceLines,
      experts: experts,
      comparisons: comparisons,
    );
  }

  String _relationText(Relation relation, ExpertInterpretation expert) =>
      switch (relation) {
        Relation.sameLines => AppStrings.comparisonRelationSameLines,
        Relation.partialOverlap => AppStrings.comparisonRelationPartialOverlap,
        Relation.differentLines =>
          AppStrings.comparisonRelationDifferentLines(expertLines(expert)),
      };

  void _showCreationBackground(BuildContext context, Poem poem) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.paper,
      showDragHandle: false,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Text(
                AppStrings.comparisonCreationBackgroundTitle,
                style: AppText.poemTitleSmall,
              ),
              const SizedBox(height: 12),
              Text(
                poem.creationBackground,
                style: AppText.body.copyWith(color: AppColors.textSub),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  style: TextButton.styleFrom(
                    backgroundColor: AppColors.input,
                    foregroundColor: AppColors.text,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: Text(AppStrings.close),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<_ComparisonData>(
      future: _data,
      builder: (context, snapshot) {
        final data = snapshot.data;
        if (snapshot.hasError) {
          return Scaffold(
            backgroundColor: AppColors.background,
            appBar: AppBar(), // KR / EN 없음 — AI 화면 (language_toggle.dart)
            body: const Center(child: UnavailableNotice()),
          );
        }
        if (data == null) {
          // 저장을 누르고 여기가 열리기까지가 이 앱에서 가장 긴 기다림이다 —
          // 저장소 쓰기(markComparisonOpened)가 끝나고, 그 위에 모델이 비교
          // 문장을 쓴다. 스피너로는 멈춘 것과 구분이 되지 않아 로딩 화면을 쓴다.
          // 시 제목은 아직 읽히지 않았으므로 제목 없이 띄운다. 모델이 비교 문장을
          // 쓰는 중이라 KR / EN은 숨긴다 (language_toggle.dart 머리 주석)
          return LoadingPage(
            message: AppStrings.loadingSavingConversation,
            languageToggle: false,
          );
        }
        return _content(context, data);
      },
    );
  }

  Widget _content(BuildContext context, _ComparisonData data) {
    final poem = data.poem;
    final myEvidenceLines = data.myEvidenceLines;
    final experts = data.experts;
    final comparisons = data.comparisons;

    // 노트 디자인 (11/29): 종이 배경을 AppBar 뒤까지 — 햇빛이 다른 화면과 같은 자리에
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        // 시 정보 카드 대신 제목 옆에 시인 · 시 제목을 작게
        title: Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: AppStrings.comparisonHeading,
                style: AppText.screenTitle,
              ),
              TextSpan(
                text: '   ${AppStrings.readingAppBarTitle(poem.author, poem.title)}',
                style: AppText.bodySub,
              ),
            ],
          ),
          overflow: TextOverflow.ellipsis,
        ),
        // KR / EN 없음 — AI를 부르는 화면이라 도중에 바꾸면 말이 섞인다 (language_toggle.dart 머리 주석)
      ),
      body: PaperBackground(
        child: SafeArea(
          child: Center(
            // 태블릿에서는 가운데 한 폭으로
            child: ConstrainedBox(
              constraints:
                  const BoxConstraints(maxWidth: AppLayout.maxContentWidth),
              child: Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // 1. 내 해석 (가장 위) — 노트 위 손글씨
                          // 노트 높이는 화면에 맞춰 고정 (태블릿 960이면 10줄) — 넘치면 쪽 넘기기
                          MyInterpretationNote(
                            interpretation: data.myInterpretation,
                            evidenceLines: myEvidenceLines,
                            linesPerPage: (MediaQuery.sizeOf(context).height *
                                    0.38 /
                                    AppText.noteLineHeight)
                                .floor()
                                .clamp(5, 10),
                          ),
                          const SizedBox(height: 12),

                          // 2. 전문가 해석 — 항상 전부 (관계는 코드가 계산)
                          if (experts.isEmpty)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 20),
                              child: Text(
                                AppStrings.comparisonNoExperts,
                                style: AppText.bodySub,
                              ),
                            ),
                          for (var i = 0; i < experts.length; i++)
                            ExpertPaper(
                              expert: experts[i],
                              relationText: _relationText(
                                computeRelation(myEvidenceLines, experts[i]),
                                experts[i],
                              ),
                              comparisonText: i < comparisons.length
                                  ? comparisons[i].text
                                  : null,
                              tapeOnRight: i.isOdd,
                            ),
                        ],
                      ),
                    ),
                  ),
                  // 아래 고정 — 창작 배경(글씨 단추) · 다른 사람의 대화(형광펜)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 6, 16, 12),
                    child: Row(
                      children: [
                        // (1) 창작 배경 보기 (바텀시트) — 좁은 화면에선 글씨가 줄을 바꾼다
                        Flexible(
                          child: TextButton.icon(
                            onPressed: () =>
                                _showCreationBackground(context, poem),
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.poemInk,
                              textStyle: AppText.button,
                              minimumSize: const Size(48, 48),
                            ),
                            icon: const Icon(Icons.menu_book_outlined, size: 20),
                            label: Text(AppStrings.comparisonCreationBackground),
                          ),
                        ),
                        const SizedBox(width: 8),
                        // (2) 다른 사람의 대화 보기 (S08 탭) — 형광펜 (속은 FilledButton)
                        Expanded(
                          child: HighlighterButton(
                            label: AppStrings.comparisonGoCommunity,
                            height: 48,
                            onPressed: () => AppRouter.goToTab(
                              context,
                              AppRoutes.community,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
