import 'package:flutter/material.dart';
import 'app_theme.dart';
import 'me_strings.dart';
import 'quest_data.dart';
import 'trip_settings_sheet.dart';

/// Shown on the Me tab when no journey has been saved yet.
/// The message follows the dates in My stay:
///   no arrival date  -> not started, button to set up My stay
///   no return date   -> in progress, button to add the return date
///   before return    -> in progress (Day N · D-n)
///   return day/after -> ended, save it from the Farewell screen
class JourneyEmptyCard extends StatefulWidget {
  final MeStrings s;

  const JourneyEmptyCard({super.key, required this.s});

  @override
  State<JourneyEmptyCard> createState() => _JourneyEmptyCardState();
}

class _JourneyEmptyCardState extends State<JourneyEmptyCard> {
  TripSettings _settings = TripSettings();

  @override
  void initState() {
    super.initState();
    _load();
    QuestStore.instance.addListener(_load);
  }

  @override
  void dispose() {
    QuestStore.instance.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    final TripSettings settings = await QuestStore.instance.loadSettings();
    if (!mounted) return;
    setState(() => _settings = settings);
  }

  Future<void> _openMyStay() async {
    final TripSettings? updated =
        await showTripSettingsSheet(context, _settings);
    if (updated == null) return;
    await QuestStore.instance.saveSettings(updated);
  }

  @override
  Widget build(BuildContext context) {
    final DateTime today = DateUtils.dateOnly(DateTime.now());
    final DateTime? arrival = _settings.arrivalDate;
    final DateTime? departure = _settings.departureDate;

    String messageEn;
    String messageKo;
    String? buttonEn;
    String? buttonKo;

    if (arrival == null) {
      messageEn = "You haven't started your journey yet. Let's begin!";
      messageKo = '아직 여정을 시작하지 않았어요. 여정을 시작해 봐요!';
      buttonEn = 'Start my journey';
      buttonKo = '여정 시작하기';
    } else if (departure == null) {
      messageEn = 'Your journey is in progress. '
          'Add your return date to save it on your last day.';
      messageKo = '여정이 진행 중이에요. 귀국일을 넣으면 마지막 날에 저장할 수 있어요.';
      buttonEn = 'Add return date';
      buttonKo = '귀국일 입력';
    } else {
      final int dayInKorea = today.difference(arrival).inDays + 1;
      final int daysLeft = departure.difference(today).inDays;
      if (daysLeft > 0) {
        final String day =
            dayInKorea > 0 ? 'Day $dayInKorea · D-$daysLeft' : 'D-$daysLeft';
        messageEn = 'Your journey is in progress ($day). '
            'You can save it on your return day.';
        messageKo = '여정이 진행 중이에요 ($day). 귀국하는 날 저장할 수 있어요.';
      } else {
        messageEn = 'Your journey has ended! Save it on the Farewell screen: '
            'Quests → Return → Say goodbye to Korea.';
        messageKo = '여정이 끝났어요! Quests → Return → Say goodbye 에서 저장해요.';
      }
    }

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
            s.pick('No saved journeys yet', '아직 저장한 여정이 없어요'),
            style: const TextStyle(
                fontSize: 15, fontWeight: FontWeight.w800, color: darkText),
          ),
          const SizedBox(height: 6),
          Text(
            s.isEnglish ? messageEn : messageKo,
            style: const TextStyle(fontSize: 13, height: 1.4, color: darkText),
          ),
          if (s.isEnglish)
            Text(
              messageKo,
              style:
                  const TextStyle(fontSize: 12, height: 1.4, color: lightText),
            ),
          if (buttonEn != null && buttonKo != null) ...[
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _openMyStay,
              icon: const Icon(Icons.settings_outlined, size: 18),
              label: Text(s.pick(buttonEn, buttonKo)),
            ),
          ],
        ],
      ),
    );
  }
}
