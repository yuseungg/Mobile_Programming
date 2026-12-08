// S12 프로필 — 주인: D (노트 디자인 화면 11/30: C — 천 표지 책 한 권)
// D의 part-d `S12ProfileScreen`을 이름만 맞춰 옮겼다 (docs/여백-이름대조표.md).
// - '보여주는 선반': 닉네임, 누적일수, 받은 뱃지
// - 팔로워 수, 총 공감 수, 순위, 공개한 대화 목록은 없다 (기획서 F8)
// - 내 것 · 남의 것 겸용. 내 것인지는 userId로 판단
// - 뱃지는 문구 없이 이미지만 (기획서 F8) — part-d의 뱃지 이름(별 · 꽃 · 고양이) 글자는 뺐다
// - 프로필을 구독한다 (C의 watchProfile) — 뱃지·누적일수가 바로 반영된다
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../app/strings.dart';
import '../community/locked_notice.dart';
import '../../app/theme.dart';
import '../../data/models/user_profile.dart';
import '../../ports/repository_reading_source.dart';
import '../../ports/reading_source.dart';
import '../../shared/widgets/language_toggle.dart';
import '../../shared/widgets/paper_background.dart';
import 'profile_note_widgets.dart';

/// 화면 한 번에 필요한 것 — 읽기를 한 곳에 모아 둔다
class _ProfileData {
  const _ProfileData({
    required this.profile,
    required this.isMe,
    required this.badgeTitles,
  });

  final UserProfile profile;
  final bool isMe;
  final Map<String, String> badgeTitles; // 뱃지 id(=poemId) → 시 제목
}

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    required this.userId,
    this.source = const RepositoryReadingSource(),
  });

  final String userId;
  final ReadingSource source;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late Stream<_ProfileData> _data = _watch();

  /// 프로필을 구독한다 — 뱃지를 받거나 누적일수가 오르면 화면을 다시 열지
  /// 않아도 바뀐다. 전에는 한 번만 읽어서, S06에서 저장해 뱃지를 받아도
  /// 이 화면을 닫고 다시 열어야 보였다.
  Stream<_ProfileData> _watch() async* {
    final source = widget.source;

    // 뱃지 id는 시 id다. 시 목록은 바뀌지 않으므로 제목을 한 번만 모아 두고
    // 갱신마다 다시 읽지 않는다 (전에는 뱃지 하나마다 poemById를 불렀다).
    final titles = {
      for (final poem in await source.poems()) poem.poemId: poem.title,
    };
    final myUserId = source.myUserId;

    _ProfileData wrap(UserProfile profile) => _ProfileData(
          profile: profile,
          isMe: profile.userId == myUserId,
          badgeTitles: {
            for (final badgeId in profile.badgeIds)
              badgeId: titles[badgeId] ?? badgeId,
          },
        );

    // 먼저 한 번 읽는다. watchProfile은 프로필이 없으면 아무것도 내보내지
    // 않아서, 이것 없이는 없는 사람의 화면이 영원히 로딩에 머문다.
    yield wrap(await source.profileById(widget.userId));

    await for (final profile in source.watchProfile(widget.userId)) {
      yield wrap(profile);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<_ProfileData>(
      stream: _data,
      builder: (context, snapshot) {
        final data = snapshot.data;
        if (snapshot.hasError) {
          return _frame(
            title: '',
            body: Center(
              child: UnavailableNotice(
                onRetry: () => setState(() {
                  _data = _watch();
                }),
              ),
            ),
          );
        }
        if (data == null) {
          return _frame(
            title: '',
            body: const Center(child: CircularProgressIndicator()),
          );
        }
        return _content(context, data);
      },
    );
  }

  /// 종이 배경 · 가운데 명조 제목
  Widget _frame({required String title, required Widget body}) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        centerTitle: true,
        title: Text(
          title,
          style: AppText.screenTitle.copyWith(
            fontFamily: AppFonts.myeongjo,
            fontSize: 22,
          ),
        ),
        actions: const [LanguageToggle()],
      ),
      body: PaperBackground(child: SafeArea(child: body)),
    );
  }

  Widget _content(BuildContext context, _ProfileData data) {
    final profile = data.profile;
    final isMe = data.isMe;

    // 노트 디자인 (11/30): 천 표지 책 한 권 — 표지에 닉네임 · 읽은 날 · 모은 뱃지
    return _frame(
      title: isMe
          ? AppStrings.profileMyTitle
          : AppStrings.profileOtherTitle(profile.nickname),
      body: LayoutBuilder(
        builder: (context, constraints) {
          const footerH = 72.0;
          final maxW =
              math.min(constraints.maxWidth, AppLayout.maxContentWidth) - 56;
          // 화면에 한 번에 들어오게 — 높이로도 맞춘다. 너무 작아지면 스크롤
          final byHeight = (constraints.maxHeight - footerH - 24) * shelfCoverAspect;
          final coverW = math.max(260.0, math.min(maxW, byHeight));
          return SingleChildScrollView(
            padding: const EdgeInsets.only(top: 8, bottom: 16),
            child: Center(
              child: Column(
                children: [
                  ShelfBookCover(
                    width: coverW,
                    nickname: profile.nickname,
                    readDays: profile.totalReadingDays,
                    badgeIds: profile.badgeIds,
                    badgeTitles: data.badgeTitles,
                  ),
                  const SizedBox(height: 20),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Text(
                      isMe
                          ? AppStrings.profileShelfNote
                          : AppStrings.profileOtherShelfNote(profile.nickname),
                      textAlign: TextAlign.center,
                      style: AppText.bodySub.copyWith(
                        fontFamily: AppFonts.myeongjo,
                      ),
                    ),
                  ),
                  if (isMe) ...[
                    const SizedBox(height: 8),
                    Text(AppStrings.profileEmailLinked, style: AppText.caption),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
