// 주인: D — S06 초안. 폴백(사용자 말 그대로 잇기)과 모델 구현.
// 네트워크 대신 정해진 응답을 돌려주는 가짜 전송을 끼운다 — 무료 한도를 쓰지 않는다.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:yeobaek/agent/cancel_token.dart';
import 'package:yeobaek/agent/openrouter_client.dart';
import 'package:yeobaek/agent/transport/http_types.dart';
import 'package:yeobaek/app/language.dart';
import 'package:yeobaek/data/models/chat_message.dart';
import 'package:yeobaek/data/models/settings.dart';
import 'package:yeobaek/writers/draft_writer.dart';
import 'package:yeobaek/writers/fake_draft_writer.dart';
import 'package:yeobaek/writers/openrouter_draft_writer.dart';

class _ScriptedTransport {
  _ScriptedTransport(List<HttpResponseData> responses)
    : _responses = [...responses];

  final List<HttpResponseData> _responses;
  final requests = <Map<String, Object?>>[];

  Future<HttpResponseData> post(
    Uri uri, {
    required Map<String, String> headers,
    required String body,
    required Duration timeout,
    CancelToken? cancelToken,
  }) async {
    requests.add(jsonDecode(body) as Map<String, Object?>);
    return _responses.removeAt(0);
  }
}

HttpResponseData _text(String text) => HttpResponseData(
  statusCode: 200,
  body: jsonEncode({
    'choices': [
      {
        'finish_reason': 'stop',
        'message': {'role': 'assistant', 'content': text},
      },
    ],
  }),
);

HttpResponseData _error(int statusCode) => HttpResponseData(
  statusCode: statusCode,
  body: jsonEncode({
    'error': {'code': statusCode, 'message': 'boom'},
  }),
);

