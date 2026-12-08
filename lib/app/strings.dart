// 주인: 전원 — 각자 자기 화면 문구만 추가하고, 남의 줄은 고치지 않는다.
// 화면에 나오는 문구는 전부 여기에 모은다. 한 줄마다 한국어와 영어를 함께 적는다:
//   static String get close => _t('닫기', 'Close');
// 어느 쪽을 보여 줄지는 lib/app/language.dart의 appLanguage가 정한다 (전 화면 오른쪽 위 KR / EN).
// 기획서 1장 「쓰지 않는 말」의 세 낱말이 이 파일에 들어가면 안 된다. (확인: grep으로 이 파일만 보면 된다)
// 영어 문구도 같은 뜻의 낱말(answer · correct · explanation · commentary)을 쓰지 않는다.
// 이름 규칙: 화면_무엇 (docs/여백-네이밍규칙.md 7장)
//
// 문구가 언어에 따라 바뀌므로 const가 아니다 — 화면에서 `const Text(AppStrings.x)`로 쓰지 않는다.

import 'language.dart';

class AppStrings {
  AppStrings._();

  static bool get _isEnglish => isEnglish;
  static String _t(String korean, String english) =>
      _isEnglish ? english : korean;

  static const _englishMonths = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  /// 영어 문장 가운데에 들어가는 행 목록: "line 6" · "lines 2, 6"
  static String _englishLines(List<int> lines) =>
      '${lines.length == 1 ? 'line' : 'lines'} ${lines.join(', ')}';

  // ── KR / EN 전환 (전 화면 오른쪽 위) ──────────────
  static const languageKorean = 'KR';
  static const languageEnglish = 'EN';
  static String get languageToggleLabel => _t('언어', 'Language');

  // ── 공통 ──────────────────────────────────────
  static String get appName => _t('여백', 'Yeobaek');
  static String get appSubtitle =>
      _t('시 읽기 보조바퀴', 'Training wheels for reading poems');
  /// 세로쓰기 제목 「여백」 옆 부제 (S01 · S13). 제목 「여백」은 앱 이름이라 번역하지 않고
  /// 한글 그대로 쓴다 — KR은 한 글자씩 세로로, EN은 90도 돌려 위에서 아래로 읽힌다
  static String get appVerticalSubtitle =>
      _t('시 읽기 보조바퀴', 'Yeobaek · training wheels for reading poems');
  static String charCount(int count, int max) => '$count / $max';
  static String lineLabel(int lineNo) => _t('$lineNo행', 'Line $lineNo');
  static String lineList(List<int> lines) => _isEnglish
      ? '${lines.length == 1 ? 'Line' : 'Lines'} ${lines.join(', ')}'
      : lines.map(lineLabel).join(', ');
  static String monthDay(DateTime date) => _t(
        '${date.month}월 ${date.day}일',
        '${_englishMonths[date.month - 1]} ${date.day}',
      );
  static String get close => _t('닫기', 'Close');
  static String stopCount(int count) =>
      _t('$count명', count == 1 ? '1 person' : '$count people');

  // ── 하단 탭바 ─────────────────────────────────
  static String get tabPoems => _t('시', 'Poems');
  static String get tabCommunity => _t('모두의 대화', 'Conversations');
  static String get tabSettings => _t('설정', 'Settings');

  // ── 앱 시작 관문 (로그인 분기) ─────────────────
  static String get authGateFailed => _t(
        '시작하지 못했어요. 인터넷 연결을 확인해 주세요.',
        "Couldn't start. Please check your internet connection.",
      );
  static String get authGateRetry => _t('다시 시도', 'Try again');

  // ── S01 로그인 ────────────────────────────────
  static String get signInEmailLabel => _t('이메일', 'Email');
  static const signInEmailHint = 'example@gmail.com';
  static String get signInPasswordLabel => _t('비밀번호', 'Password');
  static String get signInPasswordHint =>
      _t('비밀번호를 입력하세요', 'Enter your password');
  static String get signInButton => _t('로그인', 'Sign in');
  static String get signInGoogleButton =>
      _t('구글로 시작하기', 'Continue with Google');
  static String get signInOr => _t('또는', 'or');
  static String get signInNoAccount => _t('처음이라면', 'New here?');
  static String get signInGoToSignUp => _t('가입하기', 'Sign up');

