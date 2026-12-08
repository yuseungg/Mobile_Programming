// S03 홈 — 주인: B
import 'package:flutter/material.dart';

import '../../app/router.dart';
import '../../app/strings.dart';
import '../../app/theme.dart';
import '../../data/fakes/fake_data.dart';
import '../../data/models/poem.dart';
import '../../data/models/reading.dart';
import '../../data/models/user_profile.dart';
import '../../data/repositories.dart';
import '../../shared/widgets/app_loading.dart';
import '../../shared/widgets/book_open_route.dart';
import '../../shared/widgets/language_toggle.dart';
import '../../shared/widgets/paper_background.dart';
import '../save/pending_saves.dart';
import 'home_note_widgets.dart';


//AI
// 추가된 순서대로 하루에 한 편씩 돌아감 (기획서 9장 3번)
Poem todayPoem(List<Poem> poems, DateTime now) {
  // 1970년 1월 1일부터 오늘까지 며칠 지났는지
  DateTime today = DateTime.utc(now.year, now.month, now.day);
  int days = today.difference(DateTime.utc(1970, 1, 1)).inDays;

  int index = days % poems.length;
  return poems[index];
}



class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final String _userId = Repositories.userId;

  UserProfile? _me;
  // 책장 표지마다 키 — 오늘의 시 포스트잇을 눌러도 책장의 그 책이 펼쳐지게
  final Map<String, GlobalKey> _coverKeys = {
    for (final p in FakeData.poems) p.poemId: GlobalKey(debugLabel: 'cover-${p.poemId}'),
  };

  // 시마다 내 읽기 기록 — 책장 표시(리본 · 읽음 도장)와, 누를 때 이어 읽기 / 초기화 고를지 보려고
  Map<String, Reading> _readings = {};
  bool _loadFailed = false;
  bool _isResetting = false; // 초기화 중 — 화면을 덮어 진행 중인 걸 보이고 다시 못 누르게

  @override
  void initState() {
    super.initState();
    _retryThenLoad();
  }

  // 홈 열릴 때 전에 저장 실패해서 기기에 보관해 둔 해석 있으면 먼저 다시 저장 (기획서 7장)
  Future<void> _retryThenLoad() async {
    int saved = 0;
    try {
      saved = await retryPendingSaves();
    } catch (e) {
      // 기기 저장소 못 쓰는 환경이면 그냥 넘어감
    }
    await _load();

    if (saved > 0 && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppStrings.homePendingSaved)));
    }
  }

  Future<void> _load() async {
    UserProfile me;
    List<Reading> readings;
    try {
      me = await Repositories.user.fetchProfile(_userId);
      readings = await Repositories.reading.fetchMyReadings(_userId);
    } catch (e) {
      // 시 목록은 기기에 있어서 그대로 보이고, 누적일수 자리에 안내 + 다시 시도
      if (mounted) {
        setState(() {
          _loadFailed = true;
        });
      }
      return;
    }

    Map<String, Reading> byPoem = {};
    for (Reading reading in readings) {
      byPoem[reading.poemId] = reading;
    }
    if (!mounted) {
      return;
    }
    setState(() {
      _loadFailed = false;
      _me = me;
      _readings = byPoem;
    });
  }

  // 읽기 화면에서 돌아오면 누적일수랑 읽음 표시 다시 불러옴
  // 대화했거나 저장한 시는 이어 읽을지 초기화할지 먼저 고르게 함 (11/25 회의)
  // 초기화하면 대화는 비고 저장은 남아서 해석까지 봄. 안 그러면 빈 대화로 S05가 열림
  // [from]이 있으면 책장의 그 책이 펼쳐지며 S04로 (노트 디자인, 11/28)
  void openReading(String poemId, [BookOpenArgs? from]) {
    Reading? reading = _readings[poemId];
    if (reading != null &&
        (reading.conversation.isNotEmpty || (reading.isSaved && reading.interpretation.isNotEmpty))) {
      _askContinueOrReset(poemId, from);
      return;
    }
    Navigator.of(context).pushNamed(AppRoutes.reading(poemId), arguments: from).then((_) => _load());
  }

  // 책 펼치기는 창에서 고른 뒤에 (11/28): 초기화 → 펼치며 S04, 이어 읽기 → 펼치지 않고 바로 S05
  Future<void> _askContinueOrReset(String poemId, [BookOpenArgs? from]) async {
    bool? reset = await showModalBottomSheet<bool>(
      context: context,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                FakeData.poemById(poemId).title,
                style: AppText.poemTitleHand.copyWith(fontSize: 30),
              ),
              // 대화하던 시면 어디서 시작했는지 (예전 홈의 「이어 읽기」 목록에 있던 줄)
              if (_continueSubtitle(poemId) case final subtitle?)
                Text(subtitle, style: AppText.bodySub),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: Text(AppStrings.homeContinueTitle),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: Text(AppStrings.homeReset),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || reset == null) {
      return;
    }
    if (!reset) {
      // 이어 읽기는 S04 안 거치고 바로 대화로
      openChat(poemId);
      return;
    }
    if (await _confirmReset()) {
      await _reset(poemId, from);
    }
  }

  String? _continueSubtitle(String poemId) {
    final reading = _readings[poemId];
    if (reading == null ||
        reading.conversation.isEmpty ||
        reading.firstWord.isEmpty) {
      return null;
    }
    return AppStrings.homeContinueSubtitle(reading.firstWord);
  }

  // 책장 표시: 기록이 있으면 리본, 해석까지 저장했으면 리본 + 읽음 도장 (11/28)
  BookState _bookState(String poemId) {
    final reading = _readings[poemId];
    if (reading == null) {
      return BookState.none;
    }
    // openReading과 같은 기준 (B 리뷰 #75): 초기화하면 isSaved는 남고 해석만 비워진다 (#65).
    // 그래서 해석까지 있어야 「읽음」, 대화가 있어야 리본. 줄만 눌러 둔 시는 표시 없음
    if (reading.isSaved && reading.interpretation.isNotEmpty) {
      return BookState.saved;
    }
    return reading.conversation.isNotEmpty ? BookState.reading : BookState.none;
  }

  String _firstWord(String poemId) {
    final reading = _readings[poemId];
    if (reading == null || reading.conversation.isEmpty) {
      return '';
    }
    return reading.firstWord;
  }

  Future<bool> _confirmReset() async {
    bool? ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(AppStrings.homeResetMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(AppStrings.homeResetCancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(AppStrings.homeReset),
          ),
        ],
      ),
    );
    return ok == true;
  }

  // 지우고 나면 대화가 비어서 S04에서 첫 낱말부터 다시 씀
  Future<void> _reset(String poemId, [BookOpenArgs? from]) async {
    setState(() => _isResetting = true);
    try {
      await Repositories.reading.resetReading(_userId, poemId);
    } catch (e) {
      if (mounted) {
        setState(() => _isResetting = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(AppStrings.homeResetFailed)));
      }
      return;
    }
    // 예전 해석을 기기에 보관해 둔 게 있으면 다음 재시도 때 지운 걸 되살리니까 같이 지움
    try {
      await removePendingSave(_userId, poemId);
    } catch (e) {
      // print(e);
    }
    if (!mounted) {
      return;
    }
    setState(() => _isResetting = false);
    Navigator.of(context).pushNamed(AppRoutes.reading(poemId), arguments: from).then((_) => _load());
  }

  // 이어 읽기는 읽기 화면 거치지 않고 바로 대화로. S05가 저장된 대화 불러와서 이어 감
  void openChat(String poemId) {
    Navigator.of(context).pushNamed(AppRoutes.chat(poemId)).then((_) => _load());
  }

  @override
  Widget build(BuildContext context) {
    final poem = todayPoem(FakeData.poems, DateTime.now());

    // 노트 디자인 (11/28): 종이 배경을 AppBar 뒤까지 깔아 햇빛이 화면 왼쪽 위에 오게 한다
    final screen = Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: Text(AppStrings.appName, style: AppText.appNameSmall.copyWith(fontSize: 30)),
        actions: [
          IconButton(
            icon: const Icon(Icons.person_outline),
            tooltip: AppStrings.homeProfileTooltip,
            onPressed: () => Navigator.of(context)
                .pushNamed(AppRoutes.profile(_userId)),
          ),
          const LanguageToggle(),
        ],
      ),
      body: PaperBackground(
        child: SafeArea(
          bottom: false,
          child: LayoutBuilder(
            builder: (context, viewport) => ListView(
            // 태블릿에서는 노트 · 책장 · 포스트잇을 가운데 한 폭으로 모은다
            padding: EdgeInsets.fromLTRB(
              AppLayout.sidePadding(MediaQuery.sizeOf(context).width),
              0,
              AppLayout.sidePadding(MediaQuery.sizeOf(context).width),
              28,
            ),
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: _loadFailed
                    ? Row(
                        children: [
                          Expanded(child: Text(AppStrings.noticeUnavailable, style: AppText.bodySub)),
                          TextButton(onPressed: _load, child: Text(AppStrings.noticeUnavailableAction)),
                        ],
                      )
                    : Text(
                        _me == null ? '' : AppStrings.homeTotalDays(_me!.totalReadingDays),
                        style: AppText.bodySub,
                      ),
              ),
              const SizedBox(height: 4),
              TodayPoemNote(
                poem: poem,
                // 홈이 한 화면에 들어가게: 위 누적일수 · 아래 책장 제목 · 책장 · 여백을 뺀 높이
                maxHeight: viewport.maxHeight - _homeFixedHeight(viewport.maxWidth),
                // 포스트잇으로 열어도 아래 책장의 그 시 책이 펼쳐지며 S04로
                onStart: () => openReading(
                  poem.poemId,
                  bookOpenArgsFromShelf(
                    context,
                    poems: FakeData.poems,
                    poemId: poem.poemId,
                    coverKey: _coverKeys[poem.poemId],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Text(AppStrings.homePoemList, style: AppText.sectionTitle),
              ),
              const SizedBox(height: 12),
              Bookshelf(
                poems: FakeData.poems,
                stateOf: _bookState,
                firstWordOf: _firstWord,
                onOpen: openReading,
                coverKeys: _coverKeys,
              ),
            ],
          ),
          ),
        ),
      ),
    );
    return Stack(
      children: [
        screen,
        if (_isResetting)
          Positioned.fill(
            child: ColoredBox(
              color: AppColors.background.withValues(alpha: 0.9),
              child: Material(
                type: MaterialType.transparency,
                child: Center(child: AppLoading(message: AppStrings.homeResetting)),
              ),
            ),
          ),
      ],
    );
  }

  // 홈에서 노트 말고 늘 필요한 높이 — 누적일수 · 틈 · 「시 목록」 · 책장 · 아래 여백
  double _homeFixedHeight(double width) {
    final content = width - 2 * AppLayout.sidePadding(MediaQuery.sizeOf(context).width);
    return 22 + 4 + 24 + 24 + 12 + Bookshelf.heightFor(content) + 28;
  }
}
