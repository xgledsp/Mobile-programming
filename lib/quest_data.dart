// lib/quest_data.dart
//
// QUEST DATA AND LOCAL PERSISTENCE
//
// Collaborator notes:
// - QuestsPage calls loadQuests/saveQuests.
// - QuestsPage calls loadReturnQuests/saveReturnQuests.
// - TripSettingsSheet uses loadSettings/saveSettings.
// - Hodu uses Quest.id to focus a specific quest.
// - Account-specific keys prevent local profiles from sharing quest data.
// - Existing preference keys are retained for compatibility.
//
// This is device-local persistence, not cloud synchronization.

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_theme.dart';
import 'profile/profile_store.dart';

const List<String> returnPhases = [
  'anytime',
  'lastWeek',
  'returnDay',
];

/// Follows the app language: "Anytime · 언제든" / "언제든".
Map<String, String> get phaseTitles => {
      'anytime': bi('Anytime', '언제든'),
      'lastWeek': bi('Last week', '마지막 주'),
      'returnDay': bi('Return day', '귀국 당일'),
    };

class Quest {
  final String id;
  final String title;
  final String titleKo;
  bool done;

  /// Main line to show: Korean title in Korean mode (if there is one).
  String get displayTitle =>
      isKoreanMode && titleKo.trim().isNotEmpty ? titleKo : title;

  /// Second, smaller line: the Korean title in English mode.
  /// Null in Korean mode (displayTitle already shows it) or when empty.
  String? get displaySubtitle =>
      isKoreanMode || titleKo.trim().isEmpty ? null : titleKo;
  final String iconKey;
  final String phase;

  Quest({
    required this.id,
    required this.title,
    required this.titleKo,
    this.done = false,
    this.iconKey = 'flag',
    this.phase = 'anytime',
  });

  Quest copyWith({
    String? id,
    String? title,
    String? titleKo,
    bool? done,
    String? iconKey,
    String? phase,
  }) {
    return Quest(
      id: id ?? this.id,
      title: title ?? this.title,
      titleKo: titleKo ?? this.titleKo,
      done: done ?? this.done,
      iconKey: iconKey ?? this.iconKey,
      phase: phase ?? this.phase,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'titleKo': titleKo,
    'done': done,
    'iconKey': iconKey,
    'phase': phase,
  };

  factory Quest.fromJson(Map<String, dynamic> json) {
    return Quest(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      titleKo: json['titleKo'] as String? ?? '',
      done: json['done'] as bool? ?? false,
      iconKey: json['iconKey'] as String? ?? 'flag',
      phase: json['phase'] as String? ?? 'anytime',
    );
  }
}

class TripSettings {
  DateTime? arrivalDate;
  DateTime? departureDate;

  bool hideCompleted;
  bool hideRecommendations;
  bool hideReturnRecommendations;

  TripSettings({
    this.arrivalDate,
    this.departureDate,
    this.hideCompleted = false,
    this.hideRecommendations = false,
    this.hideReturnRecommendations = false,
  });

  Map<String, dynamic> toJson() => {
    'arrivalDate': arrivalDate?.toIso8601String(),
    'departureDate': departureDate?.toIso8601String(),
    'hideCompleted': hideCompleted,
    'hideRecommendations': hideRecommendations,
    'hideReturnRecommendations': hideReturnRecommendations,
  };

