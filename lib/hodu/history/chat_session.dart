import '../chat_message.dart';
import '../topic_guard.dart';

// ================================================================
// CHAT SESSION - one conversation with Hodu
// ================================================================
//
// "New Chat" closes the current session (it stays in the history) and
// starts a new one. The History page lists all sessions.
//
//   title     -> the user's first question (shortened)
//   preview   -> Hodu's last answer (first line, shortened)
//   topic     -> what the chat is about, found by the TopicGuard
// ================================================================

class ChatSession {
  final String id;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<ChatMessage> messages;

  const ChatSession({
    required this.id,
    required this.createdAt,
    required this.updatedAt,
    required this.messages,
  });

  /// A new, empty session.
  factory ChatSession.start(DateTime now) => ChatSession(
        id: 'chat_${now.microsecondsSinceEpoch}',
        createdAt: now,
        updatedAt: now,
        messages: const [],
      );

  /// The same session with new messages (e.g. after an answer).
  ChatSession withMessages(List<ChatMessage> newMessages, DateTime now) =>
      ChatSession(
        id: id,
        createdAt: createdAt,
        updatedAt: now,
        messages: List<ChatMessage>.unmodifiable(newMessages),
      );

  /// Only chats where the user asked something are worth keeping;
  /// a chat with just Hodu's greeting is not saved.
  bool get hasUserMessages => messages.any((ChatMessage m) => m.isUser);

  ChatMessage? get _firstQuestion {
    for (final ChatMessage m in messages) {
      if (m.isUser) {
        return m;
      }
    }
    return null;
  }

  ChatMessage? get _lastAnswer {
    for (final ChatMessage m in messages.reversed) {
      if (!m.isUser) {
        return m;
      }
    }
    return null;
  }

  static const int titleLength = 40;
  static const int previewLength = 60;

  String get title {
    final ChatMessage? q = _firstQuestion;
    return q == null ? 'New chat' : shorten(q.text, titleLength);
  }

  /// Hodu's last answer, without the "Hodu:" prefix (the page adds it).
  String get preview {
    final ChatMessage? a = _lastAnswer;
    return a == null ? '' : shorten(a.text.split('\n').first, previewLength);
  }

  /// The quest Hodu's latest linked answer was about, or null.
  String? get questId {
    for (final ChatMessage m in messages.reversed) {
      if (m.questId != null) {
        return m.questId;
      }
    }
    return null;
  }

  /// Main topic of the first question, or null.
  TopicCategory? get topic {
    final ChatMessage? q = _firstQuestion;
    return q == null ? null : const TopicGuard().classify(q.text).mainCategory;
  }

  /// True when [query] appears in any message (case-insensitive).
  bool matches(String query) {
    final String q = query.trim().toLowerCase();
    if (q.isEmpty) {
      return true;
    }
    return messages.any((ChatMessage m) => m.text.toLowerCase().contains(q));
  }

  /// One line, cut at a word boundary with "…" when too long.
  static String shorten(String text, int max) {
    final String oneLine = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (oneLine.length <= max) {
      return oneLine;
    }
    final String cut = oneLine.substring(0, max);
    final int space = cut.lastIndexOf(' ');
    return '${(space > max ~/ 2 ? cut.substring(0, space) : cut).trimRight()}…';
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
        'messages': messages.map((ChatMessage m) => m.toJson()).toList(),
      };

  factory ChatSession.fromJson(Map<String, dynamic> json) {
    final DateTime created =
        DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime(2000);
    return ChatSession(
      id: json['id'] as String? ?? 'chat_${created.microsecondsSinceEpoch}',
      createdAt: created,
      updatedAt:
          DateTime.tryParse(json['updatedAt'] as String? ?? '') ?? created,
      messages: List<ChatMessage>.unmodifiable(
        ((json['messages'] as List<dynamic>?) ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(ChatMessage.fromJson),
      ),
    );
  }
}

/// Bilingual label for a topic, shown under the chat title in History.
String topicLabel(TopicCategory topic, {required bool korean}) {
  const Map<TopicCategory, List<String>> labels = {
    TopicCategory.visa: ['Visa & ARC', '비자 · 외국인등록'],
    TopicCategory.housing: ['Housing', '주거 · 기숙사'],
    TopicCategory.banking: ['Banking', '은행'],
    TopicCategory.phone: ['Phone', '휴대폰'],
    TopicCategory.school: ['School', '학교 생활'],
    TopicCategory.transport: ['Transport', '교통'],
    TopicCategory.health: ['Health', '건강 · 병원'],
    TopicCategory.work: ['Work', '아르바이트'],
    TopicCategory.culture: ['Culture', '문화 · 예절'],
    TopicCategory.language: ['Korean language', '한국어'],
    TopicCategory.emergency: ['Emergency', '긴급 상황'],
    TopicCategory.dailyLife: ['Daily life', '생활'],
    TopicCategory.appHelp: ['Using the app', '앱 사용법'],
  };
  final List<String> pair = labels[topic]!;
  return korean ? pair[1] : pair[0];
}
