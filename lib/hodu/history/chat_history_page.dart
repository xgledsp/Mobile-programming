import 'package:flutter/material.dart';

import '../../app_theme.dart';
import '../topic_guard.dart';
import 'chat_history_store.dart';
import 'chat_session.dart';

// ================================================================
// CHAT HISTORY PAGE ("History · 대화 기록")
// ================================================================
//
//  ┌ Header ........ title, subtitle, Hodu avatar
//  ├ Search ........ filters chats by any text in them
//  └ Groups ........ Today / Yesterday / This week / Earlier
//                    each chat: title, "Hodu: last answer", topic, time
//
// The chat that is open right now is highlighted.
// Tapping a chat closes this page and returns the chat's id, so the
// chat page can open it. Swipe a chat to the left to delete it.
// ================================================================

enum HistoryGroup { today, yesterday, thisWeek, earlier }

/// Which group a chat belongs to, based on its last message time.
HistoryGroup historyGroupFor(DateTime updated, DateTime now) {
  final DateTime today = DateTime(now.year, now.month, now.day);
  final DateTime day = DateTime(updated.year, updated.month, updated.day);
  final int daysAgo = today.difference(day).inDays;
  if (daysAgo <= 0) {
    return HistoryGroup.today;
  }
  if (daysAgo == 1) {
    return HistoryGroup.yesterday;
  }
  if (daysAgo < 7) {
    return HistoryGroup.thisWeek;
  }
  return HistoryGroup.earlier;
}

/// Small helper for all texts and date formats on this page.
class HistoryStrings {
  final bool korean;
  const HistoryStrings({required this.korean});

  static const List<String> _monthsEn = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  String get title => korean ? '대화 기록' : 'History';
  String get titleKo => '대화 기록';
  String get subtitle =>
      korean ? '호두와 나눈 대화' : 'Your conversations with Hodu 호두';
  String get searchHint => korean ? '대화 검색' : 'Search conversations · 대화 검색';
  String get current => korean ? '현재 대화' : 'Current conversation · 현재 대화';
  String get emptyTitle => korean ? '아직 대화가 없어요' : 'No conversations yet · 아직 대화가 없어요';
  String get emptyBody => korean
      ? '호두에게 질문하면 대화가 여기에 저장돼요.'
      : 'Ask Hodu something and your chats will be saved here.\n호두에게 질문하면 대화가 여기에 저장돼요.';
  String get noResults => korean ? '검색 결과가 없어요' : 'No chats match your search · 검색 결과가 없어요';
  String get deleted => korean ? '대화를 삭제했어요' : 'Chat deleted · 대화를 삭제했어요';
  String get previewPrefix => korean ? '호두: ' : 'Hodu: ';

  String groupTitle(HistoryGroup g) {
    const Map<HistoryGroup, List<String>> t = {
      HistoryGroup.today: ['Today', '오늘'],
      HistoryGroup.yesterday: ['Yesterday', '어제'],
      HistoryGroup.thisWeek: ['This week', '이번 주'],
      HistoryGroup.earlier: ['Earlier', '이전'],
    };
    return korean ? t[g]![1] : '${t[g]![0]} · ${t[g]![1]}';
  }

  /// "Sep 8" / "9월 8일"
  String date(DateTime d) =>
      korean ? '${d.month}월 ${d.day}일' : '${_monthsEn[d.month - 1]} ${d.day}';

  /// "9:42 AM" / "오전 9:42"
  String time(DateTime d) {
    final int h12 = d.hour % 12 == 0 ? 12 : d.hour % 12;
    final String m = d.minute.toString().padLeft(2, '0');
    if (korean) {
      return '${d.hour < 12 ? '오전' : '오후'} $h12:$m';
    }
    return '$h12:$m ${d.hour < 12 ? 'AM' : 'PM'}';
  }

