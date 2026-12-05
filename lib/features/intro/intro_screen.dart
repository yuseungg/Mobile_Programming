// S13 안내 — 주인: D (노트 디자인 화면 11/30: C — 세로 「여백」 · 마음에 남은 줄 · 지금까지)
//
// S01 로그인(· S02 가입) 다음, S03 홈 앞에 들어가는 화면이다. 로그인할
// 때마다 매번 보인다.
//
// 세 칸이 위에서 아래로 놓이고, 맨 밑에 「시 읽으러 가기」가 있다.
// 오른쪽 위의 「건너뛰기」는 스크롤과 무관하게 고정이다 — 세 화면을 내려가지
// 않고도 바로 홈으로 갈 수 있다. (PR #27 리뷰 — 승민)
//   1) 앱 이름
//   2) 마음에 남은 줄 — 시마다 하나씩, 왼쪽부터 번지듯 드러난다
//   3) 지금까지 — 읽은 날 · 나눈 글 · 받은 뱃지
//
// 버튼을 누르지 않아도 30초가 지나면 저절로 홈으로 넘어간다.
//
// 「마음에 남은 줄」은 S04에서 처음 읽을 때 누른 「마음이 멈춘 줄」(Reading.markedLines)이다.
// 시마다 한 줄 — 여러 줄을 눌렀으면 앞쪽 줄. 아무 줄도 안 누른 시는 빠지고, 하나도 없으면
// 그 칸은 안내 한 줄만 남는다. Reading은 시마다 하나라서 다시 읽으면 최신 것으로 덮인다.
// (S06에 줄 고르는 질문이 없어 impressiveLine 대신 이걸 쓴다 — 팀 결정 11/30)
import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/router.dart';
import '../../app/strings.dart';
import '../../app/theme.dart';
import '../../ports/reading_source.dart';
import '../../ports/repository_reading_source.dart';
import '../../shared/widgets/language_toggle.dart';
import '../../shared/widgets/note_buttons.dart';
import '../../shared/widgets/paper_background.dart';
import '../auth/auth_note_widgets.dart' show VerticalTitle;
import '../profile/badge_image.dart';
import 'inking_text.dart';

class IntroScreen extends StatefulWidget {
  const IntroScreen({
    super.key,
    this.source = const RepositoryReadingSource(),
    this.autoAdvance = autoAdvanceDelay,
  });

  final ReadingSource source;

  /// 자동으로 넘어가기까지의 시간. 테스트에서만 바꾼다.
  final Duration autoAdvance;

  /// 30초 — 버튼을 누르지 않아도 이만큼 지나면 넘어간다.
  static const autoAdvanceDelay = Duration(seconds: 30);

  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

/// 화면이 그리는 데 필요한 것 — 한 번에 읽어 온다.
class _IntroData {
  const _IntroData({
    required this.lines,
    required this.days,
    required this.shared,
    required this.badges,
  });

  /// 마음에 남은 줄 — 시인 · 시 제목과 그 줄
  final List<({String author, String title, String text})> lines;
  final int days;
  final int shared;

  /// 받은 뱃지 (= 시 id) — 개수와 펠트 뱃지 그림
  final List<String> badges;
}

class _IntroScreenState extends State<IntroScreen> {
  Timer? _timer;
  late final Future<_IntroData> _data = _load();

  @override
  void initState() {
    super.initState();
    _timer = Timer(widget.autoAdvance, _goHome);
  }

  @override
  void dispose() {
    // 화면을 떠난 뒤에 타이머가 살아 있으면, 사용자가 이미 다른 화면에 가 있는데
    // 홈이 한 번 더 밀려 들어온다. 반드시 여기서 끊는다.
    _timer?.cancel();
    super.dispose();
  }

