// files if we want to implement this kind of caching later. instead of current one. so we can use a global one :)
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'cache_entry.dart';

class CacheService {
  CacheService._();

  static final CacheService instance = CacheService._();

  /// All cache entries use this prefix.
  /// This prevents collisions with calendar and other saved data.
  static const String _prefix = 'app_cache_v1:';

  Future<SharedPreferences>? _preferencesFuture;

  Future<SharedPreferences> get _preferences =>
      _preferencesFuture ??= SharedPreferences.getInstance();

  /// Converts a feature-specific key into a unique storage key.
  String _storageKey(String key) {
    final String normalized = key.trim();

    if (normalized.isEmpty) {
      throw ArgumentError('Cache key cannot be empty.');
    }

    return '$_prefix$normalized';
  }

  /// Save JSON-compatible data locally.
  ///
  /// Example:
  /// await CacheService.instance.saveJson(
  ///   key: 'campus:announcements',
  ///   data: responseJson,
  ///   ttl: const Duration(hours: 6),
  /// );
  ///
  /// Returns true when saving succeeds.
  Future<bool> saveJson({
    required String key,
    required Object? data,
    required Duration ttl,
  }) async {
    if (ttl <= Duration.zero) {
      debugPrint('Cache: TTL must be greater than zero.');
      return false;
    }

    try {
      final DateTime now = DateTime.now().toUtc();

      final CacheEntry entry = CacheEntry(
        data: data,
        cachedAt: now,
        expiresAt: now.add(ttl),
      );

      final String encoded = jsonEncode(entry.toJson());

      final SharedPreferences prefs = await _preferences;

      return await prefs.setString(
        _storageKey(key),
        encoded,
      );
    } catch (error) {
      debugPrint('Cache save failed for "$key": $error');
      return false;
    }
  }

  /// Retrieve locally cached JSON data.
  ///
  /// allowExpired:
  /// true  = Return old data too, with isExpired set to true.
  /// false = Return only data that has not expired.
  ///
  /// Expired entries are not automatically deleted.
  Future<CacheEntry?> readJson({
    required String key,
    bool allowExpired = true,
  }) async {
    try {
      final SharedPreferences prefs = await _preferences;

      final String? encoded = prefs.getString(
        _storageKey(key),
      );

      if (encoded == null) {
        return null;
      }

      final Object? decoded = jsonDecode(encoded);

      if (decoded is! Map<String, dynamic>) {
        throw const FormatException(
          'Invalid cached JSON structure.',
        );
      }

      final CacheEntry entry = CacheEntry.fromJson(decoded);

      if (entry.isExpired && !allowExpired) {
        return null;
      }

      return entry;
    } catch (error) {
      debugPrint('Cache read failed for "$key": $error');

      // Remove corrupted cache data without affecting
      // other application storage.
      try {
        final SharedPreferences prefs = await _preferences;
        await prefs.remove(_storageKey(key));
      } catch (_) {
        // A cache failure must not crash the application.
      }

      return null;
    }
  }

  /// Delete one specific cache entry.
  Future<bool> remove(String key) async {
    try {
      final SharedPreferences prefs = await _preferences;

      return await prefs.remove(_storageKey(key));
    } catch (error) {
      debugPrint('Cache removal failed for "$key": $error');
      return false;
    }
  }

  /// Delete all entries belonging to this cache service.
  ///
  /// Calendar events and other SharedPreferences data
  /// are not affected.
  Future<int> clear() async {
    try {
      final SharedPreferences prefs = await _preferences;

      final List<String> keys = prefs
          .getKeys()
          .where((key) => key.startsWith(_prefix))
          .toList();

      int removed = 0;

      for (final String key in keys) {
        if (await prefs.remove(key)) {
          removed++;
        }
      }

      return removed;
    } catch (error) {
      debugPrint('Cache clear failed: $error');
      return 0;
    }
  }

  /// Remove expired entries.
  ///
  /// retainExpiredFor:
  /// How long expired entries should be kept before deletion.
  ///
  /// Default: delete all expired entries.
  ///
  /// Example:
  /// retainExpiredFor: const Duration(days: 7)
  /// keeps expired data for another seven days.
  Future<int> removeExpired({
    Duration retainExpiredFor = Duration.zero,
  }) async {
    if (retainExpiredFor.isNegative) {
      return 0;
    }

    try {
      final SharedPreferences prefs = await _preferences;

      final List<String> keys = prefs
          .getKeys()
          .where((key) => key.startsWith(_prefix))
          .toList();

      final DateTime now = DateTime.now().toUtc();

      int removed = 0;

      for (final String key in keys) {
        try {
          final String? encoded = prefs.getString(key);

          if (encoded == null) {
            continue;
          }

          final Object? decoded = jsonDecode(encoded);

          if (decoded is! Map<String, dynamic>) {
            if (await prefs.remove(key)) {
              removed++;
            }
            continue;
          }

          final CacheEntry entry = CacheEntry.fromJson(decoded);

          final bool shouldRemove =
              entry.isExpired &&
                  now.difference(entry.expiresAt) >= retainExpiredFor;

          if (shouldRemove) {
            if (await prefs.remove(key)) {
              removed++;
            }
          }
        } catch (_) {
          // Corrupted entries should not remain indefinitely.
          if (await prefs.remove(key)) {
            removed++;
          }
        }
      }

      return removed;
    } catch (error) {
      debugPrint('Expired cache cleanup failed: $error');
      return 0;
    }
  }
}