  // ── S02 가입 ──────────────────────────────────
  static String get signUpTitle => _t('가입하기', 'Sign up');
  static String get signUpHeading =>
      _t('읽은 것을 남기려면', 'To keep what you read');
  static String get signUpSubheading =>
      _t('구글 이메일로 계정을 만듭니다.', 'Create an account with your Gmail address.');
  static String get signUpEmailHelper =>
      _t('gmail.com 주소만 쓸 수 있어요', 'Only gmail.com addresses');
  static String get signUpPasswordHint => _t('6자 이상', 'At least 6 characters');
  static String get signUpPasswordHelper => _t(
        '영문 소문자와 숫자만 쓸 수 있어요',
        'Lowercase letters and numbers only',
      );
  /// 노트 디자인 (11/29) 비밀번호 칸 아래 한 줄 — 길이와 글자 규칙을 함께
  static String get signUpPasswordRule => _t(
        '6자 이상 · 영문 소문자와 숫자만 쓸 수 있어요',
        'At least 6 · lowercase letters and numbers only',
      );
  static String get signUpPasswordConfirmLabel =>
      _t('비밀번호 확인', 'Confirm password');
  static String get signUpPasswordConfirmHint =>
      _t('한 번 더 입력하세요', 'Enter it once more');
  static String get signUpPasswordMatch =>
      _t('비밀번호가 일치합니다', 'Passwords match');
  static String get signUpPasswordMismatch =>
      _t('비밀번호가 서로 다릅니다', "Passwords don't match");
  static String get signUpNicknameLabel => _t('닉네임', 'Nickname');
  static String get signUpNicknameNotice => _t(
        '닉네임은 앱이 정해 드립니다. 새로고침하면 바뀝니다.',
        'The app picks a nickname for you. Refresh to get another.',
      );
  static String get signUpNicknameRefresh =>
      _t('다른 닉네임', 'Another nickname');
  static String get signUpButton => _t('가입하기', 'Sign up');
  static String get signUpHaveAccount =>
      _t('이미 계정이 있다면', 'Already have an account?');
  static String get signUpGoToSignIn => _t('로그인', 'Sign in');
  static String get signUpEmailInvalid =>
      _t('gmail.com 주소를 입력해 주세요', 'Please enter a gmail.com address');
  static String signUpPasswordTooShort(int min) =>
      _t('$min자 이상 입력해 주세요', 'Please enter at least $min characters');
  static String signUpNicknameAdjusted(String nickname) => _t(
        '같은 닉네임이 있어서 「$nickname」(으)로 정했어요',
        'That nickname was taken, so you are “$nickname”',
      );

  // ── S02 닉네임만 정하기 (구글로 처음 들어온 사람) ──
  static String get nicknameOnlyTitle => _t('닉네임 정하기', 'Choose a nickname');
  static String get nicknameOnlyHeading => _t('처음 오셨네요', 'Welcome');
  static String get nicknameOnlySubheading => _t(
        '여백에서 쓸 닉네임을 정해 주세요.',
        'Choose the nickname you will use on Yeobaek.',
      );
  static String get nicknameOnlyButton => _t('시작하기', 'Get started');
  static String get nicknameOnlyOtherAccount =>
      _t('다른 계정으로 로그인', 'Sign in with another account');

  // ── 로그인 · 가입 오류 ─────────────────────────
  static String get authErrorInvalidCredentials =>
      _t('이메일이나 비밀번호가 맞지 않아요', 'Email or password is wrong');
  static String get authErrorEmailInUse => _t(
        '이미 가입된 이메일이에요. 로그인해 주세요',
        'This email is already registered. Please sign in',
      );
  static String get authErrorNotGmail =>
      _t('gmail.com 계정만 쓸 수 있어요', 'Only gmail.com accounts can be used');
  static String get authErrorNetwork =>
      _t('인터넷 연결을 확인해 주세요', 'Please check your internet connection');
  static String get authErrorUnknown =>
      _t('잠시 후 다시 시도해 주세요', 'Please try again in a moment');