  /// Right side of a group title: one date, or "Sep 1–6" for a range.
  String dateRange(List<DateTime> dates) {
    if (dates.isEmpty) {
      return '';
    }
    final List<DateTime> sorted = List<DateTime>.of(dates)..sort();
    final DateTime first = sorted.first;
    final DateTime last = sorted.last;
    if (first.year == last.year &&
        first.month == last.month &&
        first.day == last.day) {
      return date(first);
    }
    if (first.month == last.month && !korean) {
      return '${_monthsEn[first.month - 1]} ${first.day}–${last.day}';
    }
    return '${date(first)}–${date(last)}';
  }
}

class ChatHistoryPage extends StatefulWidget {
  final AppLanguage language;

  /// The chat open right now (highlighted), if any.
  final String? currentSessionId;

  /// Replaceable in tests (null = the real time).
  final DateTime Function()? clock;

  /// Korean title of a quest by id (shown under a chat about that quest).
  /// Returns null for unknown or deleted quests.
  final String? Function(String questId)? questTitle;

  const ChatHistoryPage({
    super.key,
    this.language = AppLanguage.english,
    this.currentSessionId,
    this.clock,
    this.questTitle,
  });

  @override
  State<ChatHistoryPage> createState() => _ChatHistoryPageState();
}

class _ChatHistoryPageState extends State<ChatHistoryPage> {
  final TextEditingController _search = TextEditingController();
  List<ChatSession>? _sessions; // null while loading

  HistoryStrings get _s =>
      HistoryStrings(korean: widget.language == AppLanguage.korean);

  @override
  void initState() {
    super.initState();
    _search.addListener(() => setState(() {}));
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final List<ChatSession> sessions =
        await ChatHistoryStore.instance.loadAll();
    if (mounted) {
      setState(() => _sessions = sessions);
    }
  }