  factory TripSettings.fromJson(Map<String, dynamic> json) {
    return TripSettings(
      arrivalDate: DateTime.tryParse(
        json['arrivalDate'] as String? ?? '',
      ),
      departureDate: DateTime.tryParse(
        json['departureDate'] as String? ?? '',
      ),
      hideCompleted: json['hideCompleted'] as bool? ?? false,
      hideRecommendations:
      json['hideRecommendations'] as bool? ?? false,
      hideReturnRecommendations:
      json['hideReturnRecommendations'] as bool? ?? false,
    );
  }
}

// ------------------------------------------------------------------
// FIRST-ACCOUNT DEFAULT QUESTS
//
// These are inserted only when that account has never saved its list.
// Deleting every quest later will remain a valid empty list.
// ------------------------------------------------------------------

List<Quest> defaultArrivalQuests() => [
  Quest(
    id: 'arrival_predeparture',
    title: 'Prepare before departure',
    titleKo: '출국 전 준비',
    iconKey: 'flag',
  ),
  Quest(
    id: 'arrival_incheon',
    title: 'Arrive at Incheon Airport',
    titleKo: '인천공항 도착',
    iconKey: 'plane',
  ),
  Quest(
    id: 'arrival_phone',
    title: 'Get a phone number',
    titleKo: '휴대폰 개통',
    iconKey: 'phone',
  ),
  Quest(
    id: 'arrival_dorm',
    title: 'Move into your dorm',
    titleKo: '기숙사 입주',
    iconKey: 'home',
  ),
  Quest(
    id: 'arrival_arc',
    title: 'Register as a foreigner',
    titleKo: '외국인등록',
    iconKey: 'arc',
  ),
  Quest(
    id: 'arrival_bank',
    title: 'Open a bank account',
    titleKo: '은행 계좌 개설',
    iconKey: 'bank',
  ),
  Quest(
    id: 'arrival_transport',
    title: 'Get a transport card',
    titleKo: '교통카드 준비',
    iconKey: 'card',
  ),
  Quest(
    id: 'arrival_campus',
    title: 'Explore your campus',
    titleKo: '캠퍼스 둘러보기',
    iconKey: 'school',
  ),
];

List<Quest> defaultReturnQuests() => [
  Quest(
    id: 'return_phone',
    title: 'Cancel phone plan',
    titleKo: '휴대폰 해지',
    iconKey: 'phone',
    phase: 'lastWeek',
  ),
  Quest(
    id: 'return_bank',
    title: 'Close or manage bank account',
    titleKo: '은행 계좌 정리',
    iconKey: 'bank',
    phase: 'lastWeek',
  ),
  Quest(
    id: 'return_dorm',
    title: 'Complete dorm check-out',
    titleKo: '기숙사 퇴실',
    iconKey: 'home',
    phase: 'returnDay',
  ),
  Quest(
    id: 'return_arc',
    title: 'Check ARC return requirements',
    titleKo: '외국인등록증 반납 확인',
    iconKey: 'arc',
    phase: 'returnDay',
  ),
  Quest(
    id: 'return_sim',
    title: 'Prepare SIM card',
    titleKo: 'SIM 카드 정리',
    iconKey: 'phone',
    phase: 'lastWeek',
  ),
  Quest(
    id: 'return_card',
    title: 'Prepare bank card',
    titleKo: '은행 카드 정리',
    iconKey: 'bank',
    phase: 'lastWeek',
  ),
  Quest(
    id: 'return_key',
    title: 'Return dorm or campus keys',
    titleKo: '열쇠 반납',
    iconKey: 'key',
    phase: 'returnDay',
  ),
  Quest(
    id: 'return_documents',
    title: 'Collect important documents',
    titleKo: '중요 서류 챙기기',
    iconKey: 'document',
    phase: 'lastWeek',
  ),
  Quest(
    id: 'return_luggage',
    title: 'Pack and weigh luggage',
    titleKo: '짐 싸고 무게 확인',
    iconKey: 'suitcase',
    phase: 'lastWeek',
  ),
  Quest(
    id: 'return_friends',
    title: 'Say goodbye to friends',
    titleKo: '친구들과 인사하기',
    iconKey: 'wave',
    phase: 'anytime',
  ),
  Quest(
    id: 'return_souvenirs',
    title: 'Buy souvenirs',
    titleKo: '기념품 준비',
    iconKey: 'gift',
    phase: 'anytime',
  ),
  Quest(
    id: 'return_clean',
    title: 'Clean your room',
    titleKo: '방 청소하기',
    iconKey: 'home',
    phase: 'returnDay',
  ),
  Quest(
    id: 'return_airport',
    title: 'Confirm airport transport',
    titleKo: '공항 이동 확인',
    iconKey: 'plane',
    phase: 'returnDay',
  ),
];

List<Quest> recommendedArrivalQuests() => [
  Quest(
    id: 'recommend_phone',
    title: 'Get a phone number',
    titleKo: '휴대폰 개통',
    iconKey: 'phone',
  ),
  Quest(
    id: 'recommend_arc',
    title: 'Register as a foreigner',
    titleKo: '외국인등록',
    iconKey: 'arc',
  ),
  Quest(
    id: 'recommend_bank',
    title: 'Open a bank account',
    titleKo: '은행 계좌 개설',
    iconKey: 'bank',
  ),
];

List<Quest> recommendedReturnQuests() => [
  Quest(
    id: 'recommend_cancel_phone',
    title: 'Cancel phone plan',
    titleKo: '휴대폰 해지',
    iconKey: 'phone',
    phase: 'lastWeek',
  ),
  Quest(
    id: 'recommend_close_bank',
    title: 'Close bank account',
    titleKo: '계좌 정리',
    iconKey: 'bank',
    phase: 'lastWeek',
  ),
  Quest(
    id: 'recommend_dorm',
    title: 'Dorm check-out',
    titleKo: '기숙사 퇴실',
    iconKey: 'home',
    phase: 'returnDay',
  ),
  Quest(
    id: 'recommend_arc',
    title: 'Check ARC return',
    titleKo: '외국인등록증 반납 확인',
    iconKey: 'arc',
    phase: 'returnDay',
  ),
];

class QuestStore extends ChangeNotifier {
  QuestStore._();

  static final QuestStore instance = QuestStore._();

  List<Quest> _quests = [];
  List<Quest> _returnQuests = [];
  TripSettings _settings = TripSettings();

  String? _loadedAccount;
  Future<void>? _loadInProgress;

  String get _accountId => ProfileStore.instance.accountStorageId;

  String get _arrivalKey => 'quests_arrival_v1_$_accountId';
  String get _returnKey => 'quests_return_v1_$_accountId';
  String get _settingsKey => 'quests_settings_v1_$_accountId';