  // ── S03 홈 (B) ────────────────────────────────
  static String homeTotalDays(int days) => _t(
        '지금까지 $days일 시를 읽었어요',
        days == 1
            ? "You've read poems on 1 day so far"
            : "You've read poems on $days days so far",
      );
  static String get homeProfileTooltip => _t('내 프로필', 'My profile');
  static String get homeTodayPoem => _t('오늘의 시', "Today's poem");
  static String get homeStartReading => _t('혼자 읽기 시작', 'Start reading alone');
  static String get homePoemList => _t('시 목록', 'Poems');
  static String get homeReadMark => _t('읽음', 'Read');
  static String get homeContinueTitle => _t('이어 읽기', 'Keep reading');
  static String homeContinueSubtitle(String firstWord) => _t(
        '‘$firstWord’에서 시작한 대화를 이어 가요',
        'Continue the conversation that began with ‘$firstWord’',
      );
  // 대화한 시를 누르면 뜨는 선택 (이어 읽기는 homeContinueTitle 그대로 씀)
  static String get homeReset => _t('초기화', 'Reset');
  static String get homeResetMessage => _t(
        '초기화하면 이전 대화와 저장한 해석, 밑줄이 모두 사라지고, 처음부터 다시 읽을 수 있어요.',
        'Resetting removes your previous conversation, saved interpretation and underlines, so you can read this poem again from the start.',
      );
  static String get homeResetCancel => _t('취소', 'Cancel');
  static String get homeResetFailed => _t(
        '초기화하지 못했어요. 잠시 뒤에 다시 해 주세요.',
        "Couldn't reset. Please try again in a moment.",
      );

  // ── S04 읽기 ──────────────────────────────────
  static String readingAppBarTitle(String author, String title) =>
      _t('$author 「$title」', '$author, “$title”');
  static String readingAuthorYear(String author, int year) => '$author · $year';
  // 노트 쪽 넘기기 (S04, C) — 모서리 단추 · 읽어 주기
  static String get pageNext => _t('다음 쪽', 'Next page');
  static String get pagePrevious => _t('앞 쪽', 'Previous page');
  // 여러 쪽인 시에서 포스트잇 위에 — 다른 쪽에서 멈춘 줄도 있다는 걸 알게
  static String readingMarkedCount(int count) =>
      _t('멈춘 줄 $count', count == 1 ? '1 line marked' : '$count lines marked');
  static String get readingStopGuide => _t(
        '마음이 멈춘 줄을 눌러 보세요. 아무것도 안 눌러도 됩니다.',
        'Tap a line where your mind paused. You can also tap nothing.',
      );
  static String get readingMarkFailed => _t(
        '표시하지 못했어요. 잠시 뒤에 다시 눌러 주세요.',
        "Couldn't mark it. Please tap again in a moment.",
      );
  static String get readingFirstWordLabel =>
      _t('읽고 떠오른 낱말 하나', 'One word that came to mind');
  static String get readingFirstWordFixed => _t(
        '이 낱말에서 대화를 시작했어요.',
        'You started the conversation with this word.',
      );
  static String get readingStartChat =>
      _t('이 낱말로 대화 시작', 'Start a conversation with this word');
  static String get readingContinueChat =>
      _t('대화 이어 하기', 'Continue the conversation');
  static String get readingEndWithWord =>
      _t('낱말만 남기고 끝내기', 'Just keep the word and finish');

  // ── S05 대화 ──────────────────────────────────
  static String chatTitle(String title) =>
      _t('$title — 읽는 중', '$title — reading');
  static String get chatHintButton => _t('힌트 더 주세요', 'Give me a hint');
  static String get chatFullPoem => _t('시 전체', 'Full poem');
  static String get chatHintTitle => _t('시에서 찾아볼 것', 'Look for this in the poem');
  static String get chatSummarizeButton =>
      _t('내 해석 정리하기', 'Gather my interpretation');
  static String get chatInputHint => _t('생각을 적어 보세요', 'Write your thoughts');
  static String get chatSendButton => _t('보내기', 'Send');
  static String get chatStopButton => _t('중단', 'Stop');
  static String get chatResponding =>
      _t('질문을 고르는 중…', 'Choosing a question…');
  // 답이 늦을 때 — 「고르는 중…」만 1분 떠 있으면 멈춘 줄 앎 (삼성 12/05)
  static String get chatRespondingLong => _t(
        'AI의 답변이 늦어지고 있어요. 조금만 기다려 주세요.',
        'The AI is taking longer than usual. Please wait a moment.',
      );
  // 힌트를 기다리는 동안 — 멈춘 게 아니라는 것을 보인다. 늦어지면 준비한 힌트로 대신한다
  static String get chatHintWaiting =>
      _t('시에서 실마리를 찾고 있어요…', 'Looking for a clue in the poem…');
  static String get chatHintWaitingLong => _t(
        '조금 걸리고 있어요. 늦어지면 준비해 둔 힌트를 보여 드릴게요.',
        "This is taking a moment. If it runs late, you'll see a prepared hint.",
      );
  // 대화를 저장하지 못했을 때 — 조용히 넘어가면 대화가 날아가도 모른다
  static String get chatSaveFailed => _t(
        '대화를 저장하지 못했어요. 다음 말을 보낼 때 다시 저장할게요.',
        "Couldn't save the conversation. We'll try again with your next message.",
      );
  static String get chatSaveBlocked => _t(
        '대화를 아직 저장하지 못해 정리로 넘어갈 수 없어요. 연결을 확인하고 다시 눌러 주세요.',
        "The conversation isn't saved yet, so you can't move on. Check your connection and tap again.",
      );

