// S06 정리 · 저장 — 주인: B (노트 디자인 화면: C, save_note_widgets)
// 저장 뒤 S07로 갈 땐 앞 화면 다 닫음 (대조 연 뒤엔 못 고쳐서 돌아오면 안 됨)
import 'package:flutter/material.dart';

import '../../app/language.dart';
import '../../app/router.dart';
import '../../app/strings.dart';
import '../../app/theme.dart';
import '../../data/fakes/fake_data.dart';
import '../../data/models/chat_message.dart';
import '../../data/models/reading.dart';
import '../../data/repositories.dart';
import '../../writers/draft_writer.dart';
import '../../writers/fake_summary_writer.dart';
import '../../writers/openrouter_draft_writer.dart';
import '../../writers/openrouter_summary_writer.dart';
import '../../writers/summary_writer.dart';
import '../../shared/widgets/app_loading.dart';
import '../../shared/widgets/note_buttons.dart';
import '../../shared/widgets/paper_background.dart';
import 'pending_saves.dart';
import 'save_note_widgets.dart';

class SaveScreen extends StatefulWidget {
  const SaveScreen({super.key, required this.poemId, this.summaryWriter, this.draftWriter});

  final String poemId;
  // 공개 저장할 때 요약 쓰는 거 (D 담당). 비워 두면 키가 있을 때 모델이 쓰고,
  // 없거나 실패하면 사실 문장으로 채움 (createSummaryWriter)
  final SummaryWriter? summaryWriter;
  // 내 말만 가지고 초안 다듬는 거 (D 담당, #64 · #92). 비워 두면 createDraftWriter()
  final DraftWriter? draftWriter;

  @override
  State<SaveScreen> createState() => _SaveScreenState();
}

class _SaveScreenState extends State<SaveScreen> {
  static const summaryTimeout = Duration(seconds: 60);

  final String _userId = Repositories.userId;

  Reading? _reading;
  bool _isLocked = false; // 대조 연 뒤엔 해석 못 고침 (기획서 F4)
  bool _isPublic = false;
  bool _wasPublic = false; // 공개로 저장했던 건지 — 끄면 저장할 때 내려간다고 알림
  bool _isEarlierText = false; // 저장했거나 보관해 둔 내 해석을 불러옴 (대화에서 모은 말 아님)
  bool _isSaving = false;
  bool _isDrafting = false; // 모델이 초안 쓰는 중
  String? _modelDraft; // 모델이 쓴 초안. 이거 그대로는 저장 못 함 (명세서 3장 손댄 문장)
  String _shownText = ''; // 처음 칸에 넣어 준 글 (불러온 해석 · 모은 말 · 모델 초안). 이거랑 다르면 내가 고친 것
  final TextEditingController _interpretationController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    Reading? reading;
    try {
      reading = await Repositories.reading.fetchReading(_userId, widget.poemId);
    } catch (e) {
      // 못 불러와도 기기에 보관해 둔 게 있으면 그걸로 보여줌
    }
    Reading? pending = await _findPending();
    if (!mounted) {
      return;
    }
    if (reading == null && pending == null) {
      return;
    }
    Reading loaded = reading ?? pending!;

    String text;
    bool needsDraft = false;
    if (pending != null) {
      // 저장 실패해서 보관해 둔 해석이 제일 최신
      text = pending.interpretation;
      _isEarlierText = true;
    } else if (loaded.isSaved && loaded.interpretation.isNotEmpty) {
      // 이미 저장한 해석 있으면 그거 보여줌
      // (홈에서 초기화한 시는 저장은 돼 있어도 해석이 비어서 아래로 감)
      text = loaded.interpretation;
      _isEarlierText = true;
    } else {
      // 없으면 대화에서 내가 한 말만 모아서 칸에 먼저 넣어 두고 모델이 다듬음
      List<String> myMessages = [];
      for (ChatMessage message in loaded.conversation) {
        if (message.role == ChatRole.user) {
          myMessages.add(message.text);
        }
      }
      text = myMessages.join('\n');
      needsDraft = myMessages.isNotEmpty;
    }

