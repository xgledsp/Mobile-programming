
import 'package:flutter/material.dart';

import 'app_theme.dart';
import 'me_models.dart';
import 'profile/profile_store.dart';
import 'quest_data.dart';

/// Final screen after the student finishes their semester.
///
/// Responsibilities:
/// - Display a personalized farewell.
/// - Display total days in Korea.
/// - Display completed quest statistics.
/// - Archive the current semester.
/// - Allow the student to start a new semester.
///
/// Storage responsibilities:
/// - QuestStore saves active quest progress and dates.
/// - SavedJourney archive is managed by me_models.dart.
/// - ProfileStore provides the current local profile.
///
/// IMPORTANT:
/// This screen does not delete archived journeys when starting
/// a new semester.
class FarewellPage extends StatefulWidget {
  /// Optional explicit duration passed by the caller.
  ///
  /// When null, duration is calculated from the saved arrival
  /// and departure dates.
  final int? daysInKorea;

  /// Completed quests across arrival and return.
  final int questsDone;

  /// Total quests across arrival and return.
  final int questsTotal;

  const FarewellPage({
    super.key,
    this.daysInKorea,
    this.questsDone = 0,
    this.questsTotal = 0,
  });

  @override
  State<FarewellPage> createState() => _FarewellPageState();
}

class _FarewellPageState extends State<FarewellPage> {
  bool _saving = false;
  bool _saved = false;
  bool _loadingDates = true;

  /// Actual total duration shown on the Farewell screen.
  ///
  /// This is populated asynchronously from QuestStore because the
  /// saved arrival/departure dates are persisted locally.
  int _totalDaysInKorea = 0;

  /// Profile name loaded by the app's profile/login flow.
  String get _firstName {
    final String name =
    ProfileStore.instance.profile.value.name.trim();

    if (name.isEmpty) return '';

    return name.split(RegExp(r'\s+')).first;
  }

  /// Placeholder until connected to the project's actual
  /// persisted vocabulary-learning progress model.
  ///
  /// Do not connect this to invented QuizSession/ReviewEntry APIs.
  int get _wordsLearned => 0;

  /// Calculates inclusive duration between arrival and end date.
  ///
  /// If departure is in the future, count through today because
  /// the student is still staying in Korea.
  ///
  /// If departure is in the past, use departure as the final day.
  int? _calculateDaysInKorea(
      DateTime? arrival,
      DateTime? departure,
      ) {
    if (arrival == null) return null;

    final DateTime today =
    DateUtils.dateOnly(DateTime.now());

    final DateTime start =
    DateUtils.dateOnly(arrival);

    DateTime end = today;

    if (departure != null) {
      final DateTime departureDay =
      DateUtils.dateOnly(departure);

      if (departureDay.isBefore(today)) {
        end = departureDay;
      } else {
        end = departureDay;
      }
    }

    final int days =
        end.difference(start).inDays + 1;

    return days < 0 ? 0 : days;
  }

  /// Load persisted dates and calculate the displayed stay duration.
  ///
  /// This runs when FarewellPage opens, so the total-days statistic
  /// does not depend on the save button being pressed.
  Future<void> _loadStayDuration() async {
    try {
      final TripSettings settings =
      await QuestStore.instance.loadSettings();

      final int calculatedDays =
          widget.daysInKorea ??
              _calculateDaysInKorea(
                settings.arrivalDate,
                settings.departureDate,
              ) ??
              0;

      if (!mounted) return;

      setState(() {
        _totalDaysInKorea = calculatedDays;
        _loadingDates = false;
      });
    } catch (error) {
      debugPrint('Could not calculate Korea stay duration: $error');

      if (!mounted) return;

      setState(() {
        _totalDaysInKorea = widget.daysInKorea ?? 0;
        _loadingDates = false;
      });
    }
  }

  @override
  void initState() {
    super.initState();
    _loadStayDuration();
  }

