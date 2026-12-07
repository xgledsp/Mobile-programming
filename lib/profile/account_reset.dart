import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../me_models.dart';
import '../quest_data.dart';
import '../quiz_session.dart';
import 'profile_store.dart';

// ================================================================
// ACCOUNT DATA RESET (email change)
// 이메일 변경 시 개인 데이터 초기화
// ================================================================
//
// Personal data is stored under names built from the email
// (see [accountStorageIdFor]). When the email changes, the Edit
// profile page asks first, then calls [resetDataAfterEmailChange]:
//
//  1. deletes the data of the OLD email (and anything left under the
//     new one), so the account really starts fresh,
//  2. loads every store again for the new email.
//
// Not touched: the profile itself (name, email, password).
// ================================================================

/// Storage-name prefixes of every account-scoped store.
///
/// ⚠ ADDING A NEW PER-ACCOUNT STORE? Add its prefix here (ending in
/// '_v1_', the same text you put in front of accountStorageId), or its
/// data will NOT be reset when the user changes their email.
/// 새 계정별 저장소를 만들면 반드시 여기에 접두어를 추가하세요.
/// Full checklist: "HOW TO ADD A NEW PER-ACCOUNT STORE" in
/// lib/profile/profile_store.dart.
const List<String> accountDataKeyPrefixes = [
  'me_calendar_events_v1_', // Me calendar plans (EventStore)
  'saved_journeys_v1_', // Farewell -> saved journeys
  'quests_arrival_v1_', // QuestStore
  'quests_return_v1_',
  'quests_settings_v1_',
  'quest_documents_v1_', // QuestDocumentsPage (metadata)
  'quiz_history_v1_', // QuizSession (word quiz review)
  'hodu_chat_sessions_v1_', // ChatHistoryStore (Hodu chats)
  'hodu_current_chat_v1_',
];

/// True when going from [oldEmail] to [newEmail] would move the account
/// to a different storage name (a change in upper/lower case does not).
bool emailChangeResetsData(String oldEmail, String newEmail) =>
    oldEmail.trim().isNotEmpty &&
    accountStorageIdFor(oldEmail) != accountStorageIdFor(newEmail);

/// Deletes all personal data stored for [email].
Future<void> deleteAccountData(String email) async {
  final String id = accountStorageIdFor(email);
  final SharedPreferences prefs = await SharedPreferences.getInstance();
  for (final String prefix in accountDataKeyPrefixes) {
    await prefs.remove('$prefix$id');
  }

  // Files attached in Quest documents live in a folder per account.
  try {
    final Directory appDir = await getApplicationDocumentsDirectory();
    final Directory dir = Directory('${appDir.path}/quest_documents/$id');
    if (await dir.exists()) await dir.delete(recursive: true);
  } catch (error) {
    // No file system here (e.g. web or tests): nothing to delete.
    debugPrint('Quest document files were not deleted: $error');
  }
}

/// Call after the profile was saved with [newEmail].
/// Clears the old account's data and loads fresh data for the new email.
Future<void> resetDataAfterEmailChange({
  required String oldEmail,
  required String newEmail,
}) async {
  await deleteAccountData(oldEmail);
  await deleteAccountData(newEmail);

  await loadAccountData(); // calendar events + saved journeys
  await QuestStore.instance.load();
  await QuizSession.instance.loadFor(newEmail);
}