    setState(() {
      _reading = loaded;
      _isLocked = loaded.hasOpenedComparison;
      _isPublic = pending != null ? pending.isPublic : loaded.isPublic;
      _wasPublic = loaded.isSaved && loaded.isPublic;
      _interpretationController.text = text;
      _shownText = text;
    });
    if (needsDraft) {
      _writeDraft(loaded);
    }
  }


  //AI
  // 모델이 내 말만 가지고 초안 다듬음 (#64). 새 말 지어내는 건 D 쪽 검사(draft_guard)가 막고 걸리면 isFallback
  // 20초 넘거나 못 쓰면 모은 말 그대로 둠 (S06 열 때 기다리는 자리라 오래 못 끎)
  // 10초였는데 Sonnet이 같은 대화로 6~13초(다시 쓰기 포함)라 4번 중 3번 잘렸음 (12/03 실측). 무료 모델은 1~2초
  // 안 넘겨 주면 D의 createDraftWriter — 키 없으면 모은 말 그대로 잇는 FakeDraftWriter(isFallback)
  Future<void> _writeDraft(Reading loaded) async {
    setState(() {
      _isDrafting = true;
    });
    DraftText? result;
    try {
      DraftWriter writer = widget.draftWriter ?? await createDraftWriter();
      // 대화 통째로 넘김 (AI 질문은 맥락으로만 쓰임). 시 원문 · 근거 행도 같이 — 「4행」이 무슨 줄인지 알게
      // 내 말 · 짚은 줄만 재료로 고르는 건 D 쪽이 함. 초안은 지금 보는 언어로
      result = await writer.write(DraftRequest(poemId: widget.poemId, firstWord: loaded.firstWord,
              conversation: loaded.conversation, language: appLanguage.value,
              poemLines: FakeData.poemById(widget.poemId).lines, evidenceLines: loaded.evidenceLines))
          .timeout(const Duration(seconds: 20));
    } catch (e) {
      // 시간 넘김도 여기로 옴 — 전엔 아무 기록이 없어서 태블릿에서 왜 모은 말 그대로인지 몰랐음
      debugPrint('[S06] 초안 못 받아서 모은 말 그대로 (${widget.poemId}): $e');
      result = null;
    }
    if (!mounted) {
      return;
    }
    String draft = result == null || result.isFallback ? '' : result.text.trim();
    setState(() {
      _isDrafting = false;
      // 500자 넘으면 칸 제한을 넘어서 저장되니까 안 씀
      if (draft.isNotEmpty && draft.length <= 500) {
        _modelDraft = draft;
        _interpretationController.text = draft;
        _shownText = draft;
      }
    });
  }

  // 기기 저장소를 못 쓰는 환경이면 그냥 없는 걸로
  Future<Reading?> _findPending() async {
    try {
      return await findPendingSave(_userId, widget.poemId);
    } catch (e) {
      return null;
    }
  }

  @override
  void dispose() {
    _interpretationController.dispose();
    super.dispose();
  }



  //AI
  // 해석 저장 = 잠금 해제. 뱃지랑 공개 대화도 저장소에서 같이 처리됨
  Future<void> _save() async {
    setState(() {
      _isSaving = true;
    });

    Reading base = _reading ?? Reading(poemId: widget.poemId);
    Reading toSave = base.copyWith(interpretation: _interpretationController.text.trim(), isPublic: _isPublic);

    // 공개일 때만 D 요약기로 요약 만듦 (실패해도 예외 안 던지고 대신 문장 줌)
    // 한국어 · 영어 두 벌을 동시에 만듦 — 보는 사람이 고른 KR / EN으로 보여 줌
    // (하나씩 만들면 저장이 두 배로 오래 걸림). 비공개면 요약 안 씀
    ({String ko, String en})? summary;
    if (_isPublic) {
      // 요약기는 한 번만 만들어서 두 벌에 같이 씀 (만들 때 설정을 읽어서, 따로 만들면 두 번 읽음)
      SummaryWriter writer;
      try {
        writer = widget.summaryWriter ?? await createSummaryWriter();
      } catch (e) {
        writer = const FakeSummaryWriter();
      }
      List<String> written = await Future.wait([
        _writeSummary(writer, toSave, AppLanguage.ko),
        _writeSummary(writer, toSave, AppLanguage.en),
      ]);
      summary = (ko: written[0], en: written[1]);
    }

    try {
      await Repositories.reading.saveInterpretation(_userId, toSave, summary: summary);
    } on InterpretationLockedException {
      _showMessage(AppStrings.saveLockedNotice);
      return;
    } catch (e) {
      // 네트워크 같은 문제면 기기에 보관해 두고 다음에 홈 열릴 때 다시 저장
      try {
        await keepPendingSave(_userId, toSave, summary);
        // 보관한 글은 앱 다시 켜면 저장됨 — 나갈 때 「사라져요」라고 묻지 않게 (레노버 12/04)
        _shownText = toSave.interpretation;
        _showMessage(AppStrings.saveKeptForLater);
      } catch (e2) {
        _showMessage(AppStrings.saveFailed);
      }
      return;
    }

    // 저장됐으니 예전에 보관해 둔 게 있으면 지움 (나중에 옛날 해석으로 덮어쓰지 않게)
    try {
      await removePendingSave(_userId, widget.poemId);
    } catch (e) {
      // print(e);
    }

    if (!mounted) {
      return;
    }
    _goToComparison();
  }

  void _goToComparison() {
    Navigator.of(context).pushNamedAndRemoveUntil(
      AppRoutes.comparison(widget.poemId),
      (route) => route.isFirst,
    );
  }

  // 요약 한 벌 쓰기. 요약기는 원래 안 던지지만 혹시 새면 _isSaving이 안 풀려서 화면이 통째로 잠김
  // 요약 때문에 저장 못 하면 안 되니까 사실 문장으로 대신함
  Future<String> _writeSummary(SummaryWriter writer, Reading toSave, AppLanguage language) async {
    SummaryRequest request = SummaryRequest(poemId: widget.poemId, firstWord: toSave.firstWord,
        conversation: toSave.conversation, interpretation: toSave.interpretation, language: language);
    SummaryText result;
    try {
      // 요약 한 번에 최대 60초 × 다시 쓰기라 2분 넘게 「저장하고 있어요」일 수 있었음 — 60초에서 끊음
      // 20초였는데 그러면 느린 모델 요약은 다 잘리고 사실 문장으로 대신 올라감 (12/08). 한 번 부르는 시간(60초)에 맞춤
      result = await writer.write(request).timeout(summaryTimeout);
    } catch (e) {
      result = await const FakeSummaryWriter().write(request);
    }
    return result.text;
  }

  void _showMessage(String message) {
    if (!mounted) {
      return;
    }
    setState(() {
      _isSaving = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  // 고친 글을 저장 안 하고 뒤로 가면 한 번 물어봄
  // 전엔 500자 고쳐 놓고 뒤로 누르니 아무 말 없이 다 날아갔음 (태블릿 12/04)
  // 대조 연 뒤엔 못 고치니까 안 물음. 저장 중엔 나가도 저장은 끝까지 가니까 안 물음
  bool get _hasUnsavedEdit => !_isLocked && !_isSaving && _interpretationController.text.trim() != _shownText.trim();

  Future<void> _confirmLeave() async {
    bool? leave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(AppStrings.saveLeaveMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(AppStrings.saveLeaveStay),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(AppStrings.saveLeaveGo),
          ),
        ],
      ),
    );
    if (leave == true && mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final poem = FakeData.poemById(widget.poemId);
    // #71 전에 저장된 기록은 행 번호가 옛 기준이라 시보다 클 수 있다 (서시는 10행 → 9행).
    // 없는 행을 그리면 RangeError로 화면이 멈추므로 시 안의 행만 쓴다.
    final evidenceLines = [
      for (final lineNo in _reading?.evidenceLines ?? const <int>[])
        if (lineNo >= 1 && lineNo <= poem.lines.length) lineNo,
    ];
    // 비어 있어도 노트 줄을 이만큼은 보여 줌 — 태블릿(960)이면 9줄쯤, 폰이면 4~6줄
    final minLines =
        (MediaQuery.sizeOf(context).height * 0.34 / AppText.noteLineHeight)
            .floor()
            .clamp(4, 12);
    // 대조 연 뒤엔 해석이 그대로라 다시 저장할 게 없음 — 비공개를 공개로 바꿀 때만 저장.
    // 전엔 「저장하기」가 켜져 있어서 누르면 같은 걸 또 저장하고 S07로 갔음 (태블릿 12/04)
    final onlyView = _isLocked && _isPublic == _wasPublic;

    // 노트 디자인 (11/29): 종이 배경을 AppBar 뒤까지 — 햇빛이 다른 화면과 같은 자리에
    Widget screen = Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text.rich(
          TextSpan(
            children: [
              TextSpan(text: AppStrings.saveTitle, style: AppText.screenTitle),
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
        child: Stack(
          children: [
            SafeArea(
              child: Center(
                // 태블릿에서는 가운데 한 폭으로
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: AppLayout.maxContentWidth),
                  child: Column(
                    children: [
                      Expanded(
                        child: ListView(
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                          children: [
                            Text(
                              _isLocked
                                  ? AppStrings.saveLockedNotice
                                  : _isDrafting
                                      ? AppStrings.saveDrafting
                                      : _modelDraft != null ? AppStrings.saveDraftWrittenNotice
                                      // 전에 써 둔 해석인데 「대화에서 모았어요」라고 떴음 (태블릿 12/04)
                                      : _isEarlierText ? AppStrings.saveEarlierNotice : AppStrings.saveDraftNotice,
                              style: AppText.bodySub,
                            ),
                            if (_isDrafting) ...[
                              const SizedBox(height: 8),
                              const LinearProgressIndicator(color: AppColors.poemInk, backgroundColor: AppColors.highlighter),
                            ],
                            // 근거 행 없으면 쪽지를 통째로 숨김 (제목만 덩그러니 남았음)
                            if (evidenceLines.isNotEmpty) ...[
                              const SizedBox(height: 14),
                              EvidenceSlip(poem: poem, lines: evidenceLines),
                            ],
                            const SizedBox(height: 18),
                            InterpretationNote(
                              controller: _interpretationController,
                              // 초안 쓰는 동안 고치면 초안 올 때 덮여서 막음
                              readOnly: _isLocked || _isSaving || _isDrafting,
                              minLines: minLines,
                              onChanged: (_) => setState(() {}),
                            ),
                          ],
                        ),
                      ),
                      // 공개 · 저장은 화면 아래 고정 (화면설계 PDF)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            // 대조 연 뒤라도 공개 · 비공개는 바꿀 수 있음 (해석은 못 고치니까 그대로 다시 저장됨)
                            // 공개했던 걸 끄면 저장할 때 내려감 (12/08 — 전엔 한 번 공개하면 못 끄고 잠겨 있었음)
                            PublicCheck(
                              value: _isPublic,
                              unsharing: _wasPublic && !_isPublic,
                              // 저장 중에 바꾸면 화면만 바뀌고 저장되는 값은 그대로라 막음 (공개 저장은 요약 쓰느라 오래 걸림)
                              onChanged: _isSaving
                                  ? null
                                  : (value) => setState(() => _isPublic = value),
                            ),
                            const SizedBox(height: 8),
                            if (!onlyView && !_isDrafting && _modelDraft != null &&
                                _interpretationController.text.trim() == _modelDraft) ...[
                              Text(AppStrings.saveEditToSave, textAlign: TextAlign.center, style: AppText.bodySub),
                              const SizedBox(height: 4),
                            ],
                            // 형광펜 「저장하기」 (속은 FilledButton) — 가운데 한 토막
                            Center(
                              child: SizedBox(
                                // 280이면 EN 「See it beside other readings」가 두 줄로 꺾였음 (레노버 12/04)
                                width: 360,
                                child: onlyView
                                    ? HighlighterButton(label: AppStrings.saveGoComparison, onPressed: _goToComparison)
                                    : HighlighterButton(
                                  label: AppStrings.saveButton,
                                  // 모델 초안 그대로면 못 누름. 한 글자라도 고쳐야 내 문장
                                  onPressed: (_interpretationController.text.trim().isEmpty || _isSaving || _isDrafting
                                          || _interpretationController.text.trim() == _modelDraft)
                                      ? null
                                      : _save,
                                ),
                              ),
                            ),
                            // 「저장해야 열려요」는 아직 저장 안 한 시에만. 한 번 저장하면 잠금은 계속 풀려 있음 (초기화해도)
                            if (_reading?.isSaved != true) ...[
                            const SizedBox(height: 6),
                            Text(
                              AppStrings.saveLockNotice,
                              textAlign: TextAlign.center,
                              style: AppText.caption,
                            ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            // 저장 중엔 화면을 덮고 마스코트 (요약 쓰느라 길면 수십 초라 단추만 꺼 두면 멈춘 줄 앎)
            // S07 로딩도 같은 마스코트라 저장 → 대조가 한 번에 이어져 보임
            if (_isSaving)
              Positioned.fill(
                child: ColoredBox(
                  color: AppColors.background.withValues(alpha: 0.9),
                  child: Center(child: AppLoading(message: AppStrings.saveSaving)),
                ),
              ),
          ],
        ),
      ),
    );

    // 뒤로가기 (위 화살표 · 기기 뒤로) 둘 다 여기로 옴
    return PopScope(
      canPop: !_hasUnsavedEdit,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          _confirmLeave();
        }
      },
      child: screen,
    );
  }
}
