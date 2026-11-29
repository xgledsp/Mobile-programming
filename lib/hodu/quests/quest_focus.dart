import 'package:flutter/foundation.dart';

// ================================================================
// QUEST FOCUS - "please show quest X"
// ================================================================
//
// When the user taps "Open quest" in the Hodu chat:
//
//   QuestFocus.instance.open('dorm')
//     -> MainScaffold switches to the Quests tab
//     -> QuestsPage shows the right list (Arrival / Return), scrolls to
//        the quest and highlights it for a moment
//
// A small shared notifier, so the chat does not need to know how the
// main screen or the Quests tab are built.
// ================================================================

class QuestFocus extends ChangeNotifier {
  QuestFocus._();

  static final QuestFocus instance = QuestFocus._();

  String? _questId;

  /// The quest that should be shown, or null.
  String? get questId => _questId;

  void open(String questId) {
    _questId = questId;
    notifyListeners();
  }

  /// Called by the Quests tab after it has shown the quest.
  void handled() {
    _questId = null;
  }
}