  List<Quest> _decodeQuests(String? raw) {
    if (raw == null || raw.isEmpty) return [];

    try {
      final dynamic decoded = jsonDecode(raw);
      if (decoded is! List) return [];

      return decoded
          .whereType<Map>()
          .map(
            (Map item) => Quest.fromJson(
          Map<String, dynamic>.from(item),
        ),
      )
          .where((Quest quest) => quest.id.isNotEmpty)
          .toList();
    } catch (error) {
      debugPrint('Quest decoding failed: $error');
      return [];
    }
  }

  TripSettings _decodeSettings(String? raw) {
    if (raw == null || raw.isEmpty) return TripSettings();

    try {
      final dynamic decoded = jsonDecode(raw);
      if (decoded is! Map) return TripSettings();

      return TripSettings.fromJson(
        Map<String, dynamic>.from(decoded),
      );
    } catch (error) {
      debugPrint('Quest settings decoding failed: $error');
      return TripSettings();
    }
  }

  Future<void> _ensureLoaded() async {
    final String account = _accountId;

    if (_loadedAccount == account) return;

    if (_loadInProgress != null) {
      await _loadInProgress;
      if (_loadedAccount == account) return;
    }

    _loadInProgress = _loadAccount(account);

    try {
      await _loadInProgress;
    } finally {
      _loadInProgress = null;
    }
  }

  Future<void> _loadAccount(String account) async {
    final SharedPreferences prefs =
    await SharedPreferences.getInstance();

    final String arrivalKey = 'quests_arrival_v1_$account';
    final String returnKey = 'quests_return_v1_$account';
    final String settingsKey = 'quests_settings_v1_$account';

    // Seed only if the preference key does not exist.
    // If a user deleted all quests and saved an empty list, the key
    // still exists and the empty list is respected.
    if (!prefs.containsKey(arrivalKey)) {
      _quests = defaultArrivalQuests();
      await prefs.setString(
        arrivalKey,
        jsonEncode(_quests.map((Quest q) => q.toJson()).toList()),
      );
    } else {
      _quests = _decodeQuests(prefs.getString(arrivalKey));
    }

    if (!prefs.containsKey(returnKey)) {
      _returnQuests = defaultReturnQuests();
      await prefs.setString(
        returnKey,
        jsonEncode(_returnQuests.map((Quest q) => q.toJson()).toList()),
      );
    } else {
      _returnQuests = _decodeQuests(prefs.getString(returnKey));
    }

    _settings = _decodeSettings(prefs.getString(settingsKey));
    _loadedAccount = account;
  }

  Future<void> load() async {
    await _ensureLoaded();
    notifyListeners();
  }

  Future<List<Quest>> loadQuests() async {
    await _ensureLoaded();
    return List<Quest>.of(_quests);
  }

  Future<void> saveQuests(List<Quest> quests) async {
    await _ensureLoaded();

    _quests = List<Quest>.of(quests);

    final SharedPreferences prefs =
    await SharedPreferences.getInstance();

    await prefs.setString(
      _arrivalKey,
      jsonEncode(_quests.map((Quest q) => q.toJson()).toList()),
    );

    notifyListeners();
  }

  Future<List<Quest>> loadReturnQuests() async {
    await _ensureLoaded();
    return List<Quest>.of(_returnQuests);
  }

  Future<void> saveReturnQuests(List<Quest> quests) async {
    await _ensureLoaded();

    _returnQuests = List<Quest>.of(quests);

    final SharedPreferences prefs =
    await SharedPreferences.getInstance();

    await prefs.setString(
      _returnKey,
      jsonEncode(_returnQuests.map((Quest q) => q.toJson()).toList()),
    );

    notifyListeners();
  }

  Future<TripSettings> loadSettings() async {
    await _ensureLoaded();

    return TripSettings(
      arrivalDate: _settings.arrivalDate,
      departureDate: _settings.departureDate,
      hideCompleted: _settings.hideCompleted,
      hideRecommendations: _settings.hideRecommendations,
      hideReturnRecommendations: _settings.hideReturnRecommendations,
    );
  }

  Future<void> saveSettings(TripSettings settings) async {
    await _ensureLoaded();

    _settings = settings;

    final SharedPreferences prefs =
    await SharedPreferences.getInstance();

    await prefs.setString(
      _settingsKey,
      jsonEncode(_settings.toJson()),
    );

    notifyListeners();
  }

  /// Reset active semester only. Archived journeys remain untouched.
  Future<void> startNewSemester() async {
    await _ensureLoaded();

    _quests = [];
    _returnQuests = [];
    _settings = TripSettings();

    final SharedPreferences prefs =
    await SharedPreferences.getInstance();

    await prefs.remove(_arrivalKey);
    await prefs.remove(_returnKey);
    await prefs.remove(_settingsKey);

    // The next load seeds a fresh semester.
    _loadedAccount = null;

    notifyListeners();
  }

  Future<void> resetSemester() => startNewSemester();
}