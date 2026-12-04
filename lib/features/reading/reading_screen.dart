// S04 읽기 — 주인: B
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/router.dart';
import '../../app/strings.dart';
import '../../app/theme.dart';
import '../../data/fakes/fake_data.dart';
import '../../data/models/reading.dart';
import '../../data/repositories.dart';
import '../../shared/widgets/language_toggle.dart';
import '../../shared/widgets/note_buttons.dart';
import '../../shared/widgets/paper_background.dart';
import '../../shared/widgets/sticky_note.dart';
import '../community/locked_notice.dart';
import 'poem_pages.dart';
import 'reading_note_widgets.dart';

class ReadingScreen extends StatefulWidget {
  const ReadingScreen({super.key, required this.poemId});

  final String poemId;

  @override
  State<ReadingScreen> createState() => _ReadingScreenState();
}

class _ReadingScreenState extends State<ReadingScreen> {
  final String _userId = Repositories.userId;

  final Set<int> _markedLines = {};
  final Set<int> _savingLines = {}; // 저장 중인 행 (그동안 또 누르면 무시)
  Map<int, int> _stopCounts = {};
  bool _hasConversation = false; // 하던 대화 있으면 버튼을 '대화 이어 하기'로
  bool _isSavingWord = false; // 첫 낱말 저장 중엔 버튼 막음 (두 번 눌러서 S05 두 번 열리는 거 방지)
  bool _loadFailed = false; // 기록 못 불러왔으면 안내 + 버튼 막음
  final TextEditingController _firstWordController = TextEditingController();
  int _page = 0; // 노트에서 펼친 쪽 (여러 쪽인 시만)

  @override
  void initState() {
    super.initState();
    _countReadingDay();
    _load();
  }

  // 들어올 때 누적일수 셈 (한국 시간 기준 하루 한 번, 저장소에서 처리)
  // 네트워크 문제로 못 세도 읽기는 그냥 되게 함
  Future<void> _countReadingDay() async {
    try {
      await Repositories.user.countReadingDay(_userId);
    } catch (e) {
      // print(e);
    }
  }

  Future<void> _load() async {
    // 전에 읽던 시면 멈춘 행이랑 첫 낱말 그대로 불러옴
    Reading? saved;
    Map<int, int> counts;
    try {
      saved = await Repositories.reading.fetchReading(_userId, widget.poemId);
      counts = await Repositories.reading.fetchStopCounts(widget.poemId);
    } catch (e) {
      // 오프라인에서 처음 여는 시는 여기서 실패함. 그냥 두면 빈 화면이라
      // 하던 대화가 있어도 첫 낱말을 새로 쓰게 됨 → 불러올 때까지 버튼 막음
      if (mounted) {
        setState(() {
          _loadFailed = true;
        });
      }
      return;
    }
    // print(counts);

    if (!mounted) {
      return;
    }
    setState(() {
      _loadFailed = false;
      if (saved != null) {
        _markedLines.addAll(saved.markedLines);
        _firstWordController.text = saved.firstWord;
        _hasConversation = saved.conversation.isNotEmpty;
      }
      _stopCounts = counts;
    });
  }