  // ── S06 정리 · 저장 (B) ────────────────────────
  static String get saveTitle => _t('내 해석', 'My interpretation');
  static String get saveDraftNotice => _t(
        '대화에서 내가 한 말만 모았어요. 내 문장이 되도록 고쳐 쓰고 저장하세요.',
        'We gathered your own words from the conversation. Edit them and save — the sentences you save should be yours.',
      );
  // 저장했거나 기기에 보관해 둔 해석을 불러왔을 때 (모은 말이 아니라서 위 문구가 틀림)
  static String get saveEarlierNotice => _t(
        '전에 써 둔 해석이에요. 고쳐서 다시 저장할 수 있어요.',
        "This is the interpretation you wrote before. You can edit it and save again.",
      );
  static String get saveDrafting => _t(
        '내가 한 말로 초안을 다듬고 있어요. 잠깐만 기다려 주세요.',
        'Tidying your own words into a draft. Just a moment.',
      );
  static String get saveDraftWrittenNotice => _t(
        'AI가 내가 한 말만 모아 다듬은 초안이에요. 내 문장으로 고쳐야 저장할 수 있어요.',
        'AI tidied only your own words into this draft. Edit it into your own sentences to save.',
      );
  static String get saveEvidenceLabel =>
      _t('대화에서 확인한 줄', 'Lines confirmed in the conversation');
  static String get savePublicLabel =>
      _t('모두의 대화에 공개하기', 'Share in Conversations');
  // 공개하면 대화 전체 · 요약 · 해석이 올라간다 (S09 3 · 4번) — 동의하는 범위라 그대로 적는다
  static String get savePublicCaption => _t(
        '대화 전체와 요약, 해석을 닉네임과 함께 올립니다',
        'Your whole conversation, a summary and your interpretation are posted with your nickname',
      );
  static String get savePublicFixed => _t(
        '이미 공개한 대화는 되돌릴 수 없어요.',
        "A conversation you've shared can't be unshared.",
      );
  static String get saveLockNotice => _t(
        '저장해야 전문가 해석과 다른 사람의 대화가 열려요.',
        "Expert interpretations and others' conversations open only after you save.",
      );
  static String get saveButton => _t('저장하기', 'Save');
  // 대조 연 뒤 S06 — 고칠 것도 저장할 것도 없을 때 단추
  static String get saveGoComparison => _t('다른 읽기와 나란히 보기', 'See it beside other readings');
  static String get saveLockedNotice => _t(
        '대조를 연 뒤라 해석은 더 고칠 수 없어요.',
        "You've opened the comparison, so the interpretation can no longer be edited.",
      );
  static String get saveFailed =>
      _t('저장하지 못했어요. 다시 눌러 주세요.', "Couldn't save. Please tap again.");
  // 저장 누르고 S07 열리기 전까지 S06을 덮는 마스코트 아래 한 줄
  static String get saveSaving => _t('해석을 저장하고 있어요', 'Saving your interpretation');
  static String get saveKeptForLater => _t(
        '지금은 저장하지 못해서 기기에 보관해 뒀어요. 다음에 앱을 열면 다시 저장할게요.',
        "Couldn't save right now, so it's kept on this device. We'll save it next time you open the app.",
      );
  // 고친 해석을 저장 안 하고 뒤로 갈 때 묻는 창
  static String get saveLeaveMessage => _t(
        '고친 해석을 아직 저장하지 않았어요. 나가면 고친 글이 사라져요.',
        "You haven't saved your changes. If you leave, your edits will be lost.",
      );
  static String get saveLeaveStay => _t('계속 쓰기', 'Keep writing');
  static String get saveLeaveGo => _t('나가기', 'Leave');
  // S11에서 바꾼 설정을 저장 안 하고 뒤로 갈 때 묻는 창 (나가기 단추는 saveLeaveGo)
  static String get settingsLeaveMessage => _t(
        '바꾼 설정을 아직 저장하지 않았어요. 나가면 바꾼 것이 사라져요.',
        "You haven't saved your settings. If you leave, your changes will be lost.",
      );
  static String get settingsLeaveStay => _t('계속 고르기', 'Keep editing');
  static String get homePendingSaved =>
      _t('보관해 둔 해석을 저장했어요.', 'Saved the interpretation kept on this device.');

