// S07 대조 — 주인: D (노트 디자인 화면: C, compare_note_widgets)
// D의 part-d `S07ComparisonScreen`을 이름만 맞춰 옮겼다 (docs/여백-이름대조표.md).
// - 순서: 내 해석 → 전문가 해석 A → 전문가 해석 B (기획서 4장)
// - 관계는 코드가 근거 행을 대조해 계산 (lib/compare/relation.dart)
// - 창작 배경 보기 (바텀시트) · 다른 사람의 대화 보기 (S08 탭)
// - 해석 본문은 주장(claims)으로 그린다. part-d의 fullText는 용어 사전에 없어 뺐다
import 'package:flutter/material.dart';

import '../../app/language.dart';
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
  }) : isLocked = false;

  /// 저장하지 않은 시 — 대조는 열리지 않는다 (기획서 5장 「잠금 한 곳」).
  const _ComparisonData.locked(this.poem)
      : myInterpretation = '',
        myEvidenceLines = const [],
        experts = const [],
        isLocked = true;

  final Poem poem;
  final String myInterpretation;
  final List<int> myEvidenceLines;
  final List<ExpertInterpretation> experts;
  final bool isLocked;
}

/// S07 맨 위 「내 해석」 노트의 줄 수.
///
/// 높이 960dp 이상 태블릿은 화면의 38%(10줄)를 그대로 쓴다. 그보다 낮은 화면에서는
/// 25%만 쓴다 — 실기기 태블릿(Lenovo TB301FU, 800×1280 @240dpi → 853dp)에서
/// 38%면 노트가 9줄로 화면 절반을 차지해, 이 화면의 본론인 전문가 해석이 첫 화면 아래로 밀렸다
/// (2026-12-03 실기기 확인). 짧은 해석이 대부분이라 5줄이면 충분하고, 넘치면 쪽을 넘긴다.
@visibleForTesting
int myNoteLinesFor(double screenHeight) {
  final share = screenHeight < 900 ? 0.25 : 0.38;
  return (screenHeight * share / AppText.noteLineHeight).floor().clamp(5, 10);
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
  late Future<_ComparisonData> _data = _load();

  /// 비교 문장은 **보는 언어로** 쓴다. 전에는 화면을 열 때의 언어로 한 번만
  /// 써서, KR로 열고 EN으로 바꾸면 제목과 단추만 영어가 되고 비교 문장은
  /// 한국어로 남았다. S09는 요약을 두 언어로 준비해 두고 그릴 때 고르는데
  /// (community_detail_screen.dart), 여기는 모델이 쓰는 문장이라 미리 두 벌을
  /// 쓰면 모델 호출이 두 배가 된다. 그래서 **쓴 언어를 기억**해 두고, 바뀐
  /// 언어를 처음 볼 때만 다시 쓴다. 폴백(미리 쓴 문장 · 관계 한 줄)은 모델을
  /// 부르지 않으므로 그 자리에서 바뀐다.
  final Map<AppLanguage, Future<List<ComparisonText>>> _written = {};

  Future<List<ComparisonText>> _writtenFor(_ComparisonData data) =>
      _written.putIfAbsent(appLanguage.value, () => _write(data));

  void _reload() {
    // 또 실패해도 받지 않은 에러를 남기지 않는다 (FutureBuilder는 그대로 받는다)
    final data = _load()..ignore();
    setState(() {
      _written.clear();
      _data = data;
    });
  }

  Future<_ComparisonData> _load() async {
    final source = widget.source;
    final poemId = widget.poemId;
    // 시 원문은 비교 문장을 쓰는 쪽도 쓰고(인용이 원문에 있는지 확인한다),
    // 잠긴 화면의 제목에도 쓴다 — 그래서 가장 먼저 읽는다.
    final poem = await source.poemById(poemId);
    final reading = await source.readingFor(poemId);

    // 기획서 5장 「잠금 한 곳」: 저장해야 S07·S08·S09가 열린다. S09는 이 검사를
    // 이미 한다(community_detail_screen.dart의 isLocked). S07만 없어서, 저장 전에
    // 이 경로로 들어오면 전문가 해석이 그대로 보였다 — 전문가 해석은 Firestore가
    // 아니라 앱 번들에 있어서 C의 보안 규칙이 막아 주지 못한다.
    if (!(reading?.isSaved ?? false)) return _ComparisonData.locked(poem);

    // 대조를 본 뒤에는 해석을 고칠 수 없다 (기획서 4장) — 그 잠금을 여기서 건다
    await source.markComparisonOpened(poemId);

    return _ComparisonData(
      poem: poem,
      myInterpretation: reading?.interpretation ?? '',
      myEvidenceLines: reading?.evidenceLines ?? const <int>[],
      experts: await source.expertsFor(poemId),
    );
  }

  /// 전문가 해석과 같은 순서로 비교 문장을 쓴다. 지금 언어로 쓴다.
  Future<List<ComparisonText>> _write(_ComparisonData data) async {
    final source = widget.source;
    final poemId = widget.poemId;

    // 미리 쓴 문장은 폴백의 재료다. 모델이 쓰면 그것이 이긴다.
    // comparisonTextsFor가 보는 언어로 골라 준다.
    final prewritten = FakeComparisonWriter(
      prewritten: {poemId: await source.comparisonTextsFor(poemId)},
    );
    final writer =
        widget.writer ?? await createComparisonWriter(fallback: prewritten);

    final comparisons = <ComparisonText>[];
    for (var i = 0; i < data.experts.length; i++) {
      comparisons.add(
        await writer.write(
          ComparisonRequest(
            poem: data.poem,
            myInterpretation: data.myInterpretation,
            myEvidenceLines: data.myEvidenceLines,
            expert: data.experts[i],
            relation: computeRelation(data.myEvidenceLines, data.experts[i]),
            expertIndex: i,
          ),
        ),
      );
    }
    return comparisons;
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
                isEnglish ? (poem.creationBackgroundEn ?? poem.creationBackground) : poem.creationBackground,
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
            body: Center(child: UnavailableNotice(onRetry: _reload)),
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
        if (data.isLocked) {
          // 잠긴 시 안내도 S07 안이라 KR / EN을 두지 않는다 — S07 전체에서 숨긴다 (#95)
          return Scaffold(
            backgroundColor: AppColors.background,
            appBar: AppBar(),
            body: Center(child: LockedNotice(poemId: widget.poemId)),
          );
        }
        return FutureBuilder<List<ComparisonText>>(
          future: _writtenFor(data),
          builder: (context, written) {
            if (written.hasError) {
              return Scaffold(
                backgroundColor: AppColors.background,
                appBar: AppBar(), // KR / EN 없음 — AI 화면 (language_toggle.dart)
                body: Center(child: UnavailableNotice(onRetry: _reload)),
              );
            }
            final comparisons = written.data;
            if (comparisons == null) {
              // 모델이 비교 문장을 쓰는 중 — 여기서 언어를 바꾸면 쓰던 문장이 버려진다
              return LoadingPage(
                message: AppStrings.loadingSavingConversation,
                languageToggle: false,
              );
            }
            return _content(context, data, comparisons);
          },
        );
      },
    );
  }

  Widget _content(
    BuildContext context,
    _ComparisonData data,
    List<ComparisonText> comparisons,
  ) {
    final poem = data.poem;
    final myEvidenceLines = data.myEvidenceLines;
    final experts = data.experts;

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
                          // 노트 높이는 화면에 맞춰 고정 — 넘치면 쪽 넘기기 (myNoteLinesFor)
                          MyInterpretationNote(
                            interpretation: data.myInterpretation,
                            evidenceLines: myEvidenceLines,
                            linesPerPage: myNoteLinesFor(
                                MediaQuery.sizeOf(context).height),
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
                            // 방금 대조한 시가 골라진 채로 (전엔 늘 오늘의 시가 떴다)
                            onPressed: () => AppRouter.goToTab(
                              context,
                              AppRoutes.communityOf(widget.poemId),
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