  /// Save a snapshot of this semester to the user's journey archive.
  ///
  /// The current arrival and return quest lists are read directly
  /// from QuestStore to avoid relying on stale screen counters.
  Future<void> _saveJourney() async {
    if (_saving || _saved) return;

    setState(() => _saving = true);

    try {
      final QuestStore store = QuestStore.instance;

      final List<Quest> arrivalQuests =
      await store.loadQuests();

      final List<Quest> returnQuests =
      await store.loadReturnQuests();

      final TripSettings settings =
      await store.loadSettings();

      final int arrivalDone = arrivalQuests
          .where((Quest quest) => quest.done)
          .length;

      final int returnDone = returnQuests
          .where((Quest quest) => quest.done)
          .length;

      final DateTime arrival =
          settings.arrivalDate ??
              DateUtils.dateOnly(DateTime.now());

      final SavedJourney journey = SavedJourney(
        titleEn: _firstName.isEmpty
            ? 'My Korea semester'
            : '$_firstName\'s Korea semester',
        titleKo: '나의 한국 생활',
        arrivalDate: arrival,
        returnDate: settings.departureDate,
        arrivalDone: arrivalDone,
        arrivalTotal: arrivalQuests.length,
        returnDone: returnDone,
        returnTotal: returnQuests.length,
        wordsLearned: _wordsLearned,
        completed: true,
      );

      // Persist the archive entry.
      await saveJourney(journey);

      // Reload archive data so other screens observe persisted state.
      await loadSavedJourneys();

      if (!mounted) return;

      setState(() => _saved = true);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Your journey has been saved.'),
        ),
      );
    } catch (error, stackTrace) {
      debugPrint('Farewell journey save failed: $error');
      debugPrint('$stackTrace');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Could not save your journey: $error',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  /// Confirm before clearing the active semester.
  ///
  /// Archived journeys are deliberately preserved.
  Future<void> _startNewSemester() async {
    final bool? confirmed =
    await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Start a new semester?'),
          content: const Text(
            'Your current arrival quests, return quests and '
                'stay dates will be cleared. Saved journeys in Me '
                'will remain available.\n\n'
                'Save this semester first if you want to archive '
                'its summary.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(false);
              },
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(true);
              },
              child: const Text('Start new semester'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    try {
      await QuestStore.instance.startNewSemester();

      if (!mounted) return;

      Navigator.of(context).pop();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('New semester started.'),
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Could not start a new semester: $error',
          ),
        ),
      );
    }
  }

  /// One statistic column in the summary card.
  ///
  /// This helper intentionally accepts exactly two positional
  /// arguments: value and label.
  Widget _buildStat(
      String value,
      String label,
      ) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: darkText,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 11,
              color: lightText,
              height: 1.25,
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryDivider() {
    return Container(
      width: 1,
      height: 42,
      color: borderGray,
    );
  }

  @override
  Widget build(BuildContext context) {
    final String greeting = _firstName.isEmpty
        ? 'See you again!'
        : 'See you again, $_firstName!';

    return Scaffold(
      backgroundColor: primaryBlue,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: 620,
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(height: 12),

                // Placeholder illustration.
                // Replace with your actual Figma artwork asset
                // when that asset is available in the project.
                Container(
                  width: 126,
                  height: 126,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.18),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.flight_takeoff_rounded,
                    size: 72,
                    color: Colors.white,
                  ),
                ),

                const SizedBox(height: 24),

                Text(
                  greeting,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 27,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),

                const SizedBox(height: 8),

                const Text(
                  '또 만나요! 안전한 귀국 되세요',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.white70,
                  ),
                ),

                const SizedBox(height: 28),

                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Here’s your journey · 나의 한국 생활 기록',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                // Figma-inspired three-column statistics card.
                Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 20,
                    horizontal: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      // Total stay duration.
                      _buildStat(
                        _loadingDates
                            ? '—'
                            : _totalDaysInKorea.toString(),
                        'days in Korea\n한국에서',
                      ),

                      _summaryDivider(),

                      // Completed quests.
                      _buildStat(
                        '${widget.questsDone}/${widget.questsTotal}',
                        'Quests completed\n퀘스트 완료',
                      ),

                      _summaryDivider(),

                      // Vocabulary statistic placeholder.
                      _buildStat(
                        _wordsLearned.toString(),
                        'Words learned\n배운 단어',
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 18),

                // Save journey to the user's archive.
                SizedBox(
                  width: double.infinity,
                  height: 54,
                  child: ElevatedButton.icon(
                    onPressed:
                    (_saving || _saved)
                        ? null
                        : _saveJourney,
                    icon: Icon(
                      _saved
                          ? Icons.check_circle_outline
                          : Icons.favorite_border,
                    ),
                    label: Text(
                      _saving
                          ? 'Saving journey…'
                          : _saved
                          ? 'Journey saved · 여정 저장됨'
                          : 'Save my journey · 여정 저장하기',
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: primaryBlue,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 10),

                // Clear active semester while preserving archive.
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: OutlinedButton(
                    onPressed: _startNewSemester,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(
                        color: Colors.white70,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Start a new semester · 새 학기 시작',
                    ),
                  ),
                ),

                const SizedBox(height: 10),

                TextButton.icon(
                  onPressed: () {
                    Navigator.of(context).pop();
                  },
                  icon: const Icon(
                    Icons.arrow_back,
                    color: Colors.white70,
                  ),
                  label: const Text(
                    'Back to quests · 퀘스트로 돌아가기',
                    style: TextStyle(
                      color: Colors.white70,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