  //AI
  // 누르면 내 멈춘 행이랑 집계가 같이 바뀜. 집계엔 나도 들어가 있어서 다시 받아옴
  // 화면 먼저 바꾸고, 저장 실패하면 되돌림 (화면이랑 서버가 어긋나면 안 됨)
  Future<void> _toggleLine(int lineNo) async {
    if (_savingLines.contains(lineNo)) {
      return;
    }
    bool isMarked = !_markedLines.contains(lineNo);
    _savingLines.add(lineNo);
    setState(() {
      _setMarked(lineNo, isMarked);
    });

    try {
      await Repositories.reading.setMarkedLine(_userId, widget.poemId, lineNo, isMarked: isMarked);
    } catch (e) {
      _savingLines.remove(lineNo);
      if (!mounted) {
        return;
      }
      setState(() {
        _setMarked(lineNo, !isMarked);
      });
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppStrings.readingMarkFailed)));
      return;
    }
    _savingLines.remove(lineNo);


    // 집계 못 받아오면 원래 숫자 그대로 둠 (멈춘 건 이미 저장됨)
    Map<int, int> counts = _stopCounts;
    try {
      counts = await Repositories.reading.fetchStopCounts(widget.poemId);
    } catch (e) {
      // print(e);
    }
    if (!mounted) {
      return;
    }
    setState(() {
      _stopCounts = counts;
    });
  }

  void _setMarked(int lineNo, bool isMarked) {
    if (isMarked) {
      _markedLines.add(lineNo);
    } else {
      _markedLines.remove(lineNo);
    }
  }

  // 첫 낱말 저장. S05가 저장소에서 이걸 꺼내 씀
  // 못 하면 안내만 띄우고 안 넘어감 (넘어가면 S05가 낱말 없이 시작함)
  Future<bool> _saveFirstWord() async {
    setState(() {
      _isSavingWord = true;
    });
    try {
      Reading? latest = await Repositories.reading.fetchReading(_userId, widget.poemId);
      latest ??= Reading(poemId: widget.poemId);
      await Repositories.reading.saveProgress(_userId, latest.copyWith(firstWord: _firstWordController.text.trim()));
      return true;
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppStrings.saveFailed)));
      }
      return false;
    } finally {
      if (mounted) {
        setState(() {
          _isSavingWord = false;
        });
      }
    }
  }

  Future<void> _startChat() async {
    bool saved = await _saveFirstWord();
    if (!saved || !mounted) {
      return;
    }
    await Navigator.of(context).pushNamed(AppRoutes.chat(widget.poemId));
    // 이 낱말로 대화 시작했으니 돌아오면 바로 잠금
    // (다시 불러오면 S05가 첫 질문 저장하기 전에 읽어서 안 잠길 수 있음)
    if (mounted) {
      setState(() {
        _hasConversation = true;
      });
    }
  }

  Future<void> _endWithWord() async {
    bool saved = await _saveFirstWord();
    if (!saved || !mounted) {
      return;
    }
    AppRouter.goToTab(context, AppRoutes.home);
  }

  @override
  void dispose() {
    _firstWordController.dispose();
    super.dispose();
  }

  // 노트 크기 · 한 쪽 줄 수를 기기 화면 높이에 맞춘다 (키보드가 올라와도 바뀌지 않게 화면 전체 높이 기준)
  // 1) 큰 태블릿: 보통 크기로 노트 · 안내 · 포스트잇이 스크롤 없이 한 화면에
  // 2) 작은 태블릿(8인치 · 동료 평가 기기): 노트를 조금 촘촘하게(줄 30) 해서 한 화면에
  // 3) 그래도 안 되는 폰: 보통 크기로 노트만 한 화면에, 포스트잇은 내려서 본다
  ({int lines, bool compact}) _noteLayout(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final padding = MediaQuery.paddingOf(context);
    final usable = size.height - padding.vertical - kToolbarHeight;

    // 시 줄 말고 필요한 높이 — 병아리 · 노트 머리말 · 쪽 넘기기 줄 · 안내 · 포스트잇 · 여백
    const restFull = 620.0;
    const restCompact = 556.0;
    final full = linesPerPageFor(usable - restFull, ReadingNote.lineHeightFor(compact: false));
    if (full >= 8) return (lines: full.clamp(8, 16), compact: false);
    final compact = linesPerPageFor(usable - restCompact, ReadingNote.lineHeightFor(compact: true));
    if (compact >= 7) return (lines: compact.clamp(7, 16), compact: true);
    // 낮은 태블릿 — 동료 평가 기기 레노버 TB301FU가 600 × 960이 아니라 533 × 853dp라 7줄이 안 들어가서
    // 아래로 내려갔고, 「대화 시작」 단추가 첫 화면 밖이었음 (D #98). 태블릿 폭이면 쪽을 5~6줄로 나눠서라도
    // 포스트잇까지 한 화면에. 폰은 그대로 (노트 먼저, 포스트잇은 내려서)
    if (compact >= 5 && size.width >= 480) return (lines: compact, compact: true);
    // 노트(병아리 · 머리말 · 쪽 넘기기 줄 포함)는 통째로 한 화면에 — 책 펼치기가 이 노트 자리로 커지므로
    // 노트가 화면 밖으로 잘리면 펼쳐지는 책도 잘려 보인다
    const noteChrome = 300.0;
    final noteOnly = linesPerPageFor(usable - noteChrome, ReadingNote.lineHeightFor(compact: false));
    return (lines: noteOnly.clamp(5, 12), compact: false);
  }

  @override
  Widget build(BuildContext context) {
    final poem = FakeData.poemById(widget.poemId);
    // 낱말은 필수. 입력해야 두 버튼이 켜짐
    final hasFirstWord = _firstWordController.text.trim().isNotEmpty;
    final canPress = hasFirstWord && !_isSavingWord && !_loadFailed;
    final layout = _noteLayout(context);
    final compact = layout.compact;
    final pages = splitPoemIntoPages(poemRows(poem), layout.lines);
    final noteLines = pages.map((p) => p.lines.length).fold(1, (a, b) => a > b ? a : b);

    // 노트 디자인 (11/28): 종이 배경을 AppBar 뒤까지 — 햇빛이 홈과 같은 자리에
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text(
          AppStrings.readingAppBarTitle(poem.author, poem.title),
          style: AppText.bodyStrong,
        ),
        actions: const [LanguageToggle()],
      ),
      body: PaperBackground(
        // 폰 내비게이션 바에 맨 아래 버튼 가려져서
        child: SafeArea(
          child: ListView(
            // 태블릿에서는 노트 · 책장 · 포스트잇을 가운데 한 폭으로 모은다
            padding: EdgeInsets.fromLTRB(
              AppLayout.sidePadding(MediaQuery.sizeOf(context).width),
              0,
              AppLayout.sidePadding(MediaQuery.sizeOf(context).width),
              20,
            ),
            children: [
              ReadingNote(
                poem: poem,
                pages: pages,
                linesPerPage: noteLines,
                markedLines: _markedLines,
                stopCounts: _stopCounts,
                onLineTap: _toggleLine,
                onPageChanged: (page) => setState(() => _page = page),
                compact: compact,
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (pages.length > 1)
                      Text(
                        '${_page + 1} / ${pages.length}',
                        textAlign: TextAlign.center,
                        style: AppText.caption,
                      ),
                    // 못 불러왔으면 포스트잇 자리에 마스코트 안내 (D 화면들이랑 같은 위젯)
                    if (_loadFailed)
                      UnavailableNotice(onRetry: _load, compact: true),
                    const SizedBox(height: 6),
                    Text(
                      AppStrings.readingStopGuide,
                      textAlign: TextAlign.center,
                      style: AppText.bodySub, // caption은 작고 흐려서 잘 안 보임
                    ),
                    // 못 불러왔으면 하던 대화가 있는지 몰라서 칸 · 버튼 아예 안 그림
                    // (그리면 처음 읽는 시처럼 「대화 시작하기」가 떠서 헷갈림)
                    if (!_loadFailed) ...[
                      SizedBox(height: compact ? 12 : 20),
                      StickyNote(
                        image: AppImages.stickyLarge,
                        padding: const EdgeInsets.fromLTRB(22, 20, 22, 14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(AppStrings.readingFirstWordLabel, style: AppText.bodyStrong),
                                ),
                                // 여러 쪽인 시면 다른 쪽에서 멈춘 줄도 있다는 걸 알게
                                if (pages.length > 1 && _markedLines.isNotEmpty)
                                  Text(
                                    AppStrings.readingMarkedCount(_markedLines.length),
                                    style: AppText.caption.copyWith(color: AppColors.accent), // 대비 4.5 넘게 (B 리뷰 #77)
                                  ),
                              ],
                            ),
                            TextField(
                              controller: _firstWordController,
                              maxLength: 20,
                              //웹 기본값은 한글 조합 중엔 제한을 풀어서 20자 넘어감
                              maxLengthEnforcement: MaxLengthEnforcement.enforced, //AI
                              onChanged: (_) => setState(() {}),
                              // 대화 시작한 낱말은 못 바꿈. 바꾸면 S05는 예전 낱말로 한 대화를 이어 가고
                              // 저장된 첫 낱말만 바뀌어서 S09에서 둘이 안 맞음
                              readOnly: _hasConversation,
                              style: compact ? AppText.myHandLarge.copyWith(fontSize: 26) : AppText.myHandLarge,
                              decoration: InputDecoration(
                                filled: false,
                                contentPadding: const EdgeInsets.symmetric(vertical: 6),
                                border: const UnderlineInputBorder(
                                  borderSide: BorderSide(color: AppColors.poemInk),
                                ),
                                enabledBorder: const UnderlineInputBorder(
                                  borderSide: BorderSide(color: AppColors.poemInk),
                                ),
                                focusedBorder: const UnderlineInputBorder(
                                  borderSide: BorderSide(color: AppColors.myInk, width: 2),
                                ),
                                helperText: _hasConversation ? AppStrings.readingFirstWordFixed : null,
                              ),
                            ),
                            const SizedBox(height: 10),
                            HighlighterButton(
                              label: _hasConversation ? AppStrings.readingContinueChat : AppStrings.readingStartChat,
                              onPressed: canPress ? _startChat : null,
                              height: compact ? 44 : null,
                            ),
                            const SizedBox(height: 4),
                            // 포스트잇 위 글씨 버튼 — 속은 OutlinedButton 그대로 (테두리 · 바탕만 없앰)
                            OutlinedButton(
                              onPressed: canPress ? _endWithWord : null,
                              style: OutlinedButton.styleFrom(
                                backgroundColor: Colors.transparent,
                                side: BorderSide.none,
                                foregroundColor: AppColors.poemInk,
                                minimumSize: compact ? const Size.fromHeight(44) : null,
                              ),
                              child: Text(AppStrings.readingEndWithWord),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