  // ── S07 대조 (D) ──────────────────────────────
  static String comparisonTitle(String poemTitle) =>
      _t('$poemTitle — 대조', '$poemTitle — comparison');
  /// 노트 디자인 (11/29) 화면 제목 — 시 제목은 옆에 작게 따로 붙인다
  static String get comparisonHeading =>
      _t('다른 읽기와 나란히', 'Side by side with other readings');
  static String get comparisonMineLabel => _t('내 해석', 'My interpretation');
  static String comparisonPoemInfo(String title, String author, int year) =>
      '$title · $author ($year)';
  /// 내 카드의 꼬리표. 전문가 카드의 「같은 줄에서 출발했어요」와 **짝이 되게
  /// 「줄」로 말한다.** 「내 해석」이라고만 쓰면 무엇과 같은 줄인지 화면에
  /// 가리킬 곳이 없다 (2026-11-25 사용자 피드백).
  /// 고른 줄이 없으면 줄을 말할 수 없으므로 그때만 해석이라고 쓴다.
  static String comparisonMine(List<int> lines) => lines.isEmpty
      ? _t('내가 쓴 해석', 'What I wrote')
      : _t(
          '내가 출발한 줄: ${lineList(lines)}',
          'I started from ${_englishLines(lines)}',
        );
  static String get comparisonMineCaption =>
      _t('내가 직접 다듬어 저장한 생각', 'Thoughts I refined and saved myself');
  static String get comparisonRelationSameLines =>
      _t('같은 곳을 봤어요', 'We looked at the same place');
  static String get comparisonRelationPartialOverlap =>
      _t('같은 줄에서 출발했어요', 'We started from the same line');
  static String comparisonRelationDifferentLines(List<int> lines) => _t(
        '이 해석은 ${lines.join(', ')}행을 중심으로 읽었어요',
        'This interpretation centers on ${_englishLines(lines)}',
      );
  static String get comparisonNoExperts => _t(
        '이 시의 전문가 해석은 준비 중이에요.',
        'Expert interpretations for this poem are being prepared.',
      );

  /// 비교 문장을 모델이 쓰지 못했을 때 (키 없음 · 실패 · 취소).
  /// 공통점부터 말하고, 내가 놓친 것을 가리키지 않는다 (기획서 4장).
  static String comparisonFallbackSameLines(List<int> lines) => _t(
        '두 읽기 모두 ${lines.join(', ')}행을 근거로 삼았어요.',
        'Both readings draw on ${_englishLines(lines)}.',
      );
  static String comparisonFallbackPartialOverlap(List<int> lines) => _t(
        '두 읽기 모두 ${lines.join(', ')}행을 지나가요.',
        'Both readings pass through ${_englishLines(lines)}.',
      );
  static String get comparisonFallbackDifferentLines => _t(
        '두 읽기는 서로 다른 줄에서 출발해요.',
        'The two readings start from different lines.',
      );
  static String get comparisonCreationBackground =>
      _t('창작 배경 보기', 'How the poem was written');
  static String get comparisonCreationBackgroundTitle =>
      _t('창작 배경', 'Background');
  static String get comparisonGoCommunity =>
      _t('다른 사람의 대화 보기', "See others' conversations");

  // ── S08 대화 목록 (D) ─────────────────────────
  static String get communityTitle => _t('모두의 대화', 'Conversations');
  static String get communityEmpty =>
      _t('아직 공개된 대화가 없어요.', 'No shared conversations yet.');

