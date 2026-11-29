import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'chat_session.dart';

// ================================================================
// CHAT HISTORY STORE - keeps Hodu conversations on the phone
// ================================================================
//
// Saved with shared_preferences, like the calendar events on the Me
// page, so the history survives closing the app.
//
//   hodu_chat_sessions_v1  -> JSON list of all sessions
//   hodu_current_chat_v1   -> id of the chat that is open right now
//
// "_v1" in the key: if the format ever changes, a new key can be used
// without breaking old data.
//
// Only the newest [maxSessions] chats are kept, so the storage never
// grows forever.
// ================================================================

class ChatHistoryStore {
  static const String sessionsKey = 'hodu_chat_sessions_v1';
  static const String currentKey = 'hodu_current_chat_v1';
  static const int maxSessions = 50;

  ChatHistoryStore._();

  static final ChatHistoryStore instance = ChatHistoryStore._();

  /// Changes run one after another. Without this, two saves at the same
  /// moment could both read the old list and one would overwrite the other.
  /// The queue only exists while saves are running (null when idle), so
  /// no old, finished work is kept around.
  Future<void>? _queue;

  Future<void> _serial(Future<void> Function() change) {
    final Future<void> next =
        (_queue ?? Future<void>.value()).then((_) => change());
    final Future<void> tracked =
        next.catchError((Object error) => debugPrint('Hodu history: $error'));
    _queue = tracked;
    tracked.whenComplete(() {
      if (identical(_queue, tracked)) {
        _queue = null;
      }
    });
    return next;
  }

  /// All chats with at least one question, newest first.
  Future<List<ChatSession>> loadAll() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? raw = prefs.getString(sessionsKey);
    if (raw == null) {
      return [];
    }
    try {
      final List<ChatSession> sessions = (jsonDecode(raw) as List<dynamic>)
          .whereType<Map<String, dynamic>>()
          .map(ChatSession.fromJson)
          .toList();
      return _sorted(sessions);
    } catch (error) {
      // Damaged data must not crash the chat: start with an empty history.
      debugPrint('Hodu history could not be read: $error');
      return [];
    }
  }

  /// Adds or updates [session]. Chats without a question are not stored.
  Future<void> save(ChatSession session) {
    if (!session.hasUserMessages) {
      return Future<void>.value();
    }
    return _serial(() async {
      final List<ChatSession> sessions = await loadAll()
        ..removeWhere((ChatSession s) => s.id == session.id)
        ..add(session);
      await _write(sessions);
    });
  }

  Future<void> delete(String id) {
    return _serial(() async {
      final List<ChatSession> sessions = await loadAll()
        ..removeWhere((ChatSession s) => s.id == id);
      await _write(sessions);
      if (await currentId() == id) {
        await _setCurrent(null);
      }
    });
  }

  /// Waits until every save started so far is finished (used in tests).
  Future<void> flush() => _queue ?? Future<void>.value();

  Future<ChatSession?> byId(String id) async {
    for (final ChatSession s in await loadAll()) {
      if (s.id == id) {
        return s;
      }
    }
    return null;
  }

  /// The chat that was open last time, so it can be continued.
  Future<String?> currentId() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.getString(currentKey);
  }

  Future<void> setCurrentId(String? id) => _serial(() => _setCurrent(id));

  Future<void> _setCurrent(String? id) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    if (id == null) {
      await prefs.remove(currentKey);
    } else {
      await prefs.setString(currentKey, id);
    }
  }

  Future<void> _write(List<ChatSession> sessions) async {
    final List<ChatSession> kept = _sorted(sessions).take(maxSessions).toList();
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      sessionsKey,
      jsonEncode(kept.map((ChatSession s) => s.toJson()).toList()),
    );
  }

  static List<ChatSession> _sorted(List<ChatSession> sessions) => sessions
    ..sort(
        (ChatSession a, ChatSession b) => b.updatedAt.compareTo(a.updatedAt));
}
