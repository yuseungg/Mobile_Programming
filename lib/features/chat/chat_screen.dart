// S05 대화 — 주인: A
// 상단 고정 시, 대화, 입력창, 힌트 · 정리하기 버튼. 노트 디자인(11/29): chat_note_widgets.dart
// 근거 검증은 이 화면의 상태: 확인된 근거 행 = 노란 형광펜, 가리키는 중 = 연필 점선.
// 에이전트는 lib/agent/chat_agent.dart — 키가 있으면 OpenRouter, 없으면 가짜 에이전트가 답한다.
// 설정(모델 · 말투)과 읽기 기록은 저장소에서 불러오고, 대화 · 근거 행이 바뀔 때마다
// saveProgress로 저장한다. S06은 저장소에서 이 대화를 읽어 초안을 만든다.
import 'dart:async';

import 'package:flutter/material.dart';

import '../../agent/cancel_token.dart';
import '../../agent/chat_agent.dart';
import '../../app/router.dart';
import '../../app/strings.dart';
import '../../app/theme.dart';
import '../../data/fakes/fake_data.dart';
import '../../data/models/chat_message.dart';
import '../../data/models/poem.dart';
import '../../data/models/reading.dart';
import '../../data/models/settings.dart';
import '../../data/repositories.dart';
import '../../data/settings_options.dart';
import '../../ports/repository_reading_source.dart';
import '../../shared/widgets/note_sheet.dart';
import '../../shared/widgets/note_buttons.dart';
import '../../shared/widgets/paper_background.dart';
import '../community/locked_notice.dart';
import 'chat_note_widgets.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.poemId});

  final String poemId;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  late final Poem _poem = FakeData.poemById(widget.poemId);
  final String _userId = Repositories.userId;
  late ChatAgent _agent;
  bool _isLoading = true; // 설정 · 읽기 기록을 불러오는 동안
  // 읽기 기록을 못 불러왔으면 대화를 시작하지 않는다 — 시작하면 저장된 대화를 덮어쓰거나,
  // 이 대화가 저장되지 않는다. 안내 + 다시 시도 (S04와 같은 모양)
  bool _loadFailed = false;
  Future<void> _saving = Future.value(); // 저장을 보낸 순서대로 잇는다
  // 마지막 저장이 실패했다 — 입력창 위에 안내를 남긴다 (잠깐 뜨는 알림은 아래 버튼을 가렸다).
  // 저장은 늘 대화 전체를 쓰므로 다음 저장이 성공하면 풀린다
  bool _saveFailed = false;
  bool _leaveBlocked = false; // 정리하기를 눌렀는데 저장이 안 돼서 못 넘어갔다
  bool _isLeaving = false; // 정리하기를 누르고 저장을 기다리는 동안 — 두 번 누르지 않게
  final List<ChatMessage> _conversation = [];
  final Set<int> _evidenceLines = {};
  int? _pointingLine;
  CancelToken? _pendingReply; // 응답을 기다리는 동안만 있다
  double _chatHeight = 0; // 지난번 대화 칸 높이

  bool get _isResponding => _pendingReply != null;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    Settings settings = defaultSettings;
    try {
      settings = await Repositories.settings.load();
    } catch (error) {
      debugPrint('[chat] 설정을 불러오지 못해 기본값으로 대화함: $error');
    }
    Reading? reading;
    try {
      reading = await Repositories.reading.fetchReading(_userId, widget.poemId);
    } catch (error) {
      debugPrint('[chat] 읽기 기록을 불러오지 못해 대화를 시작하지 않음: $error');
      if (!mounted) return;
      setState(() {
        _loadFailed = true;
        _isLoading = false;
      });
      return;
    }
    if (!mounted) return;

    setState(() {
      _agent = createChatAgent(
        settings: settings,
        isSaved: reading?.isSaved ?? false,
        // 저장 뒤 compare_with_experts의 재료. 전문가 해석은 모델이 처음 부를 때 읽는다
        myEvidenceLines: reading?.evidenceLines ?? const [],
        myInterpretation: reading?.interpretation ?? '',
        loadExperts: () =>
            const RepositoryReadingSource().expertsFor(widget.poemId),
        // S05에서 전문가 해석을 봐도 S07을 연 것과 같다 — 그 뒤로 해석을 고칠 수 없다
        onComparisonOpened: () =>
            const RepositoryReadingSource().markComparisonOpened(widget.poemId),
      );
      _conversation.addAll(reading?.conversation ?? const []);
      _evidenceLines.addAll(reading?.evidenceLines ?? const []);
      _isLoading = false;
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_scrollController.hasClients) {
        _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
      }
    });
    // 대화가 비어 있으면 첫 낱말에서 출발하는 첫 질문을 받는다
    if (_conversation.isEmpty) {
      final firstWord = reading?.firstWord ?? '';
      _requestReply((cancelToken) => _agent.open(
            poem: _poem,
            firstWord: firstWord,
            cancelToken: cancelToken,
          ));
    } else if (_conversation.last.role == ChatRole.user) {
      // 내 말로 끝나 있으면 (답을 기다리다 나갔거나 앱이 꺼졌거나 중단했으면) 그 말에 이어 묻는다.
      // 전엔 다시 들어와도 물어보는 게 없이 내 말만 남아 있었음 (태블릿 12/04)
      final conversation = List<ChatMessage>.unmodifiable(_conversation);
      _requestReply((cancelToken) => _agent.reply(
            poem: _poem,
            conversation: conversation,
            cancelToken: cancelToken,
          ));
    }
  }

  /// 다시 시도 — 읽기 기록을 못 불러왔을 때
  void _retryLoad() {
    setState(() {
      _loadFailed = false;
      _isLoading = true;
    });
    _load();
  }

  /// 대화 · 근거 행만 바꿔 저장한다. 첫 낱말 · 멈춘 행 등 다른 화면이 쓴 값은
  /// 저장 직전에 다시 읽어서 그대로 둔다.
  /// 실패하면 한 번 알린다. 저장은 늘 대화 전체를 쓰므로 다음 말을 보낼 때 저절로 다시 저장된다.
  void _saveProgress() {
    if (_loadFailed) return;
    final conversation = List<ChatMessage>.of(_conversation);
    final evidenceLines = _evidenceLines.toList()..sort();
    _saving = _saving.then((_) async {
      try {
        final latest =
            await Repositories.reading.fetchReading(_userId, widget.poemId) ??
                Reading(poemId: widget.poemId);
        await Repositories.reading.saveProgress(
          _userId,
          latest.copyWith(
            conversation: conversation,
            evidenceLines: evidenceLines,
          ),
        );
        _setSaveFailed(false);
      } catch (error) {
        debugPrint('[chat] 대화를 저장하지 못함: $error');
        _setSaveFailed(true);
      }
    });
  }

  void _setSaveFailed(bool failed) {
    if (!mounted) return;
    setState(() {
      _saveFailed = failed;
      if (!failed) _leaveBlocked = false;
    });
  }

  /// 정리하기 — 마지막 저장이 끝난 뒤에 S06으로 간다 (S06이 저장소에서 대화를 읽는다).
  /// 저장이 실패한 채로 가면 S06이 옛 대화로 초안을 만들고, 공개하면 옛 대화가 올라간다.
  /// 그래서 한 번 더 저장해 보고, 그래도 안 되면 넘어가지 않고 알린다.
  Future<void> _goToSave() async {
    setState(() => _isLeaving = true);
    await _saving;
    if (_saveFailed) {
      _saveProgress();
      await _saving;
    }
    if (!mounted) return;
    setState(() {
      _isLeaving = false;
      _leaveBlocked = _saveFailed; // 안내가 「넘어갈 수 없어요」로 바뀐다
    });
    if (_saveFailed) return;
    Navigator.of(context).pushNamed(AppRoutes.save(_poem.poemId));
  }

  @override
  void dispose() {
    _pendingReply?.cancel(); // 화면을 떠나면 남은 요청도 멈춘다
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _requestReply(
    Future<AgentReply> Function(CancelToken cancelToken) request,
  ) async {
    final cancelToken = CancelToken();
    setState(() => _pendingReply = cancelToken);
    _scrollToBottom();

    final reply = await request(cancelToken);
    if (!mounted || cancelToken.isCancelled) return;
    setState(() {
      _pendingReply = null;
      _conversation.add(ChatMessage(role: ChatRole.assistant, text: reply.text));
      _evidenceLines.addAll(reply.evidenceLines);
      _pointingLine = reply.pointingLine;
    });
    _saveProgress();
    _scrollToBottom();
  }

  void _send() {
    final text = _messageController.text.trim();
    if (text.isEmpty || _isResponding || _isLoading) return;
    _messageController.clear();
    setState(() => _conversation.add(ChatMessage(role: ChatRole.user, text: text)));
    _saveProgress(); // 답을 중단해도 보낸 말은 남는다

    final conversation = List<ChatMessage>.unmodifiable(_conversation);
    _requestReply((cancelToken) => _agent.reply(
          poem: _poem,
          conversation: conversation,
          cancelToken: cancelToken,
        ));
  }

  /// 대화 중단 (기획서 7장) — 응답을 기다리지 않고 바로 다시 입력할 수 있다
  void _stop() {
    _pendingReply?.cancel();
    setState(() => _pendingReply = null);
  }

  Future<void> _showHint() async {
    final cancelToken = CancelToken();
    final hint = _agent.hint(
      poem: _poem,
      conversation: List<ChatMessage>.unmodifiable(_conversation),
      cancelToken: cancelToken,
    );
    hint.then((reply) {
      if (!mounted || cancelToken.isCancelled) return;
      setState(() => _pointingLine = reply.pointingLine ?? _pointingLine);
    });

    await showModalBottomSheet<void>(
      context: context,
      builder: (context) => _HintSheet(hint: hint),
    );
    cancelToken.cancel(); // 힌트가 오기 전에 닫았으면 요청을 멈춘다
  }

  // 시 크게 보기 — 위 쪽지 오른쪽 아래 확대 단추. 팝업으로 큰 글씨 시 전체
  // 근거 행 · 가리키는 행 표시는 위 쪽지와 같음. 닫으면 대화 그대로
  void _showFullPoem() {
    final height = MediaQuery.sizeOf(context).height;
    showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        insetPadding: const EdgeInsets.all(16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppLayout.maxContentWidth),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 8, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(_poem.title, style: AppText.poemTitleHand.copyWith(fontSize: 28)),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
                Text(_poem.author, style: AppText.bodySub),
                const SizedBox(height: 18),
                Flexible(
                  child: Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: PinnedPoemSlip(
                      poem: _poem,
                      evidenceLines: _evidenceLines,
                      pointingLine: _pointingLine,
                      maxHeight: height * 0.7,
                      large: true,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }


  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  // 노트의 대화 — AI 메모지는 왼쪽 · 오른쪽 번갈아 붙인다 (AI 말 순서로 센다)
  Widget _messageAt(int index) {
    if (index >= _conversation.length) return const NoteChatPending();
    final message = _conversation[index];
    var aiCount = 0;
    for (var i = 0; i < index; i++) {
      if (!_conversation[i].isUser) aiCount++;
    }
    return NoteChatMessage(message: message, memoOnRight: aiCount.isOdd);
  }

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    // 위 시 쪽지 높이 — 화면이 길면 조금 더 (태블릿), 짧으면 줄인다
    // 키보드 떠 있으면 두 줄만 — 레노버(533 × 853)에선 대화 칸이 한 줄 남짓이라 AI 질문이 잘렸음. 전체는 확대 단추로
    final slipHeight = keyboard > 0 ? 80.0 : (screen.height * 0.2).clamp(110.0, 220.0);

    // 노트 디자인 (11/29): 종이 배경을 AppBar 뒤까지 — 햇빛이 홈 · 읽기와 같은 자리에
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text(AppStrings.chatTitle(_poem.title), style: AppText.bodyStrong),
        // KR / EN 없음 — AI를 부르는 화면이라 도중에 바꾸면 말이 섞인다 (language_toggle.dart 머리 주석)
      ),
      body: PaperBackground(
        child: SafeArea(
          child: Center(
            // 태블릿에서는 가운데 한 폭으로
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: AppLayout.maxContentWidth),
              child: Column(
                children: [
                  // 상단 고정 시 — 테이프로 붙인 쪽지. 스크롤만 되고 입력 필드가 아니다
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                    child: PinnedPoemSlip(
                      poem: _poem,
                      evidenceLines: _evidenceLines,
                      pointingLine: _pointingLine,
                      maxHeight: slipHeight,
                      onExpand: _showFullPoem,
                    ),
                  ),
                  // 읽기 기록을 못 불러왔으면 대화 대신 안내 + 다시 시도 (S04 · D 화면들과 같은 위젯)
                  if (_loadFailed)
                    Expanded(
                      child: Center(
                        child: SingleChildScrollView(
                          child: UnavailableNotice(onRetry: _retryLoad),
                        ),
                      ),
                    )
                  else ...[
                    // 노트 위 대화
                    Expanded(
                      child: LayoutBuilder(builder: (context, box) {
                        // 대화 칸이 줄어도 스크롤은 그대로라 마지막 질문이 밑으로 가려졌음 (태블릿 12/04)
                        // 키보드가 올라올 때도, 키보드 뜬 채 입력이 여러 줄로 늘 때도 — 줄 때마다 맨 아래로 붙임
                        if (box.maxHeight < _chatHeight) {
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            if (_scrollController.hasClients) _scrollController.jumpTo(_scrollController.position.maxScrollExtent);
                          });
                        }
                        _chatHeight = box.maxHeight;
                        return NoteSheet(
                          child: ListView.builder(
                            controller: _scrollController,
                            padding: const EdgeInsets.fromLTRB(8, 18, 8, 12),
                            itemCount: _conversation.length + (_isResponding ? 1 : 0),
                            itemBuilder: (context, index) => _messageAt(index),
                          ),
                        );
                      }),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                      child: Column(
                        children: [
                          if (_saveFailed) ...[
                            _SaveNotice(
                              text: _leaveBlocked
                                  ? AppStrings.chatSaveBlocked
                                  : AppStrings.chatSaveFailed,
                            ),
                            const SizedBox(height: 8),
                          ],
                          StickyMessageInput(
                            controller: _messageController,
                            isResponding: _isResponding || _isLoading,
                            onSend: _send,
                            onStop: _stop,
                          ),
                          // 키보드 떠 있는 동안은 힌트 · 정리하기 줄을 접음 — 그만큼 대화 칸이 커짐. 키보드 닫으면 다시 나옴
                          if (keyboard == 0) ...[
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              // 「○ 힌트 주세요」 — 글씨 단추 (속은 TextButton)
                              TextButton.icon(
                                onPressed:
                                    _isResponding || _isLoading ? null : _showHint,
                                style: TextButton.styleFrom(
                                  foregroundColor: AppColors.poemInk,
                                  textStyle: AppText.button,
                                  minimumSize: const Size(48, 48),
                                ),
                                icon: const Icon(Icons.lightbulb_outline, size: 20),
                                label: Text(AppStrings.chatHintButton),
                              ),
                              const SizedBox(width: 8),
                              // 형광펜 「내 해석 정리하기」 (속은 FilledButton)
                              Expanded(
                                child: HighlighterButton(
                                  label: AppStrings.chatSummarizeButton,
                                  onPressed:
                                      _isLoading || _isLeaving ? null : _goToSave,
                                  height: 48,
                                ),
                              ),
                            ],
                          ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 대화를 저장하지 못했다는 안내 — 저장이 될 때까지 입력창 위에 남는다
class _SaveNotice extends StatelessWidget {
  const _SaveNotice({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true, // 화면 읽기 프로그램도 바로 읽게
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.cloud_off_outlined, size: 16, color: AppColors.accent),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              style: AppText.caption.copyWith(color: AppColors.accent),
            ),
          ),
        ],
      ),
    );
  }
}

/// 힌트 시트 — 관찰 질문이 올 때까지 진행 막대를 보여 준다
class _HintSheet extends StatelessWidget {
  const _HintSheet({required this.hint});

  final Future<AgentReply> hint;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          // 시트는 내용 폭만큼만 넓어진다 — 진행 막대일 땐 꽉 찼다가 짧은 힌트가 오면 좁아져 가운데로 몰렸음 (태블릿 12/04)
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(AppStrings.chatHintTitle, style: AppText.label),
            const SizedBox(height: 10),
            FutureBuilder<AgentReply>(
              future: hint,
              builder: (context, snapshot) {
                final reply = snapshot.data;
                if (reply == null) return const _HintWaiting();
                return Text(reply.text, style: AppText.bodyStrong);
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// 힌트를 기다리는 동안 — 진행 막대만 있으면 멈춘 것으로 보였다 (실기기).
/// 무엇을 하는 중인지 적고, 길어지면 준비한 힌트로 대신한다는 것도 알린다.
class _HintWaiting extends StatefulWidget {
  const _HintWaiting();

  /// 이만큼 지나면 「조금 걸리고 있어요」로 바꾼다 (힌트는 15초 안에 온다)
  static const slowAfter = Duration(seconds: 6);

  @override
  State<_HintWaiting> createState() => _HintWaitingState();
}

class _HintWaitingState extends State<_HintWaiting> {
  Timer? _timer;
  bool _isSlow = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer(_HintWaiting.slowAfter, () => setState(() => _isSlow = true));
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const LinearProgressIndicator(),
        const SizedBox(height: 10),
        Text(
          _isSlow ? AppStrings.chatHintWaitingLong : AppStrings.chatHintWaiting,
          style: AppText.bodySub,
        ),
      ],
    );
  }
}
