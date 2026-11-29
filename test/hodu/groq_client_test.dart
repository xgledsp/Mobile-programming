import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mobile_programming/hodu/ai_client.dart';
import 'package:mobile_programming/hodu/ai_client_factory.dart';
import 'package:mobile_programming/hodu/groq_client.dart';
import 'package:mobile_programming/hodu/hodu_config.dart';

const HoduConfig _config = HoduConfig(provider: AiProvider.groq, apiKey: 'gsk_test');

http.Response _json(Object body, [int status = 200]) => http.Response.bytes(
      utf8.encode(jsonEncode(body)),
      status,
      headers: {'content-type': 'application/json'},
    );

Map<String, dynamic> _answer(String? content, {String finish = 'stop'}) => {
      'id': 'chatcmpl-1',
      'object': 'chat.completion',
      'model': 'llama-3.3-70b-versatile',
      'choices': [
        {
          'index': 0,
          'message': {'role': 'assistant', 'content': content},
          'finish_reason': finish,
        },
      ],
      'usage': {'prompt_tokens': 10, 'completion_tokens': 5, 'total_tokens': 15},
    };

Future<String> _ask(http.Client mock,
    {HoduConfig config = _config, List<AiMessage>? messages}) {
  return GroqClient(config: config, httpClient: mock).createReply(
    system: 'You are Hodu.',
    messages: messages ?? const [AiMessage.user('How do I get an ARC?')],
  );
}

Matcher _throwsKind(AiErrorKind kind) =>
    throwsA(isA<AiException>().having((AiException e) => e.kind, 'kind', kind));