  Future<_IntroData> _load() async {
    final source = widget.source;
    final readings = await source.myReadings();
    final profile = await source.profileById(source.myUserId);

    final lines = <({String author, String title, String text})>[];
    for (final reading in readings) {
      // 마음에 남은 줄 = S04에서 처음 읽을 때 누른 「마음이 멈춘 줄」 (D · 팀 결정 11/30).
      // S06에 줄 고르는 질문이 없어서 impressiveLine은 채워지지 않는다 — 이미 저장되는
      // markedLines를 쓴다. 시마다 한 줄(여러 줄이면 앞쪽 줄), 안 누른 시는 뺀다.
      final poem = await source.poemById(reading.poemId);
      // 행 번호가 시 밖을 가리키면 조용히 건너뛴다 — 안내 화면이 깨지면 안 된다
      final valid = reading.markedLines
          .where((n) => n >= 1 && n <= poem.lines.length)
          .toList()
        ..sort();
      if (valid.isEmpty) continue;
      lines.add((
        author: poem.author,
        title: poem.title,
        text: poem.lineAt(valid.first),
      ));
    }

    return _IntroData(
      lines: lines,
      days: profile.totalReadingDays,
      shared: readings.where((r) => r.isSaved && r.isPublic).length,
      badges: profile.badgeIds,
    );
  }

  void _goHome() {
    _timer?.cancel();
    if (!mounted) return;
    AppRouter.goToTab(context, AppRoutes.home);
  }

  @override
  Widget build(BuildContext context) {
    // 한 칸 = 한 화면. 기기가 달라져도 스크롤 횟수가 같다 — 세 칸이니
    // 아래로 두어 번 넘기면 버튼에 닿는다.
    // 화면 높이는 SafeArea 안쪽으로 잰다 — 상태 표시줄까지 넣고 재면 첫 칸 「⌄」가
    // 화면 밑으로 밀려 반쯤 잘렸음 (갤럭시 탭 · 레노버 12/05)
    final blockHeight = MediaQuery.sizeOf(context).height - MediaQuery.paddingOf(context).vertical;

    // 노트 디자인 (11/30): 종이 위에 바로 — 세로 「여백」 · 마음에 남은 줄 · 지금까지
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: PaperBackground(
        child: SafeArea(
          child: Stack(
            children: [
              SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(36, 56, 36, 32),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                        maxWidth: AppLayout.maxContentWidth),
                    child: FutureBuilder<_IntroData>(
                      future: _data,
                      builder: (context, snapshot) {
                        final data = snapshot.data;
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // 1) 앱 이름 — S01과 같은 세로쓰기 (언어와 상관없이 「여백」)
                            _Block(
                              // 위 여백(56)만큼 빼야 첫 화면에 꼭 맞는다
                              height: blockHeight - 56,
                              alignment: Alignment.center,
                              showNext: true,
                              child: const VerticalTitle(),
                            ),
                            // 2) 마음에 남은 줄 — 읽어 오는 동안은 빈 칸 (번지는 것을 처음부터 보이려고)
                            _Block(
                              height: blockHeight,
                              showNext: true,
                              child: data == null
                                  ? const SizedBox.shrink()
                                  : _ImpressiveLines(lines: data.lines),
                            ),
                            // 3) 지금까지 + 흰 붓 자국 「시 읽으러 가기」
                            _Block(
                              height: blockHeight,
                              child: data == null
                                  ? const SizedBox.shrink()
                                  : _Status(
                                      days: data.days,
                                      shared: data.shared,
                                      badges: data.badges,
                                      onStart: _goHome,
                                    ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ),
              // 스크롤과 함께 움직이지 않는다. 밑의 버튼까지 두어 번
              // 넘기지 않아도 여기서 바로 나갈 수 있다.
              // 오른쪽 끝은 KR / EN — 건너뛰기는 그 왼쪽에 그대로 둔다.
              Positioned(
                top: 0,
                right: 0,
                child: SizedBox(
                  height: kToolbarHeight,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextButton(
                        onPressed: _goHome,
                        child:
                            Text(AppStrings.introSkip, style: AppText.caption),
                      ),
                      const LanguageToggle(),
                    ],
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

/// 한 화면 높이의 칸. 기본은 가운데에서 왼쪽으로 붙이고, [showNext]면 아래에 「⌄」
class _Block extends StatelessWidget {
  const _Block({
    required this.height,
    required this.child,
    this.alignment = Alignment.centerLeft,
    this.showNext = false,
  });

  final double height;
  final Widget child;
  final Alignment alignment;
  final bool showNext;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: height,
        child: Stack(
          children: [
            Positioned.fill(child: Align(alignment: alignment, child: child)),
            if (showNext)
              const Positioned(
                left: 0,
                right: 0,
                bottom: 72,
                child: ExcludeSemantics(
                  child: Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: AppColors.textFaint,
                    size: 28,
                  ),
                ),
              ),
          ],
        ),
      );
}

/// 칸 제목 — 명조 소제목 아래 짧은 줄
class _BlockTitle extends StatelessWidget {
  const _BlockTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          text,
          style: AppText.sectionTitle.copyWith(
            fontFamily: AppFonts.myeongjo,
            fontSize: 20,
            fontWeight: FontWeight.w400,
            color: AppColors.poemInk,
          ),
        ),
        const SizedBox(height: 14),
        Container(width: 32, height: 1, color: AppColors.textFaint),
      ],
    );
  }
}

class _ImpressiveLines extends StatelessWidget {
  const _ImpressiveLines({required this.lines});

  final List<({String author, String title, String text})> lines;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        _BlockTitle(AppStrings.introLinesTitle),
        const SizedBox(height: 32),
        if (lines.isEmpty)
          Text(AppStrings.introLinesEmpty, style: AppText.bodySub)
        else
          for (final (index, line) in lines.indexed) ...[
            if (index > 0) const SizedBox(height: 30),
            // 시 손글씨로 — 한 줄씩 차례로 번진다
            InkingText(
              text: line.text,
              style: AppText.poemHand.copyWith(fontSize: 22, height: 1.4),
              delay: Duration(milliseconds: 400 + index * 900),
            ),
            const SizedBox(height: 6),
            Text(
              AppStrings.introLineSource(line.author, line.title),
              style: AppText.caption,
            ),
          ],
      ],
    );
  }
}

class _Status extends StatelessWidget {
  const _Status({
    required this.days,
    required this.shared,
    required this.badges,
    required this.onStart,
  });

