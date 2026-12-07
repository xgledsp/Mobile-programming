import 'package:flutter/material.dart';
import 'app_theme.dart';
import 'hodu/quests/quest_focus.dart';
import 'quest_data.dart';
import 'quest_icons.dart';

/// Home card: unfinished quests of one list (Arrival or Return).
/// Tapping a quest opens it on the Quests tab.
/// Redraws whenever QuestStore changes.
class RemainingQuestsCard extends StatefulWidget {
  const RemainingQuestsCard({super.key});

  @override
  State<RemainingQuestsCard> createState() => _RemainingQuestsCardState();
}

class _RemainingQuestsCardState extends State<RemainingQuestsCard> {
  List<Quest> _arrival = [];
  List<Quest> _return = [];
  bool _showReturn = false; // Which list the card shows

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
    final List<Quest> arrival = await QuestStore.instance.loadQuests();
    final List<Quest> back = await QuestStore.instance.loadReturnQuests();
    final TripSettings settings = await QuestStore.instance.loadSettings();
    if (!mounted) return;

    // Start on Return when only Return has quests,
    // or when the return date is 7 days away or closer.
    final DateTime? departure = settings.departureDate;
    final int? daysLeft =
        departure?.difference(DateUtils.dateOnly(DateTime.now())).inDays;
    final bool soon = daysLeft != null && daysLeft <= 7;

    setState(() {
      _arrival = arrival;
      _return = back;
      _showReturn = back.isNotEmpty && (arrival.isEmpty || soon);
    });
  }

  /// Unfinished quests of the list shown now.
  /// Return quests follow the time groups: Anytime, Last week, Return day.
  List<Quest> get _remaining {
    final List<Quest> list = _showReturn ? _return : _arrival;
    final List<Quest> left = list.where((Quest q) => !q.done).toList();
    if (_showReturn) {
      left.sort((Quest a, Quest b) => returnPhases
          .indexOf(a.phase)
          .compareTo(returnPhases.indexOf(b.phase)));
    }
    return left;
  }

  /// Opens a quest on the Quests tab (Hodu chat uses the same way).
  void _openQuest(Quest quest) {
    QuestFocus.instance.open(quest.id);
  }

  @override
  Widget build(BuildContext context) {
    final List<Quest> list = _showReturn ? _return : _arrival;
    final List<Quest> remaining = _remaining;
    final int done = list.length - remaining.length;
    final bool hasBoth = _arrival.isNotEmpty && _return.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                langOnly('REMAINING QUESTS | 남은 퀘스트', '남은 퀘스트'),
                style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: lightText),
              ),
            ),
            if (remaining.isNotEmpty)
              TextButton(
                onPressed: () => _openQuest(remaining.first),
                style:
                    TextButton.styleFrom(visualDensity: VisualDensity.compact),
                child: Text(bi('See all', '전체 보기'), style: const TextStyle(fontSize: 12)),
              ),
          ],
        ),
        // On its own line: the bilingual labels don't fit next to the title.
        if (hasBoth) ...[
          const SizedBox(height: 4),
          _buildToggle(),
        ],
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderGray),
          ),
          child: list.isEmpty
              ? Text(
                  isKoreanMode
                      ? '아직 퀘스트가 없어요\n퀘스트 탭에서 만들어 보세요.'
                      : 'No quests yet · 아직 퀘스트가 없어요\nCreate one in the Quests tab. · 퀘스트 탭에서 만들어 보세요.',
                  style: const TextStyle(fontSize: 13, height: 1.4, color: lightText),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: LinearProgressIndicator(
                              value: done / list.length,
                              minHeight: 6,
                              backgroundColor: const Color(0xFFE0E0E0),
                              valueColor: const AlwaysStoppedAnimation<Color>(
                                  primaryBlue),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          isKoreanMode
                              ? '$done / ${list.length} 완료'
                              : '$done / ${list.length} done · 완료',
                          style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: primaryBlue),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (remaining.isEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          isKoreanMode ? '모두 완료 🎉' : 'All done here 🎉 · 모두 완료',
                          style: const TextStyle(fontSize: 13, color: lightText),
                        ),
                      ),
                    for (final Quest quest in remaining.take(3))
                      _buildRow(quest),
                    if (remaining.length > 3)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          isKoreanMode
                              ? '+${remaining.length - 3}개 더'
                              : '+${remaining.length - 3} more · 더 보기',
                          style:
                              const TextStyle(fontSize: 12, color: lightText),
                        ),
                      ),
                  ],
                ),
        ),
      ],
    );
  }

  /// One quest line. Tap to open it on the Quests tab.
  Widget _buildRow(Quest quest) {
    return InkWell(
      onTap: () => _openQuest(quest),
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Icon(questIcons[quest.iconKey] ?? Icons.flag_outlined,
                size: 20, color: primaryBlue),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                quest.displaySubtitle == null
                    ? quest.displayTitle
                    : '${quest.displayTitle} · ${quest.displaySubtitle}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 14, color: darkText),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Small Arrival / Return switch, shown only when both lists have quests.
  Widget _buildToggle() {
    Widget chip(String label, bool returnSide) {
      final bool selected = _showReturn == returnSide;
      return GestureDetector(
        onTap: () => setState(() => _showReturn = returnSide),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: selected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: selected ? FontWeight.bold : FontWeight.normal,
              color: selected ? primaryBlue : lightText,
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
          color: softBlue, borderRadius: BorderRadius.circular(12)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          chip(bi('Arrival', '입국', sep: ' '), false),
          chip(bi('Return', '귀국', sep: ' '), true),
        ],
      ),
    );
  }
}