void main() {
  const request = DraftRequest(
    poemId: 'seosi',
    firstWord: '부끄러움',
    language: AppLanguage.ko,
    conversation: [
      ChatMessage(
        role: ChatRole.assistant,
        text: "'별'이 나오는 두 줄 가운데 어느 쪽이 먼저 눈에 들어왔나요?",
      ),
      ChatMessage(role: ChatRole.user, text: '하늘을 보면서 부끄럽다는 게 이상했어요'),
      ChatMessage(role: ChatRole.user, text: '  '),
      ChatMessage(
        role: ChatRole.user,
        text: '잎새에 이는 바람에도 괴로워했다는 줄이 그 부끄러움이랑 이어진 것 같아요.',
      ),
    ],
  );

  const joined =
      '하늘을 보면서 부끄럽다는 게 이상했어요. '
      '잎새에 이는 바람에도 괴로워했다는 줄이 그 부끄러움이랑 이어진 것 같아요.';
  const smoothed =
      '하늘을 보면서 부끄럽다는 게 이상했는데, '
      '잎새에 이는 바람에도 괴로워했다는 줄이 그 부끄러움과 이어진 것 같다.';

  group('FakeDraftWriter — 기획서 MVP 동작', () {
    test('사용자 말만 순서대로 잇고, 마침표가 없으면 붙인다', () async {
      final result = await const FakeDraftWriter().write(request);
      expect(result.text, joined);
      expect(result.isFallback, isTrue);
    });

    test('AI의 말은 들어가지 않는다', () async {
      final result = await const FakeDraftWriter().write(request);
      expect(result.text, isNot(contains('눈에 들어왔나요')));
    });

    test('사용자가 한 말이 없으면 빈 초안', () async {
      final result = await const FakeDraftWriter().write(
        const DraftRequest(
          poemId: 'seosi',
          firstWord: '별',
          language: AppLanguage.ko,
          conversation: [],
        ),
      );
      expect(result.text, isEmpty);
    });
  });

  group('OpenRouterDraftWriter', () {
    var callCount = 0;
    OpenRouterDraftWriter writerWith(_ScriptedTransport transport) {
      callCount = 0;
      return OpenRouterDraftWriter(
        client: OpenRouterClient(apiKey: 'test-key', postJson: transport.post),
        model: 'test/model',
        fallback: const FakeDraftWriter(),
        tone: Tone.plain,
        onModelCall: () async => callCount++,
      );
    }

    String userOf(Map<String, Object?> body) => [
      for (final message in body['messages'] as List)
        if ((message as Map)['role'] == 'user') '${message['content']}',
    ].join('\n');

    test('검사를 통과한 초안은 그대로 쓴다 — 폴백이 아니다', () async {
      final transport = _ScriptedTransport([_text(smoothed)]);
      final result = await writerWith(transport).write(request);
      expect(result.text, smoothed);
      expect(result.isFallback, isFalse);
      expect(callCount, 1);
    });

    // 12/02 (B): 답만 주면 「좀 다르네」가 무엇에 대한 말인지 몰라서 AI 질문을 맥락으로 준다.
    // 질문은 「참고만」 표시를 달고, 검사 기준(sources)에는 들어가지 않는다
    test('AI 질문은 「참고만」 표시를 달아 맥락으로 들어가고, 검사 기준에는 안 들어간다', () async {
      final transport = _ScriptedTransport([_text(smoothed)]);
      await writerWith(transport).write(request);
      final user = userOf(transport.requests.single);
      expect(user, contains('부끄러움'));
      expect(user, contains('그 사람: 하늘을 보면서'));
      expect(user, contains("(AI 질문 — 참고만) '별'이 나오는 두 줄"));
      expect(request.sources.join(), isNot(contains('눈에 들어왔나요')));
      expect(transport.requests.single['tool_choice'], 'none');
    });

    test('지어낸 초안은 한 번 다시 쓰게 하고, 고치면 그걸 쓴다', () async {
      final transport = _ScriptedTransport([
        _text('이 시는 식민지 시대 지식인의 고뇌와 순결한 양심을 노래한다. 별은 희망을 상징한다.'),
        _text(smoothed),
      ]);
      final result = await writerWith(transport).write(request);
      expect(result.text, smoothed);
      expect(result.isFallback, isFalse);
      expect(callCount, 2);
      expect(userOf(transport.requests.last), contains('(앱 안내)'));
    });

    test('다시 써도 걸리면 사용자 말을 그대로 잇는다', () async {
      const invented = '이 시는 식민지 시대 지식인의 고뇌와 순결한 양심을 노래한다. 별은 희망을 상징한다.';
      final transport = _ScriptedTransport([_text(invented), _text(invented)]);
      final result = await writerWith(transport).write(request);
      expect(result.text, joined);
      expect(result.isFallback, isTrue);
      expect(callCount, OpenRouterDraftWriter.maxRewrites + 1);
    });

    test('호출이 실패하면 예외 없이 폴백', () async {
      final transport = _ScriptedTransport([_error(500)]);
      final result = await writerWith(transport).write(request);
      expect(result.text, joined);
      expect(result.isFallback, isTrue);
    });

    test('사용자가 한 말이 없으면 모델을 부르지 않는다', () async {
      final transport = _ScriptedTransport([_text('부르면 안 되는 응답')]);
      final result = await writerWith(transport).write(
        const DraftRequest(
          poemId: 'seosi',
          firstWord: '별',
          language: AppLanguage.ko,
          conversation: [
            ChatMessage(role: ChatRole.assistant, text: '어느 줄에서 멈췄나요?'),
          ],
        ),
      );
      expect(transport.requests, isEmpty);
      expect(callCount, 0);
      expect(result.isFallback, isTrue);
    });

    test('영어 요청은 영어 지시문으로', () async {
      const english = DraftRequest(
        poemId: 'seosi',
        firstWord: 'shame',
        language: AppLanguage.en,
        conversation: [
          ChatMessage(
            role: ChatRole.user,
            text: 'It felt strange to feel ashamed while looking at the sky.',
          ),
        ],
      );
      final transport = _ScriptedTransport([
        _text('It felt strange to feel ashamed while looking at the sky.'),
      ]);
      final result = await writerWith(transport).write(english);
      final system =
          ((transport.requests.single['messages'] as List).first
                  as Map)['content']
              as String;
      expect(system, contains("Your material is **only the person's answers"));
      expect(system, isNot(contains('그 사람이 한 답')));
      expect(result.isFallback, isFalse);
    });
  });
}