  final int days;
  final int shared;
  final List<String> badges;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: _BlockTitle(AppStrings.introStatusTitle),
        ),
        const SizedBox(height: 32),
        _LeaderRow(
          semantics: AppStrings.introDays(days),
          label: AppStrings.introDaysLabel,
          value: AppStrings.introDaysValue(days),
        ),
        _LeaderRow(
          semantics: AppStrings.introShared(shared),
          label: AppStrings.introSharedLabel,
          value: AppStrings.introSharedValue(shared),
        ),
        _LeaderRow(
          semantics: AppStrings.introBadges(badges.length),
          label: AppStrings.introBadgesLabel,
          value: AppStrings.introBadgesValue(badges.length),
        ),
        if (badges.isNotEmpty) ...[
          const SizedBox(height: 18),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              for (final badgeId in badges)
                BadgeImage(poemId: badgeId, size: 44),
            ],
          ),
        ],
        const SizedBox(height: 72),
        // 흰 붓 자국 「시 읽으러 가기」 (속은 FilledButton)
        Center(
          child: SizedBox(
            width: 300,
            child: HighlighterButton(
              label: AppStrings.introStart,
              image: AppImages.brushWhite,
              height: 60,
              onPressed: onStart,
            ),
          ),
        ),
      ],
    );
  }
}

/// 「시를 읽은 날 ········ 12일」 — 읽어 주기는 한 문장으로
class _LeaderRow extends StatelessWidget {
  const _LeaderRow({
    required this.semantics,
    required this.label,
    required this.value,
  });

  final String semantics;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final style = AppText.body.copyWith(
      fontFamily: AppFonts.myeongjo,
      color: AppColors.poemInk,
    );
    return Semantics(
      label: semantics,
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(label, style: style),
            const SizedBox(width: 8),
            const Expanded(
              child: Padding(
                padding: EdgeInsets.only(bottom: 6),
                child: CustomPaint(
                  size: Size(double.infinity, 1),
                  painter: _DotsPainter(),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(value, style: style),
          ],
        ),
      ),
    );
  }
}

class _DotsPainter extends CustomPainter {
  const _DotsPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = AppColors.textFaint;
    for (var x = 0.0; x < size.width; x += 5) {
      canvas.drawCircle(Offset(x + 1, size.height / 2), 0.8, paint);
    }
  }

  @override
  bool shouldRepaint(_DotsPainter oldDelegate) => false;
}