void main() {
  group('request', () {
    late http.Request sent;

    Future<Map<String, dynamic>> send({HoduConfig config = _config, List<AiMessage>? messages}) async {
      final MockClient mock = MockClient((http.Request request) async {
        sent = request;
        return _json(_answer('ok'));
      });
      await _ask(mock, config: config, messages: messages);
      return jsonDecode(sent.body) as Map<String, dynamic>;
    }

    test('goes to the chat completions endpoint with a Bearer key', () async {
      await send();
      expect(sent.method, 'POST');
      expect(sent.url.toString(), 'https://api.groq.com/openai/v1/chat/completions');
      expect(sent.headers['authorization'], 'Bearer gsk_test');
      expect(sent.url.toString(), isNot(contains('gsk_test')));
    });

    test('system prompt is the first message, then the conversation', () async {
      final Map<String, dynamic> body = await send(messages: const [
        AiMessage.user('q1'),
        AiMessage.assistant('a1'),
        AiMessage.user('q2'),
      ]);
      expect(body['model'], 'openai/gpt-oss-120b');
      expect(body['messages'], [
        {'role': 'system', 'content': 'You are Hodu.'},
        {'role': 'user', 'content': 'q1'},
        {'role': 'assistant', 'content': 'a1'},
        {'role': 'user', 'content': 'q2'},
      ]);
      expect(body['max_completion_tokens'], greaterThan(0));
      expect(body.containsKey('max_tokens'), isFalse, reason: 'deprecated by Groq');
    });

    test('normal models get no reasoning options', () async {
      final Map<String, dynamic> body = await send(
        config: const HoduConfig(provider: AiProvider.groq, apiKey: 'k', model: 'qwen/qwen3.8-27b'),
      );
      expect(body.containsKey('reasoning_effort'), isFalse);
    });

    test('gpt-oss reasoning models get low effort and hidden reasoning', () async {
      final Map<String, dynamic> body = await send(
        config: const HoduConfig(provider: AiProvider.groq, apiKey: 'k', model: 'openai/gpt-oss-120b'),
      );
      expect(body['reasoning_effort'], 'low');
      expect(body['include_reasoning'], isFalse);
    });

    test('with a proxy URL no key is sent from the app', () async {
      await send(config: const HoduConfig(provider: AiProvider.groq, apiUrl: 'https://proxy.example.dev/groq'));
      expect(sent.url.host, 'proxy.example.dev');
      expect(sent.headers.containsKey('authorization'), isFalse);
    });
  });

  group('response', () {
    test('returns the message content', () async {
      expect(await _ask(MockClient((_) async => _json(_answer('Go to immigration.')))),
          'Go to immigration.');
    });

    test('Korean text is decoded correctly', () async {
      expect(await _ask(MockClient((_) async => _json(_answer('출입국사무소에 가세요.')))),
          '출입국사무소에 가세요.');
    });

    test('<think> blocks are removed', () async {
      final MockClient mock = MockClient(
          (_) async => _json(_answer('<think>The user asks about ARC...</think>\nBring your passport.')));
      expect(await _ask(mock), 'Bring your passport.');
    });

    test('a cut answer (length) still returns its text', () async {
      expect(await _ask(MockClient((_) async => _json(_answer('Bring your', finish: 'length')))),
          'Bring your');
    });

    test('empty answer from the content filter -> refusal', () async {
      await expectLater(
        _ask(MockClient((_) async => _json(_answer(null, finish: 'content_filter')))),
        _throwsKind(AiErrorKind.refusal),
      );
    });

    test('no choices -> bad response', () async {
      await expectLater(_ask(MockClient((_) async => _json({'choices': []}))),
          _throwsKind(AiErrorKind.badResponse));
    });
  });

  group('errors', () {
    Map<String, dynamic> apiError(String message, String type) => {
          'error': {'message': message, 'type': type, 'code': type},
        };

    test('wrong key (401) -> auth, not temporary', () async {
      await expectLater(
        _ask(MockClient((_) async => _json(apiError('Invalid API Key', 'invalid_api_key'), 401))),
        throwsA(isA<AiException>()
            .having((AiException e) => e.kind, 'kind', AiErrorKind.auth)
            .having((AiException e) => e.isTemporary, 'temporary', isFalse)
            .having((AiException e) => e.message, 'message', contains('Invalid API Key'))),
      );
    });

    test('free tier limit (429) -> rate limit', () async {
      await expectLater(
        _ask(MockClient((_) async => _json(apiError('Rate limit reached', 'rate_limit_exceeded'), 429))),
        _throwsKind(AiErrorKind.rateLimit),
      );
    });

    test('wrong model name (404 with JSON) -> bad request', () async {
      await expectLater(
        _ask(MockClient((_) async => _json(apiError('The model does not exist', 'model_not_found'), 404))),
        _throwsKind(AiErrorKind.badRequest),
      );
    });

    test('empty 503 -> server (retried)', () async {
      await expectLater(_ask(MockClient((_) async => http.Response('', 503))),
          _throwsKind(AiErrorKind.server));
    });

    test('no internet -> network', () async {
      await expectLater(
        _ask(MockClient((_) async => throw const SocketException('Failed host lookup'))),
        _throwsKind(AiErrorKind.network),
      );
    });
  });

  group('settings', () {
    test('"groq" selects the Groq provider and its default models', () {
      final HoduConfig c = HoduConfig.fromValues(provider: 'Groq', apiKey: 'k');
      expect(c.provider, AiProvider.groq);
      expect(c.model, 'openai/gpt-oss-120b');
      expect(c.backupModel, 'openai/gpt-oss-20b');
    });

    test('factory creates a GroqClient', () {
      expect(createSingleClient(_config), isA<GroqClient>());
    });

    test('each provider uses its own key line', () {
      const Map<AiProvider, String> keys = {
        AiProvider.groq: 'gsk_1',
        AiProvider.gemini: 'gem_1',
        AiProvider.claude: '',
      };
      expect(HoduConfig.pickKey(AiProvider.groq, providerKeys: keys), 'gsk_1');
      expect(HoduConfig.pickKey(AiProvider.gemini, providerKeys: keys), 'gem_1');
    });

    test('the old single HODU_API_KEY is used when the own line is empty', () {
      expect(
        HoduConfig.pickKey(AiProvider.claude,
            providerKeys: const {AiProvider.claude: ' '}, fallbackKey: 'old'),
        'old',
      );
    });
  });
}
