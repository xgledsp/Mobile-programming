// ================================================================
// HODU CHAT - MESSAGE MODEL
// ================================================================
//
// One bubble in the Hodu chat. Messages are immutable: when something
// changes (for example a message failed to send) we create a copy with
// copyWith() instead of editing the old object.
// ================================================================

/// Who wrote the message.
enum ChatRole { user, hodu }

/// Delivery state of a message written by the user.
enum MessageStatus { sent, failed }

/// Where Hodu's answer came from. The chat screen uses this to show a
/// small label, e.g. "offline answer" for knowledge-base replies.
enum ReplySource {
  /// Answer found in the local knowledge base bundled with the app.
  knowledgeBase,

  /// Answer written by the online AI model.
  ai,

  /// The topic guard refused an off-topic question.
  guard,

  /// Hodu could not find an answer (generic fallback text).
  fallback,
}

class ChatMessage {
  final String id;
  final ChatRole role;
  final String text;
  final DateTime createdAt;
  final MessageStatus status;

  /// Only set for Hodu's messages.
  final ReplySource? source;

  /// The user's quest this answer is about ("Open quest" button), or null.
  final String? questId;

  const ChatMessage({
    required this.id,
    required this.role,
    required this.text,
    required this.createdAt,
    this.status = MessageStatus.sent,
    this.source,
    this.questId,
  });

  bool get isUser => role == ChatRole.user;
  bool get isFailed => status == MessageStatus.failed;

  ChatMessage copyWith({String? text, MessageStatus? status}) {
    return ChatMessage(
      id: id,
      role: role,
      text: text ?? this.text,
      createdAt: createdAt,
      status: status ?? this.status,
      source: source,
      questId: questId,
    );
  }

  // ---------------------------------------------------------- saving
  // Messages are saved on the phone as JSON (see ChatHistoryStore).
  // Enums are stored by name, so reordering an enum never breaks old data.

  Map<String, dynamic> toJson() => {
        'id': id,
        'role': role.name,
        'text': text,
        'createdAt': createdAt.toIso8601String(),
        'status': status.name,
        if (source != null) 'source': source!.name,
        if (questId != null) 'questId': questId,
      };

  /// Reads a saved message. Unknown values fall back to safe defaults,
  /// so a damaged entry never crashes the app.
  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      id: json['id'] as String? ?? '',
      role: _byName(ChatRole.values, json['role'], ChatRole.hodu),
      text: json['text'] as String? ?? '',
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime(2000),
      status: _byName(MessageStatus.values, json['status'], MessageStatus.sent),
      source: json['source'] == null
          ? null
          : _byName<ReplySource?>(ReplySource.values, json['source'], null),
      questId: json['questId'] is String ? json['questId'] as String : null,
    );
  }

  static T _byName<T>(List<Enum> values, Object? name, T fallback) {
    for (final Enum value in values) {
      if (value.name == name) {
        return value as T;
      }
    }
    return fallback;
  }

  @override
  String toString() => 'ChatMessage(${role.name}, "$text", ${status.name})';
}

/// What a responder gives back for one user question.
class HoduReply {
  final String text;
  final ReplySource source;

  /// The user's quest this answer is about, or null.
  final String? questId;

  const HoduReply(this.text, this.source, {this.questId});
}
