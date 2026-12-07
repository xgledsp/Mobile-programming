import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'profile/profile_store.dart';
import 'word_data.dart';

/// Word quiz results shared between the quiz screen, review screen and Me tab.
/// Results are saved on the device per account, so they are still
/// there after the app is restarted and the user logs in again.
/// The storage name uses [accountStorageIdFor] like the other stores:
/// 'quiz_history_v1_61_62_40_63' (old versions used the plain email).
class QuizSession extends ChangeNotifier {
  QuizSession._();

  static final QuizSession instance = QuizSession._();

  static const String _keyPrefix = 'quiz_history_v1_';

  String? _email;

  /// Finished words in the order they were played (oldest first).
  final List<ReviewEntry> history = [];

  String _key(String email) => '$_keyPrefix${accountStorageIdFor(email)}';

  /// Old storage name (plain email), moved once to the new name in [loadFor].
  String _legacyKey(String email) => '$_keyPrefix$email';

  /// Call right after login / signup. Loads this account's saved results.
  Future<void> loadFor(String email) async {
    _email = email.trim().toLowerCase();
    history.clear();

    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final String key = _key(_email!);
      final String legacy = _legacyKey(_email!);
      if (legacy != key && prefs.containsKey(legacy)) {
        final String? old = prefs.getString(legacy);
        if (!prefs.containsKey(key) && old != null) {
          await prefs.setString(key, old);
        }
        await prefs.remove(legacy);
      }
      final String? raw = prefs.getString(key);

      if (raw != null) {
        final List<dynamic> list = jsonDecode(raw) as List<dynamic>;
        for (final dynamic item in list) {
          if (item is! Map<String, dynamic>) continue;
          final Object? hangul = item['word'];
          final Object? solved = item['solved'];
          if (hangul is! String || solved is! bool) continue;

          final Iterable<QuizWord> matches =
              quizWords.where((QuizWord w) => w.hangul == hangul);
          if (matches.isEmpty) continue;

          history.add(ReviewEntry(word: matches.first, solved: solved));
        }
      }
    } catch (error) {
      debugPrint('Quiz history could not be loaded: $error');
      history.clear();
    }

    notifyListeners();
  }

  /// Adds a finished word, tells listeners, and saves it on the device.
  void addResult(ReviewEntry entry) {
    history.add(entry);
    notifyListeners();
    _save();
  }

  Future<void> _save() async {
    final String? email = _email;
    if (email == null) return;

    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final String json = jsonEncode(
        history
            .map((ReviewEntry e) =>
                {'word': e.word.hangul, 'solved': e.solved})
            .toList(),
      );
      await prefs.setString(_key(email), json);
    } catch (error) {
      debugPrint('Quiz history could not be saved: $error');
    }
  }
}