import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'password_hasher.dart';

// ================================================================
// PROFILE STORE - the user's name, email and password (on the phone)
// ================================================================
//
// Saved with shared_preferences under "user_profile_v1", like the
// calendar and the Hodu chat history.
//
// [profile] is a ValueNotifier: Home ("Hi, Sarah!") and Hodu's greeting
// listen to it and update as soon as the profile is saved.
//
// There is no server yet, so this is a local profile. When the team adds
// real accounts, only this class has to change.
// ================================================================

class UserProfile {
  final String name;
  final String email;

  /// Text from PasswordHasher.hash, or null when no password is set yet.
  final String? passwordHash;

  const UserProfile({this.name = '', this.email = '', this.passwordHash});

  static const UserProfile empty = UserProfile();

  bool get hasPassword => passwordHash != null;

  /// First word of the name ("Sarah Chen" -> "Sarah"), or '' when no name.
  String get firstName {
    final List<String> words = name.trim().split(RegExp(r'\s+'));
    return words.first;
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'email': email,
        if (passwordHash != null) 'passwordHash': passwordHash,
      };

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
        name: json['name'] is String ? json['name'] as String : '',
        email: json['email'] is String ? json['email'] as String : '',
        passwordHash: json['passwordHash'] is String ? json['passwordHash'] as String : null,
      );
}

class ProfileStore {
  static const String storageKey = 'user_profile_v1';

  ProfileStore._();

  static final ProfileStore instance = ProfileStore._();

  final ValueNotifier<UserProfile> profile = ValueNotifier<UserProfile>(UserProfile.empty);

  /// Hashing is slow on purpose; tests may use fewer rounds.
  PasswordHasher hasher = PasswordHasher();

  /// Reads the saved profile (call once when the app starts).
  Future<void> load() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? raw = prefs.getString(storageKey);
    if (raw == null) {
      profile.value = UserProfile.empty;
      return;
    }
    try {
      profile.value = UserProfile.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (error) {
      debugPrint('Profile could not be read: $error');
      profile.value = UserProfile.empty;
    }
  }

  /// Checks [password] against the saved one. True when no password is
  /// set yet (nothing to protect).
  bool checkPassword(String password) {
    final String? stored = profile.value.passwordHash;
    return stored == null || PasswordHasher.verify(password, stored);
  }

  /// Saves name and email, and a new password when [newPassword] is
  /// given (otherwise the old password stays).
  Future<void> save({
    required String name,
    required String email,
    String? newPassword,
  }) async {
    final UserProfile updated = UserProfile(
      name: name.trim(),
      email: email.trim(),
      passwordHash: (newPassword == null || newPassword.isEmpty)
          ? profile.value.passwordHash
          : hasher.hash(newPassword),
    );
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(storageKey, jsonEncode(updated.toJson()));
    profile.value = updated;
  }
}
