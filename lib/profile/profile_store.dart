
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

class ProfileStore {
  static const String storageKey = 'user_profile_v1';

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