  Future<void> _delete(ChatSession session) async {
    setState(
        () => _sessions!.removeWhere((ChatSession s) => s.id == session.id));
    await ChatHistoryStore.instance.delete(session.id);
    if (mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(_s.deleted)));
    }
  }

  // ---------------------------------------------------------------- build

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: ResponsiveLayout(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              _buildSearch(),
              Expanded(child: _buildBody()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 12, 20, 8),
      child: Row(
        children: [
          IconButton(
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            icon:
                const Icon(Icons.arrow_back_ios_new, size: 20, color: darkText),
            onPressed: () => Navigator.of(context).pop(),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(text: _s.title),
                      if (!_s.korean)
                        TextSpan(
                          text: ' ${_s.titleKo}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                    ],
                  ),
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                    color: darkText,
                  ),
                ),
                const SizedBox(height: 2),
                Text(_s.subtitle,
                    style: const TextStyle(fontSize: 13, color: lightText)),
              ],
            ),
          ),
          const HoduAvatar(radius: 22),
        ],
      ),
    );
  }

  Widget _buildSearch() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
      child: TextField(
        controller: _search,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: _s.searchHint,
          hintStyle: const TextStyle(color: lightText),
          prefixIcon: const Icon(Icons.search, color: lightText),
          suffixIcon: _search.text.isEmpty
              ? null
              : IconButton(
                  icon: const Icon(Icons.close, size: 18, color: lightText),
                  onPressed: _search.clear,
                ),
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(30),
            borderSide: const BorderSide(color: borderGray),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(30),
            borderSide: const BorderSide(color: borderGray),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(30),
            borderSide: const BorderSide(color: primaryBlue, width: 1.5),
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    final List<ChatSession>? sessions = _sessions;
    if (sessions == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (sessions.isEmpty) {
      return _buildEmpty(_s.emptyTitle, _s.emptyBody);
    }

    final List<ChatSession> found =
        sessions.where((ChatSession s) => s.matches(_search.text)).toList();
    if (found.isEmpty) {
      return _buildEmpty(_s.noResults, '');
    }

    // Keep the order Today -> Yesterday -> This week -> Earlier.
    final DateTime now = (widget.clock ?? DateTime.now)();
    final Map<HistoryGroup, List<ChatSession>> groups = {
      for (final HistoryGroup g in HistoryGroup.values) g: <ChatSession>[],
    };
    for (final ChatSession s in found) {
      groups[historyGroupFor(s.updatedAt, now)]!.add(s);
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      children: [
        for (final MapEntry<HistoryGroup, List<ChatSession>> e
            in groups.entries)
          if (e.value.isNotEmpty) ...[
            _buildGroupTitle(e.key, e.value),
            for (final ChatSession s in e.value) _buildTile(s, e.key),
          ],
      ],
    );
  }

  Widget _buildEmpty(String title, String body) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.forum_outlined, size: 48, color: borderGray),
            const SizedBox(height: 12),
            Text(title,
                style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: darkText)),
            if (body.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(body,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 13, color: lightText)),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildGroupTitle(HistoryGroup group, List<ChatSession> sessions) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 16, 2, 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              _s.groupTitle(group),
              style: const TextStyle(
                  fontSize: 13, fontWeight: FontWeight.w700, color: lightText),
            ),
          ),
          Text(
            _s.dateRange(sessions.map((ChatSession s) => s.updatedAt).toList()),
            style: const TextStyle(fontSize: 12, color: lightText),
          ),
        ],
      ),
    );
  }

  Widget _buildTile(ChatSession session, HistoryGroup group) {
    final bool isCurrent = session.id == widget.currentSessionId;
    final TopicCategory? topic = session.topic;
    // The quest the chat was about wins over the general topic.
    final String? questId = session.questId;
    final String? quest =
        questId == null ? null : widget.questTitle?.call(questId);
    final String? about =
        quest ?? (topic == null ? null : topicLabel(topic, korean: true));
    // Today and yesterday show the time, older chats show the date.
    final String when =
        group == HistoryGroup.today || group == HistoryGroup.yesterday
            ? _s.time(session.updatedAt)
            : _s.date(session.updatedAt);

    final Widget tile = Material(
      color: isCurrent ? softBlue : Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => Navigator.of(context).pop(session.id),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
          decoration: isCurrent
              ? null
              : const BoxDecoration(
                  border: Border(bottom: BorderSide(color: borderGray))),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      session.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: darkText),
                    ),
                    if (session.preview.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        '${_s.previewPrefix}${session.preview}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13, color: lightText),
                      ),
                    ],
                    if (about != null || isCurrent) ...[
                      const SizedBox(height: 3),
                      Text(
                        [
                          if (about != null) about,
                          if (isCurrent) _s.current,
                        ].join(' · '),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight:
                              isCurrent ? FontWeight.w600 : FontWeight.w400,
                          color: isCurrent ? primaryBlue : lightText,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(when,
                      style: const TextStyle(fontSize: 12, color: lightText)),
                  const SizedBox(height: 6),
                  Icon(Icons.chevron_right,
                      color: isCurrent ? primaryBlue : lightText),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Dismissible(
        key: ValueKey<String>(session.id),
        direction: DismissDirection.endToStart,
        onDismissed: (_) => _delete(session),
        background: Container(
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: 20),
          decoration: BoxDecoration(
            color: Colors.red.shade400,
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Icon(Icons.delete_outline, color: Colors.white),
        ),
        child: tile,
      ),
    );
  }
}

/// Hodu's picture (the "Hodu avatar" image exported from Figma).
class HoduAvatar extends StatelessWidget {
  final double radius;
  final Color backgroundColor;
  const HoduAvatar({
    super.key,
    this.radius = 18,
    this.backgroundColor = const Color(0xFFEFF3EC),
  });

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: radius,
      backgroundColor: backgroundColor,
      child: ClipOval(
        child: Image.asset(
          'assets/hodu.png',
          width: radius * 2,
          height: radius * 2,
          fit: BoxFit.cover,
        ),
      ),
    );
  }
}
