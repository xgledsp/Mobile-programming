import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import 'ai_client.dart';
import 'hodu_config.dart';

// ================================================================
// GROQ CLIENT - talks to the Groq API (free tier, very fast)
// ================================================================
//
// Groq uses the common "OpenAI-style" chat format:
//
//   POST https://api.groq.com/openai/v1/chat/completions
//   header: Authorization: Bearer <key>
//   body:   {
//             model,
//             messages: [ {role: "system" | "user" | "assistant", content} ],
//             max_completion_tokens, temperature
//           }
//
// The answer is in choices[0].message.content.
//
// Some models "think" before answering. If such thinking comes back
// inside the text as <think>...</think>, we remove it so the user only
// sees the answer.
// ================================================================

class GroqClient implements AiClient {
  static const String officialUrl = 'https://api.groq.com/openai/v1/chat/completions';

  final HoduConfig config;
  final http.Client _http;
  final Duration timeout;
  final int maxCompletionTokens;

  GroqClient({
    required this.config,
    http.Client? httpClient,
    this.timeout = const Duration(seconds: 25),
    this.maxCompletionTokens = 2048,
  }) : _http = httpClient ?? http.Client();

  Uri get endpoint => Uri.parse(config.usesProxy ? config.apiUrl : officialUrl);

  @override
  Future<String> createReply({
    required String system,
    required List<AiMessage> messages,
  }) async {
    checkConversation(messages);

    final http.Response response;
    try {
      response = await _http
          .post(
            endpoint,
            headers: {
              'content-type': 'application/json',
              // With a proxy the key is added on the server, not here.
              if (config.apiKey.isNotEmpty) 'authorization': 'Bearer ${config.apiKey}',
            },
            body: jsonEncode(buildBody(system, messages)),
          )
          .timeout(timeout);
    } on TimeoutException {
      throw const AiException(AiErrorKind.timeout, 'The AI took too long to answer.');
    } on SocketException catch (e) {
      throw AiException(AiErrorKind.network, 'No connection: ${e.message}');
    } on IOException catch (e) {
      // Other network failures (e.g. TLS / handshake), same as in Gemini.
      throw AiException(AiErrorKind.network, 'Network problem: $e');
    } on http.ClientException catch (e) {
      throw AiException(AiErrorKind.network, 'Connection problem: ${e.message}');
    }

    if (response.statusCode != 200) {
      throw _errorFromResponse(response);
    }
    return _parseText(response);
  }

  @override
  void close() => _http.close();

  // ---------------------------------------------------------- request

  Map<String, dynamic> buildBody(String system, List<AiMessage> messages) {
    return {
      'model': config.model,
      'messages': [
        {'role': 'system', 'content': system},
        for (final AiMessage m in messages) {'role': m.role, 'content': m.text},
      ],
      'max_completion_tokens': maxCompletionTokens,
      // A bit lower than the default 1.0: friendly but not random.
      'temperature': 0.6,
      // gpt-oss models reason before answering: keep it short for chat
      // and do not send the reasoning text back.
      if (_isReasoningModel) 'reasoning_effort': 'low',
      if (_isReasoningModel) 'include_reasoning': false,
    };
  }

  bool get _isReasoningModel => config.model.startsWith('openai/gpt-oss');

  // ---------------------------------------------------------- response

  static final RegExp _thinkBlock = RegExp(r'<think>[\s\S]*?</think>', caseSensitive: false);

  String _parseText(http.Response response) {
    final Map<String, dynamic> json;
    try {
      json = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    } catch (_) {
      throw const AiException(AiErrorKind.badResponse, 'The AI response was not valid JSON.');
    }

    final Object? choices = json['choices'];
    if (choices is! List || choices.isEmpty) {
      throw const AiException(AiErrorKind.badResponse, 'The AI response had no answer.');
    }
    final Map<String, dynamic> first = choices.first as Map<String, dynamic>;
    final Object? message = first['message'];
    final Object? content = message is Map<String, dynamic> ? message['content'] : null;

    final String text =
        (content is String ? content : '').replaceAll(_thinkBlock, '').trim();

    if (text.isEmpty) {
      final String reason = (first['finish_reason'] as String?) ?? 'unknown';
      if (reason == 'content_filter') {
        throw const AiException(AiErrorKind.refusal, 'Answer blocked by the content filter.');
      }
      throw AiException(AiErrorKind.badResponse, 'The AI answer was empty ($reason).');
    }
    // finish_reason "length" still gives useful (cut) text, so we keep it.
    return text;
  }

  AiException _errorFromResponse(http.Response response) {
    final int code = response.statusCode;
    final String? detail = _errorMessage(response);
    if (detail == null) {
      // No JSON message: a busy front-end server, worth trying again.
      return AiException(
        code >= 500 || code == 404 ? AiErrorKind.server : AiException.kindForStatus(code),
        'Groq error: empty HTTP $code',
        statusCode: code,
      );
    }
    return AiException(AiException.kindForStatus(code), 'Groq error: $detail', statusCode: code);
  }

  /// OpenAI-style errors look like {"error":{"message":..,"type":..,"code":..}}.
  String? _errorMessage(http.Response response) {
    try {
      final Map<String, dynamic> json =
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      final Object? error = json['error'];
      if (error is Map<String, dynamic> && error['message'] is String) {
        return error['message'] as String;
      }
    } catch (_) {
      // Not JSON - fall through.
    }
    return null;
  }
}