  /// 잠금 — 그 시의 해석을 저장해야 남의 대화가 열린다 (기획서 5장 「잠금 한 곳」)
  static String get communityLockedTitle =>
      _t('아직 열리지 않았어요', 'Not open yet');
  static String get communityLockedBody => _t(
        '이 시를 끝까지 읽고 내 해석을 저장하면 다른 사람의 대화가 열려요.',
        "Read this poem through and save your interpretation to open others' conversations.",
      );
  static String get communityLockedAction =>
      _t('이 시 읽으러 가기', 'Go read this poem');

  /// 읽어 오지 못했을 때. 이유를 단정하지 않는다 — 잠금일 수도, 네트워크일
  /// 수도 있다. 화면이 영원히 도는 것보다 낫다.
  static String get noticeUnavailable =>
      _t('지금은 가져올 수 없어요.', "Can't load this right now.");
  static String get noticeUnavailableAction => _t('다시 시도', 'Try again');

  // ── S09 대화 보기 (D) ─────────────────────────
  /// 노트 디자인 (11/29) 화면 제목 — 시인 · 시 제목은 옆에 작게 따로 붙인다
  static String get communityDetailHeading =>
      _t('한 사람의 대화', "One reader's conversation");
  static String get communityDetailEvidenceLabel =>
      _t('확인된 근거', 'Confirmed evidence');
  static String get communityDetailFirstWord => _t('1  처음 떠오른 낱말', '1  First word');
  static String get communityDetailFirstWordNote => _t(
        '이 낱말에서 AI와의 대화가 시작됐어요.',
        'The conversation with AI began from this word.',
      );
  static String get communityDetailSummary =>
      _t('2  대화의 흐름', '2  How the conversation went');

  /// 요약을 모델이 쓰지 못했을 때 (키 없음 · 실패 · 취소). 사실만 적는다.
  /// 요약은 한국어 · 영어 두 벌로 저장되는 글이라, 화면 언어가 아니라 [language]로 쓴다.
  static String communitySummaryFallback(
    String firstWord,
    int questionCount, {
    required AppLanguage language,
  }) {
    final english = language == AppLanguage.en;
    if (questionCount > 0) {
      if (!english) return '「$firstWord」에서 시작해 질문 $questionCount개를 지난 대화예요.';
      return questionCount == 1
          ? 'A conversation that began with “$firstWord” and went through 1 question.'
          : 'A conversation that began with “$firstWord” and went through $questionCount questions.';
    }
    return english
        ? 'A conversation that began with “$firstWord”.'
        : '「$firstWord」에서 시작한 대화예요.';
  }
  static String get communityDetailInterpretation =>
      _t('3  끝에 남긴 해석', '3  The interpretation they left');
  static String get communityDetailTranscript =>
      _t('4  대화 기록', '4  The conversation');
  static String get communityDetailTranscriptEmpty => _t(
        '함께 올라온 대화 기록이 없어요.',
        'No conversation was posted with this.',
      );
  static String communityDetailEmpathyCount(int count) =>
      _t('공감 $count', 'Empathy $count');
  static String get communityDetailEmpathyNote => _t(
        '공감은 순위나 평가에 쓰이지 않아요.',
        'Empathy is never used for ranking or rating.',
      );
  static String get communityDetailEmpathyFailed => _t(
        '공감을 저장하지 못했어요. 잠시 뒤 다시 눌러 주세요.',
        "Couldn't save your empathy. Please tap again in a moment.",
      );

