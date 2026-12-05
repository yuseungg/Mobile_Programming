// 주인: D — S06 초안을 모델에게 쓰게 하는 구현
//
// 요약(openrouter_summary_writer.dart)과 같은 모양이다. 다른 점은 둘.
//
//  1. **시 원문을 읽지 않는다.** 초안의 재료는 사용자가 한 말뿐이다
//     (draft_prompt.dart). 그래서 ReadingSource가 필요 없다.
//  2. **사용자가 한 말이 없으면 모델을 부르지 않는다.** 이을 것이 없다.
//
// 초안 때문에 저장이 막히면 안 되므로 예외를 던지지 않는다.
// 키 없음 · 호출 실패 · 검사 탈락은 모두 FakeDraftWriter(사용자 말을 그대로
// 이어 붙이기 — 기획서의 MVP 동작)로 넘긴다.

import 'package:flutter/foundation.dart';

import '../agent/openrouter_client.dart';
import '../data/models/settings.dart';
import '../data/repositories.dart';
import 'draft_guard.dart';
import 'draft_prompt.dart';
import 'draft_writer.dart';
import 'fake_draft_writer.dart';
import 'openrouter_comparison_writer.dart';

class OpenRouterDraftWriter implements DraftWriter {
  OpenRouterDraftWriter({
    required this.client,
    required this.model,
    required this.fallback,
    this.tone = Tone.plain,
    this.onModelCall,
  });

  /// 검사에 걸렸을 때 다시 쓰게 하는 횟수. 사람이 S06에서 기다리는 자리다.
  static const maxRewrites = 1;

  final OpenRouterClient client;
  final String model; // 비교 모델 — 설정에 초안 모델 칸이 따로 없다
  final Tone tone;

  /// 모델이 못 썼을 때 대신 채우는 쪽 (사용자 말을 그대로 잇기)
  final DraftWriter fallback;

  /// 모델을 한 번 부를 때마다. 설정 화면의 이번 달 사용량(비교).
  final Future<void> Function()? onModelCall;

  @override
  Future<DraftText> write(DraftRequest request) async {
    if (request.myWords.isEmpty) {
      return _giveUp(request, '사용자가 한 말이 없다');
    }

    try {
      final messages = buildDraftMessages(request: request, tone: tone);
      var text = '';
      var violations = const <DraftViolation>[];

      for (var attempt = 0; attempt <= maxRewrites; attempt++) {
        if (attempt > 0) {
          messages.addAll([
            if (text.isNotEmpty) {'role': 'assistant', 'content': text},
            {
              'role': 'user',
              'content': draftRewriteInstruction(violations, request),
            },
          ]);
        }
        _countModelCall();
        final completion = await client.complete(
          model: model,
          messages: messages,
          toolChoice: 'none',
        );
        final failure = completion.failure;
        if (failure != null) return await _giveUp(request, '$failure');

        text = DraftGuard.clean(completion.content ?? '');
        violations = DraftGuard.check(text, request);
        if (violations.isEmpty) return DraftText(text);
      }

      final reasons = violations
          .map((violation) => draftViolationReason(violation, english: false))
          .join(', ');
      return await _giveUp(request, '검사 — $reasons');
    } catch (error) {
      return _giveUp(request, '$error');
    }
  }

  Future<DraftText> _giveUp(DraftRequest request, String reason) {
    debugPrint('[draft] 사용자 말을 그대로 이음 (${request.poemId}): $reason');
    return fallback.write(request);
  }

  void _countModelCall() {
    final count = onModelCall;
    if (count == null) return;
    count().catchError((Object error) {
      debugPrint('[draft] 호출 횟수를 세지 못함: $error');
    });
  }
}

/// 키가 있고 이 플랫폼에서 보낼 수 있으면 모델이 다듬고, 아니면 [fallback]이
/// 사용자 말을 그대로 잇는다. 설정을 읽지 못해도 [fallback]으로 간다.
Future<DraftWriter> createDraftWriter({
  DraftWriter fallback = const FakeDraftWriter(),
}) async {
  final client = OpenRouterClient();
  if (!client.isAvailable) return fallback;
  try {
    final settings = await Repositories.settings.load();
    return OpenRouterDraftWriter(
      client: client,
      model: comparisonModelOverride.isEmpty
          ? settings.comparisonModel
          : comparisonModelOverride,
      tone: settings.tone,
      fallback: fallback,
      onModelCall: Repositories.settings.countComparisonCall,
    );
  } catch (error) {
    debugPrint('[draft] 설정을 읽지 못해 사용자 말을 그대로 잇는다: $error');
    return fallback;
  }
}
