
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'password_hasher.dart';

// ================================================================
// PROFILE STORE
// ================================================================
//
// One local prototype account per device.
//
// Stores:
// - Name
// - Email
// - Password hash (never the plain password)
//
// Used by:
// - Signup
// - Login
// - Me / Profile
//
// All three use the same saved profile.
// ================================================================

class UserProfile {
  final String name;
  final String email;
  final String? passwordHash;

  const UserProfile({
    this.name = '',
    this.email = '',
    this.passwordHash,
  });

  static const UserProfile empty = UserProfile();

  bool get hasPassword => passwordHash != null;

  bool get hasAccount =>
      email.trim().isNotEmpty && hasPassword;

  String get firstName {
    final List<String> words = name.trim().split(RegExp(r'\s+'));
    return words.first;
  }

  Map<String, dynamic> toJson() => {
    'name': name,
    'email': email,
    if (passwordHash != null)
      'passwordHash': passwordHash,
  };

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      name: json['name'] is String
          ? json['name'] as String
          : '',
      email: json['email'] is String
          ? json['email'] as String
          : '',
      passwordHash: json['passwordHash'] is String
          ? json['passwordHash'] as String
          : null,
    );
  }
}

// ================================================================
// ACCOUNT STORAGE ID  —  계정별 저장소 만드는 법 (READ THIS FIRST)
// ================================================================
//
// Every account-scoped store builds its storage name with this function:
//   'quests_arrival_v1_' + accountStorageIdFor(email)
//
// The email is lowercased and each character becomes its hex code,
// joined with '_' ("ab@c" -> "61_62_40_63"), so the name is always safe
// as a SharedPreferences key or a folder name. No email -> 'local_guest'.
//
// ----------------------------------------------------------------
// HOW TO ADD A NEW PER-ACCOUNT STORE (for teammates and their AI tools)
// 새 페이지에서 "유저마다 따로" 저장하는 데이터를 만들 때 이 순서대로 하세요.
// ----------------------------------------------------------------
//
//  1. Name: '<feature>_v1_' + ProfileStore.instance.accountStorageId
//       final String key = 'my_feature_v1_${ProfileStore.instance.accountStorageId}';
//     - Always end the prefix with '_v1_' (the version + the separator).
//     - NEVER put the raw email in a key, and NEVER write your own email
//       -> id conversion. Use accountStorageIdFor / accountStorageId only,
//       so every store agrees on the same id.
//     - A folder on disk works the same way: '.../my_feature/<id>'.
//
//  2. Build the key when you read/write, not once in a `static final`.
//     The signed-in account can change while the app is running (login,
//     signup, email change), so a key saved in a field would point at the
//     previous account.
//
//  3. Load again when the account changes.
//     - App start: main.dart calls loadAccountData() after
//       ProfileStore.instance.load().
//     - Login / signup: login_page.dart and signup_page.dart call
//       loadAccountData() (and QuizSession.loadFor).
//     If your store keeps data in memory, add its load() to
//     loadAccountData() in me_models.dart, or load lazily per account
//     like QuestStore._ensureLoaded() does.
//
//  4. Register the prefix in accountDataKeyPrefixes
//     (lib/profile/account_reset.dart). Changing the email deletes every
//     key listed there; a prefix missing from that list keeps the old
//     account's data around after the user agreed to reset it.
//     Also add the new data to the dialog text in profile_page.dart
//     (_confirmEmailChange) so the user knows it will be reset.
//     If your store keeps data in memory, reload it in
//     resetDataAfterEmailChange() too.
//
//  5. Data saved by an older version under a shared name (no account
//     part)? Move it once to the signed-in account and remove the old key.
//     Examples: EventStore.load (me_models.dart),
//     ChatHistoryStore._prefs (hodu/history/chat_history_store.dart),
//     QuizSession.loadFor (quiz_session.dart).
//
// Existing stores to copy from: EventStore / saved journeys
// (me_models.dart), QuestStore (quest_data.dart), QuestDocumentsPage,
// QuizSession, ChatHistoryStore.
//
// Note: this is local, on-device storage split per account. It is not a
// security boundary and does not sync between phones.
// ================================================================