  // ── S10 설정 보기 ─────────────────────────────
  static String get settingsTitle => _t('설정', 'Settings');
  static String get settingsModelSection => _t('AI 모델', 'AI models');
  static String get settingsQuestionModel => _t('질문 · 힌트', 'Questions · Hints');
  static String get settingsComparisonModel =>
      _t('비교 · 요약', 'Comparison · Summary');
  static String get settingsModelCaption => _t(
        '질문에는 신중한 모델, 비교와 요약에는 빠른 모델을 써요.',
        'A careful model asks questions; a fast model compares and summarizes.',
      );
  static String get settingsToneSection => _t('AI 말투', 'AI tone');
  static String get settingsUsageSection => _t('이번 달 사용량', 'Usage this month');
  static String settingsUsage(int questionCount, int comparisonCount) => _t(
        '질문 $questionCount회 · 비교 $comparisonCount회',
        'Questions $questionCount · Comparisons $comparisonCount',
      );
  static String get settingsEditButton => _t('설정 바꾸기', 'Change settings');
  static String get settingsLoadFailed => _t(
        '설정을 불러오지 못했어요. 잠시 후 다시 열어 주세요.',
        "Couldn't load settings. Please open this again in a moment.",
      );
  static String get settingsSignOut => _t('로그아웃', 'Sign out');
  static String get settingsSignOutDialogTitle =>
      _t('로그아웃할까요?', 'Sign out?');
  static String get settingsSignOutDialogBody => _t(
        '다시 로그인하면 읽은 기록은 그대로 있어요.',
        'Your reading history will still be here when you sign back in.',
      );
  static String get settingsSignOutCancel => _t('취소', 'Cancel');
  static String get settingsSignOutFailed => _t(
        '로그아웃하지 못했어요. 잠시 후 다시 해 주세요.',
        "Couldn't sign out. Please try again in a moment.",
      );

  // ── S11 설정 바꾸기 ───────────────────────────
  static String get settingsEditTitle => _t('설정 바꾸기', 'Change settings');
  /// 노트 디자인 (11/30) S11 제목 아래 한 줄
  static String get settingsEditGuide => _t(
        '연필로 동그라미 친 것이 지금 고른 것이에요.',
        'What is circled in pencil is your current choice.',
      );
  static String get settingsEditQuestionModel =>
      _t('질문을 만들 때 쓸 모델', 'Model for asking questions');
  static String get settingsEditComparisonModel =>
      _t('비교할 때 쓸 모델', 'Model for comparing');
  static String get settingsEditTone => _t('AI 말투', 'AI tone');
  static String get settingsEditDeleteHistory =>
      _t('대화 기록 지우기', 'Delete conversation history');
  static String get settingsEditDeleteAction => _t('지우기', 'Delete');
  static String get settingsEditSave => _t('저장', 'Save');
  static String get settingsEditDeleteHistoryCaption => _t(
        '저장한 해석과 뱃지는 남아요.',
        'Saved interpretations and badges stay.',
      );
  static String get settingsEditSaved => _t('설정을 저장했어요.', 'Settings saved.');
  static String get settingsEditSaveFailed => _t(
        '저장하지 못했어요. 잠시 후 다시 해 주세요.',
        "Couldn't save. Please try again in a moment.",
      );
  static String get settingsDeleteDialogTitle =>
      _t('대화 기록을 지울까요?', 'Delete conversation history?');
  static String get settingsDeleteDialogBody => _t(
        '모든 시에서 AI와 나눈 대화가 지워지고, 되돌릴 수 없어요.\n'
            '저장한 해석, 뱃지, 시를 읽은 날, 공개한 대화는 그대로 남아요.',
        'Your conversations with AI on every poem will be deleted. This cannot be undone.\n'
            'Saved interpretations, badges, reading days and shared conversations stay.',
      );
  static String get settingsDeleteCancel => _t('취소', 'Cancel');
  static String get settingsDeleteDone =>
      _t('대화 기록을 지웠어요.', 'Conversation history deleted.');
  static String get settingsDeleteFailed => _t(
        '지우지 못했어요. 잠시 후 다시 해 주세요.',
        "Couldn't delete. Please try again in a moment.",
      );

  // 말투 (S10 · S11 공용)
  static String get tonePlain => _t('담백하게', 'Plain');
  static String get toneGentle => _t('부드럽게', 'Gentle');

