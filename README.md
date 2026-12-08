# 여백

> 시 읽기 보조바퀴 — AI가 시를 대신 해석하지 않고, **질문만 던져** 혼자 읽게 만드는 앱

중앙대학교 모바일프로그래밍 팀 프로젝트 (4인) · Flutter + OpenRouter + Firebase

## 팀

| 이름 | 학번 | GitHub |
| --- | --- | --- |
| 노재혁 | 20236707 | [@jaehyeok-roh](https://github.com/jaehyeok-roh) |
| 장종호 | 20224229 | [@cream-simon](https://github.com/cream-simon) |
| 유승민 | 20233297 | [@yuseungg](https://github.com/yuseungg) |
| 이강민 | 20235615 | [@kangminlee20235615](https://github.com/kangminlee20235615) |

## 실행

```bash
flutter pub get
flutter run --dart-define=OPENROUTER_API_KEY=<키>
```

| 값 | 기본 | 설명 |
| --- | --- | --- |
| `OPENROUTER_API_KEY` | 없음 | 없으면 AI 대신 미리 써 둔 질문 · 문장으로 돈다 |
| `OPENROUTER_QUESTION_MODEL` · `OPENROUTER_COMPARISON_MODEL` | 코드 기본값 | 질문용 · 대조 글용 모델을 바꿀 때만 |
| `USE_FIREBASE` | `true` | `false`면 가짜 저장소 (데모 계정 `demo@gmail.com` / `yeobaek1`) |

Firebase 설정은 Android용만 있다. 웹 · Windows에서는 켜 두어도 가짜 저장소로 돈다.
**키와 `google-services.json`은 코드나 저장소에 쓰지 않는다.**

## 제품 원칙

1. **AI는 답을 주지 않는다.** 응답은 질문으로 끝나고 한 번에 하나만 묻는다.
2. **저장이 유일한 잠금 해제 지점이다.** 해석을 저장해야 전문가 해석 · 다른 사람의 대화가 열린다.
3. **평가하지 않는다.** 기준은 교과서가 아니라 시 안의 근거다. 인용은 원문에 있는지 코드로 검사한다.
4. 앱 어디에도 **"정답", "해설", "올바른"** 을 쓰지 않는다.
5. **명조는 시와 사용자 해석, 고딕은 앱.**

## 화면

| ID | 화면 | 폴더 (`lib/features/`) | 담당 |
| --- | --- | --- | --- |
| S01 · S02 | 로그인 · 가입 | `auth/` | C |
| S13 | 인트로 (로그인 다음, 홈 앞) | `intro/` | D |
| S03 · S04 · S06 | 홈 · 읽기 · 정리와 저장 | `home/` `reading/` `save/` | B |
| S05 | 대화 | `chat/` | A |
| S07 | 대조 | `compare/` | D |
| S08 · S09 | 모두의 대화 목록 · 보기 | `community/` | D |
| S10 · S11 | 설정 보기 · 바꾸기 | `settings/` | C |
| S12 | 프로필 | `profile/` | D |

하단 탭바(시 / 모두의 대화 / 설정)는 S03 · S08 · S10에서만 보인다. 라우트는 `lib/app/router.dart`.

## 폴더

```
lib/
├─ app/              라우터 · 탭바 · 소리(C), 테마 · 언어(A), 문구 strings.dart(전원)
├─ agent/        A   S05 질문 에이전트 (OpenRouter, verify_quote · search_poem_lines)
├─ writers/      D   요약 · 초안 · 대조 글을 쓰는 모델과 그 검사기
├─ compare/      D   내 해석 ↔ 전문가 해석 관계 계산
├─ data/         C   모델, 저장소 (Firestore · 가짜 · 로컬 설정)
├─ ports/ rewards/ D
├─ shared/widgets/   공용 위젯 (노트 · 종이 계열 C, 입력 · 말풍선 계열 A)
└─ features/         화면 (위 표)
assets/poems/        수록 작품과 전문가 해석 (JSON)
firestore_test/      Firestore 보안 규칙 테스트 (에뮬레이터)
docs/                기준 문서
```

정확한 담당은 각 파일 첫 줄의 `// 주인:` 주석을 본다.

## 문서

**기능은 기획서로 확정됐다** — 바꾸려면 팀이 먼저 합의한다.

| 문서 | 내용 |
| --- | --- |
| [`docs/여백-지침서.md`](docs/여백-지침서.md) | 코드 규칙 한 장 요약. **작업 전에 먼저 읽기** |
| [`docs/여백-기획서최종.md`](docs/여백-기획서최종.md) | 기능 · 화면 · 에이전트 · 데이터 · 디자인 토큰. **기준 문서** |
| [`docs/명세서.md`](docs/명세서.md) | 왜 만드는가, 하는 것 · 하지 않는 것 |
| [`docs/여백-네이밍규칙.md`](docs/여백-네이밍규칙.md) | 용어 사전, 클래스 · 파일 · 라우트 · Firestore 이름 |
| [`docs/여백-테마설계.md`](docs/여백-테마설계.md) | 계절 테마 설계 |
| [`docs/여백-시연대본.md`](docs/여백-시연대본.md) | 1분 홍보영상 대본 |

## 협업 규칙

- 브랜치: `main` ← `develop` ← `feat/…` · `fix/…`. PR은 `develop`으로, **1명 이상 승인**, squash merge
- PR마다 CI가 `flutter analyze` · `flutter test` · 보안 규칙 테스트를 돌린다 (`.github/workflows/ci.yml`)
- 자기 파일 밖은 주인에게 요청하거나 작은 PR로 제안한다. `pubspec.yaml` · `router.dart` 변경은 그것만 담은 PR로
- 색 · 글꼴은 `theme.dart`, 화면 문구는 `strings.dart`에만. 화면 파일에 색 코드 · 한국어 문구를 직접 쓰지 않는다
- 행 번호는 **1부터** 센다. 창작 배경 필드는 `creationBackground`
- 비밀값을 실수로 올렸으면 바로 교수님께 키 재발급을 요청한다
- 커밋 메시지: `feat:` `fix:` `refactor:` `docs:` `chore:` + 한국어 설명

## 수록 작품

저작권이 만료된 시만 싣는다 — 윤동주 「서시」, 김소월 「진달래꽃」, 이장희 「봄은 고양이로다」, Robert Frost 「The Road Not Taken」.