String accountStorageIdFor(String email) {
  final String e = email.trim().toLowerCase();
  if (e.isEmpty) return 'local_guest';
  return e.codeUnits.map((int c) => c.toRadixString(16)).join('_');
}

class ProfileStore {
  static const String storageKey = 'user_profile_v1';

  /// Storage id of the account that is signed in now.
  String get accountStorageId => accountStorageIdFor(profile.value.email);

  ProfileStore._();

  static final ProfileStore instance = ProfileStore._();

  final ValueNotifier<UserProfile> profile =
  ValueNotifier<UserProfile>(UserProfile.empty);

  PasswordHasher hasher = PasswordHasher();

  // --------------------------------------------------------------
  // LOAD SAVED ACCOUNT
  // --------------------------------------------------------------

  Future<void> load() async {
    try {
      final SharedPreferences prefs =
      await SharedPreferences.getInstance();

      final String? raw = prefs.getString(storageKey);

      if (raw == null) {
        profile.value = UserProfile.empty;
        return;
      }

      final Object? decoded = jsonDecode(raw);

      if (decoded is! Map<String, dynamic>) {
        throw const FormatException(
          'Invalid saved profile structure.',
        );
      }

      profile.value = UserProfile.fromJson(decoded);
    } catch (error) {
      debugPrint('Profile could not be loaded: $error');
      profile.value = UserProfile.empty;
    }
  }

  // --------------------------------------------------------------
  // ACCOUNT STATUS
  // --------------------------------------------------------------

  bool get hasAccount => profile.value.hasAccount;

  // --------------------------------------------------------------
  // LOGIN AUTHENTICATION
  // --------------------------------------------------------------

  /// Strict login verification.
  ///
  /// Unlike checkPassword(), this never accepts an empty account
  /// or an account without a saved password.
  bool authenticate({
    required String email,
    required String password,
  }) {
    final UserProfile saved = profile.value;

    if (!saved.hasAccount) {
      return false;
    }

    final bool emailMatches =
        saved.email.trim().toLowerCase() ==
            email.trim().toLowerCase();

    if (!emailMatches) {
      return false;
    }

    return PasswordHasher.verify(
      password,
      saved.passwordHash!,
    );
  }

  // --------------------------------------------------------------
  // CREATE ACCOUNT
  // --------------------------------------------------------------

  /// Creates the local account.
  ///
  /// Returns false if an account with a password already exists.
  Future<bool> createAccount({
    required String name,
    required String email,
    required String password,
  }) async {
    if (hasAccount) {
      return false;
    }

    await save(
      name: name.trim(),
      email: email.trim().toLowerCase(),
      newPassword: password,
    );

    return true;
  }

  // --------------------------------------------------------------
  // PROFILE PASSWORD CHECK
  // --------------------------------------------------------------

  /// Used by the existing Edit Profile page.
  ///
  /// Kept separate from authenticate() because an initial profile
  /// may not have a password yet.
  bool checkPassword(String password) {
    final String? stored = profile.value.passwordHash;

    return stored == null ||
        PasswordHasher.verify(password, stored);
  }

  // --------------------------------------------------------------
  // SAVE PROFILE
  // --------------------------------------------------------------

  /// Saves name and email.
  ///
  /// If newPassword is provided, generates a new password hash.
  /// Otherwise, preserves the existing password hash.
  Future<void> save({
    required String name,
    required String email,
    String? newPassword,
  }) async {
    final UserProfile updated = UserProfile(
      name: name.trim(),
      email: email.trim(),
      passwordHash:
      (newPassword == null || newPassword.isEmpty)
          ? profile.value.passwordHash
          : hasher.hash(newPassword),
    );

    final SharedPreferences prefs =
    await SharedPreferences.getInstance();

    final bool saved = await prefs.setString(
      storageKey,
      jsonEncode(updated.toJson()),
    );

    if (!saved) {
      throw StateError('Could not save the user profile.');
    }

    // Update the application only after storage succeeds.
    profile.value = updated;
  }
}