  // ── S12 프로필 (D) ────────────────────────────
  static String get profileMyTitle => _t('내 선반', 'My shelf');
  static String profileOtherTitle(String nickname) =>
      _t('$nickname의 선반', "$nickname's shelf");
  static String get profileEmailLinked =>
      _t('이메일 계정으로 연결됨', 'Linked to an email account');
  /// 노트 디자인 (11/30) 표지 위 한 줄
  static String profileReadDays(int days) =>
      _t('지금까지 $days일 시를 읽었어요',
          'Read poems on $days ${days == 1 ? 'day' : 'days'} so far');
  static String get profileTotalDaysLabel => _t('시를 읽은 날', 'Days reading poems');
  static String get profileBadges => _t('모은 시 뱃지', 'Poem badges');
  static String profileBadgeCount(int count) => _t('$count개', '$count');
  static String get profileBadgesCaption => _t(
        '끝까지 읽고 생각을 저장한 시마다 그 시를 닮은 뱃지가 남습니다.',
        'Each poem you read through and save your thoughts on leaves a badge that resembles it.',
      );
  static String get profileNoBadges => _t(
        '아직 모은 뱃지가 없습니다.\n시를 읽고 해석을 저장해 보세요.',
        'No badges yet.\nRead a poem and save your interpretation.',
      );
  static String get profileShelfNote => _t(
        '프로필은 당신의 생각을 모아두는 조용한 선반입니다.',
        'Your profile is a quiet shelf that holds your thoughts.',
      );
  /// 남의 프로필(S12)일 때 — 「당신의」는 보는 사람이 아니라 그 사람의 선반이라
  static String profileOtherShelfNote(String nickname) => _t(
        '$nickname 님이 생각을 모아두는 조용한 선반입니다.',
        'A quiet shelf where $nickname keeps their thoughts.',
      );

  // ── S13 안내 ──────────────────────────────────
  static String get introStart => _t('시 읽으러 가기', 'Go read poems');
  static String get introSkip => _t('건너뛰기', 'Skip');
  static String get introLinesTitle => _t('마음에 남은 줄', 'Lines that stayed with you');
  static String get introLinesEmpty => _t(
        '시를 한 편 읽고 나면, 처음 멈춘 줄이 여기에 남습니다.',
        'After you read a poem, the first line where your mind paused will appear here.',
      );
  static String get introStatusTitle => _t('지금까지', 'So far');
  static String introDays(int count) => _t(
        '시를 읽은 날 $count일',
        count == 1 ? '1 day reading poems' : '$count days reading poems',
      );
  static String introShared(int count) => _t(
        '모두에게 나눈 글 $count편',
        count == 1 ? '1 piece shared with everyone' : '$count pieces shared with everyone',
      );
  static String introBadges(int count) => _t(
        '받은 뱃지 $count개',
        count == 1 ? '1 badge earned' : '$count badges earned',
      );
  /// 노트 디자인 (11/30) — 마음에 남은 줄 아래 출처 「— 윤동주, 「서시」」
  static String introLineSource(String author, String title) =>
      '— ${readingAppBarTitle(author, title)}'; // KR 「」 / EN “ ” — 시 정보 꼴은 한 함수로
  /// 노트 디자인 (11/30) — 「지금까지」 표: 왼쪽 이름 · 점선 · 오른쪽 값
  /// (읽어 주기는 위의 introDays · introShared · introBadges 한 문장으로 읽는다)
  static String get introDaysLabel => _t('시를 읽은 날', 'Days reading poems');
  static String introDaysValue(int count) => _t('$count일', '$count');
  static String get introSharedLabel =>
      _t('모두에게 나눈 글', 'Shared with everyone');
  static String introSharedValue(int count) => _t('$count편', '$count');
  static String get introBadgesLabel => _t('받은 뱃지', 'Badges earned');
  static String introBadgesValue(int count) => _t('$count개', '$count');

  // ── 로딩 (S06 → S07 전환, D) ──────────────────
  /// 기다리는 동안 보이는 글자. 한 글자씩 파도치듯 튄다 (AppLoading).
  /// 글자 수가 바뀌면 파도 길이도 그만큼 바뀐다 — 마음껏 줄이고 늘려도 된다.
  /// 이미 영어라 KR / EN 모두 같다. AppLoading의 const 기본값으로 쓰여서 const로 둔다.
  static const loadingLabel = 'LOADING......';

  /// 글자 아래 한 줄. S07 대조가 열리기까지가 이 앱에서 가장 긴 기다림이라
  /// (모델이 비교 문장을 쓰는 시간) 무엇을 기다리는지 적어 둔다. 로딩 화면은 지금 이 한 자리에서만 쓴다.
  /// 저장은 S06에서 이미 끝났고, 잠긴 해석을 다시 보러 올 때도 같은 화면이라
  /// 「저장하고 있어요」라고 적으면 틀린다 (태블릿 12/04).
  static String get loadingSavingConversation =>
      _t('내 해석과 다른 읽기를 나란히 놓고 있어요', 'Placing your reading beside the others');
}
