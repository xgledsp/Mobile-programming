import 'package:flutter/material.dart';
import 'app_theme.dart';
import 'me_models.dart';
import 'me_strings.dart';
import 'profile/profile_store.dart';
import 'quest_data.dart';
import 'quiz_session.dart';
import 'trip_settings_sheet.dart';
import 'word_data.dart';

/// The user's journey right now, made from My stay and the quests.
/// Null until the arrival date is set.
/// Used by the Me tab (always shown, updates live) and by the Farewell screen.
SavedJourney? buildCurrentJourney({
  required List<Quest> arrivalQuests,
  required List<Quest> returnQuests,
  required TripSettings settings,
}) {
  final DateTime? arrival = settings.arrivalDate;
  if (arrival == null) return null;

  final DateTime now = DateTime.now();
  final DateTime today = DateTime(now.year, now.month, now.day);
  final DateTime? back = settings.departureDate;
  final String name = ProfileStore.instance.profile.value.name;

  return SavedJourney(
    titleEn: name.isEmpty ? 'My journey in Korea' : "$name's journey in Korea",
    titleKo: name.isEmpty ? '나의 한국 여정' : '$name의 한국 여정',
    arrivalDate: arrival,
    returnDate: back,
    arrivalDone: arrivalQuests.where((Quest q) => q.done).length,
    arrivalTotal: arrivalQuests.length,
    returnDone: returnQuests.where((Quest q) => q.done).length,
    returnTotal: returnQuests.length,
    wordsLearned: QuizSession.instance.history
        .where((ReviewEntry e) => e.solved)
        .map((ReviewEntry e) => e.word.hangul)
        .toSet()
        .length,
    // Finished on the return day or later.
    completed: back != null && !back.isAfter(today),
  );
}

/// "Saved journeys" on the Me tab: the current journey first (always shown,
/// updates live), then the journeys saved from the Farewell screen.
///
/// The Me tab passes its own card and header widgets, so the look stays
/// the same as before.
class JourneysSection extends StatefulWidget {
  final MeStrings s;
  final Widget Function(SavedJourney journey) cardBuilder;

  /// Header with the number of journeys. Null on the "View saved journeys"
  /// page, which already has a title.
  final Widget Function(int count)? headerBuilder;

  const JourneysSection({
    super.key,
    required this.s,
    required this.cardBuilder,
    this.headerBuilder,
  });

  @override
  State<JourneysSection> createState() => _JourneysSectionState();
}

class _JourneysSectionState extends State<JourneysSection> {
  List<Quest> _arrival = [];
  List<Quest> _return = [];
  TripSettings _settings = TripSettings();

  @override
  void initState() {
    super.initState();
    _load();
    QuestStore.instance.addListener(_load);
    savedJourneys.addListener(_redraw);
    QuizSession.instance.addListener(_redraw); // Words learned
  }

  @override
  void dispose() {
    QuestStore.instance.removeListener(_load);
    savedJourneys.removeListener(_redraw);
    QuizSession.instance.removeListener(_redraw);
    super.dispose();
  }

  void _redraw() => setState(() {});

  Future<void> _load() async {
    final List<Quest> arrival = await QuestStore.instance.loadQuests();
    final List<Quest> back = await QuestStore.instance.loadReturnQuests();
    final TripSettings settings = await QuestStore.instance.loadSettings();
    if (!mounted) return;
    setState(() {
      _arrival = arrival;
      _return = back;
      _settings = settings;
    });
  }

  Future<void> _openMyStay() async {
    final TripSettings? updated =
        await showTripSettingsSheet(context, _settings, showQuestOptions: false);
    if (updated == null) return;
    await QuestStore.instance.saveSettings(updated);
  }

  @override
  Widget build(BuildContext context) {
    final SavedJourney? current = buildCurrentJourney(
      arrivalQuests: _arrival,
      returnQuests: _return,
      settings: _settings,
    );
    // Once saved from the Farewell screen, it is shown with the saved ones.
    final bool showCurrent = current != null && !isJourneySaved(current);
    final List<SavedJourney> saved = savedJourneys.value.reversed.toList();
    final int count = saved.length + (showCurrent ? 1 : 0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.headerBuilder != null) ...[
          widget.headerBuilder!(count),
          const SizedBox(height: 10),
        ],
        if (current == null) ...[
          _buildStartCard(),
          const SizedBox(height: 10),
        ],
        if (showCurrent) ...[
          widget.cardBuilder(current),
          if (current.returnDate == null)
            TextButton.icon(
              onPressed: _openMyStay,
              icon: const Icon(Icons.flight_takeoff, size: 16),
              label: Text(widget.s.pick('Add return date', '귀국일 입력')),
            ),
          const SizedBox(height: 10),
        ],
        for (final SavedJourney j in saved) ...[
          widget.cardBuilder(j),
          const SizedBox(height: 10),
        ],
      ],
    );
  }

  /// Shown before the arrival date is set.
  Widget _buildStartCard() {
    final MeStrings s = widget.s;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderGray),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            s.pick('No journey yet', '아직 여정이 없어요'),
            style: const TextStyle(
                fontSize: 15, fontWeight: FontWeight.w800, color: darkText),
          ),
          const SizedBox(height: 6),
          Text(
            s.isEnglish
                ? "You haven't started your journey yet. Let's begin!"
                : '아직 여정을 시작하지 않았어요. 여정을 시작해 봐요!',
            style: const TextStyle(fontSize: 13, height: 1.4, color: darkText),
          ),
          if (s.isEnglish)
            const Text(
              '아직 여정을 시작하지 않았어요. 여정을 시작해 봐요!',
              style: TextStyle(fontSize: 12, height: 1.4, color: lightText),
            ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _openMyStay,
            icon: const Icon(Icons.settings_outlined, size: 18),
            label: Text(s.pick('Start my journey', '여정 시작하기')),
          ),
        ],
      ),
    );
  }
}
