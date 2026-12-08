import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_theme.dart';
import 'culture_quiz_data.dart';
import 'profile/profile_store.dart';

// ================================================================
// CULTURE COACH  —  한국 문화·예절 퀴즈
// ================================================================
//
// Offline quiz over [cultureQuestions] (no API key). Each question is
// asked once, in random order. Progress (which questions were answered
// and whether correctly) is saved per account under
// 'culture_quiz_v1_<accountStorageId>', so it survives app restarts.
// When every question is answered the user is told and can start again.
// ================================================================

class CulturePage extends StatefulWidget {
  const CulturePage({super.key});

  @override
  State<CulturePage> createState() => _CulturePageState();
}

class _CulturePageState extends State<CulturePage> {
  static const String _keyPrefix = 'culture_quiz_v1_';

  /// Question id -> answered correctly?
  final Map<String, bool> _results = {};

  /// Unanswered questions in the order they will be asked.
  List<CultureQuestion> _queue = [];

  int? _selected;
  bool _loading = true;
  String? _loadedAccount;

  CultureQuestion? get _current => _queue.isEmpty ? null : _queue.first;
  bool get _answered => _selected != null;
  int get _correctCount => _results.values.where((bool v) => v).length;
  int get _wrongCount => _results.length - _correctCount;

  String _key() => '$_keyPrefix${ProfileStore.instance.accountStorageId}';

  @override
  void initState() {
    super.initState();
    ProfileStore.instance.profile.addListener(_onProfileChanged);
    _load();
  }

  @override
  void dispose() {
    ProfileStore.instance.profile.removeListener(_onProfileChanged);
    super.dispose();
  }

  void _onProfileChanged() {
    if (ProfileStore.instance.accountStorageId != _loadedAccount) _load();
  }

  Future<void> _load() async {
    final String account = ProfileStore.instance.accountStorageId;
    final Map<String, bool> loaded = {};
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final String? raw = prefs.getString(_key());
      if (raw != null) {
        final Object? json = jsonDecode(raw);
        if (json is Map<String, dynamic>) {
          json.forEach((String id, dynamic v) {
            if (v is bool) loaded[id] = v;
          });
        }
      }
    } catch (e) {
      debugPrint('Could not read culture quiz progress: $e');
    }
    if (!mounted) return;
    setState(() {
      _loadedAccount = account;
      _results
        ..clear()
        ..addAll(loaded);
      _rebuildQueue();
      _selected = null;
      _loading = false;
    });
  }

  Future<void> _save() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key(), jsonEncode(_results));
    } catch (e) {
      debugPrint('Could not save culture quiz progress: $e');
    }
  }

  void _rebuildQueue() {
    _queue = cultureQuestions
        .where((CultureQuestion q) => !_results.containsKey(q.id))
        .toList()
      ..shuffle(Random());
  }

  void _choose(int index) {
    final CultureQuestion? q = _current;
    if (q == null || _answered) return;
    setState(() {
      _selected = index;
      _results[q.id] = index == q.answer;
    });
    _save();
  }

  void _next() {
    setState(() {
      _queue.removeAt(0);
      _selected = null;
    });
    if (_queue.isEmpty) _showFinishedDialog();
  }

  /// Starts again. [wrongOnly]: keep correct answers, retry only wrong ones.
  void _restart({bool wrongOnly = false}) {
    setState(() {
      if (wrongOnly) {
        _results.removeWhere((String _, bool correct) => !correct);
      } else {
        _results.clear();
      }
      _rebuildQueue();
      _selected = null;
    });
    _save();
  }

  Future<void> _showFinishedDialog() async {
    final bool? again = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        icon: const Icon(Icons.emoji_events, color: tileOrange, size: 40),
        title: Text(bi('All done!', '모든 문제 완료!', sep: '\n'),
            textAlign: TextAlign.center),
        content: Text(
          _finishedMessage(),
          textAlign: TextAlign.center,
          style: const TextStyle(height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(bi('Later', '나중에')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: primaryBlue),
            child: Text(bi('Try again', '다시 풀기')),
          ),
        ],
      ),
    );
    if (again == true) _restart();
  }

  String _finishedMessage() => bi(
        "Sorry, you've solved every question. Would you like to try the ones you've solved again?",
        '아쉽지만 모든 문제를 다 푸셨어요.\n지금까지 푸셨던 문제를 다시 풀어볼까요?',
        sep: '\n\n',
      );

  // ---------------------------------------------------------------
  // UI
  // ---------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppLanguage>(
      valueListenable: appLanguage,
      builder: (BuildContext context, AppLanguage _, Widget? __) => Scaffold(
        backgroundColor: bgColor,
        body: SafeArea(
          child: ResponsiveLayout(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : SingleChildScrollView(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildHeader(),
                        const SizedBox(height: 16),
                        _buildProgress(),
                        const SizedBox(height: 20),
                        if (_current == null)
                          _buildFinished()
                        else
                          _buildQuestion(_current!),
                      ],
                    ),
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                langOnly('Culture Coach', '문화 코치'),
                style: const TextStyle(
                    fontSize: 28, fontWeight: FontWeight.w800, color: darkText),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: primaryBlue.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(bi('Quiz Mode', '퀴즈 모드'),
                  style: const TextStyle(
                      color: primaryBlue,
                      fontSize: 12,
                      fontWeight: FontWeight.bold)),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          langOnly('Korean culture & etiquette quiz · 한국 문화·예절 퀴즈',
              '한국 문화·예절 퀴즈'),
          style: const TextStyle(fontSize: 13, color: lightText),
        ),
      ],
    );
  }

  Widget _buildProgress() {
    final int total = cultureQuestions.length;
    final int done = _results.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text('$done / $total',
                style: const TextStyle(
                    fontWeight: FontWeight.bold, color: darkText)),
            const Spacer(),
            const Icon(Icons.check_circle, size: 16, color: Colors.green),
            const SizedBox(width: 4),
            Text('$_correctCount',
                style: const TextStyle(color: darkText, fontSize: 13)),
            const SizedBox(width: 12),
            Icon(Icons.cancel, size: 16, color: Colors.red.shade400),
            const SizedBox(width: 4),
            Text('$_wrongCount',
                style: const TextStyle(color: darkText, fontSize: 13)),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: total == 0 ? 0 : done / total,
            minHeight: 8,
            backgroundColor: borderGray,
            color: primaryBlue,
          ),
        ),
      ],
    );
  }

  Widget _buildQuestion(CultureQuestion q) {
    final bool isLast = _queue.length == 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: borderGray),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.auto_awesome, color: primaryBlue, size: 18),
                  const SizedBox(width: 6),
                  Text(bi(q.category.$1, q.category.$2),
                      style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: primaryBlue,
                          fontSize: 13)),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                bi(q.question.$1, q.question.$2, sep: '\n'),
                style: const TextStyle(
                    fontSize: 16,
                    height: 1.5,
                    color: darkText,
                    fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        for (int i = 0; i < q.options.length; i++) ...[
          _buildOption(q, i),
          const SizedBox(height: 12),
        ],
        if (_answered) ...[
          const SizedBox(height: 4),
          _buildExplanation(q),
        ],
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          height: 56,
          child: ElevatedButton(
            onPressed: _answered ? _next : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryBlue,
              foregroundColor: Colors.white,
              disabledBackgroundColor: borderGray,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            child: Text(
              _answered
                  ? '${isLast ? bi('See results', '결과 보기', sep: ' ') : bi('Next question', '다음 문제', sep: ' ')} →'
                  : bi('Choose an answer', '답을 골라주세요', sep: ' '),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildOption(CultureQuestion q, int index) {
    const List<String> labels = ['A', 'B', 'C', 'D', 'E'];
    final bool isCorrect = index == q.answer;
    final bool isChosen = index == _selected;

    Color border = borderGray;
    Color fill = Colors.white;
    Color badge = bgColor;
    Color badgeText = lightText;
    IconData? trailing;
    Color? trailingColor;

    if (_answered && isCorrect) {
      border = Colors.green;
      fill = Colors.green.withValues(alpha: 0.08);
      badge = Colors.green;
      badgeText = Colors.white;
      trailing = Icons.check_circle;
      trailingColor = Colors.green;
    } else if (_answered && isChosen) {
      border = Colors.red.shade400;
      fill = Colors.red.withValues(alpha: 0.06);
      badge = Colors.red.shade400;
      badgeText = Colors.white;
      trailing = Icons.cancel;
      trailingColor = Colors.red.shade400;
    }

    return Material(
      color: fill,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: _answered ? null : () => _choose(index),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
                color: border, width: border == borderGray ? 1 : 2),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(color: badge, shape: BoxShape.circle),
                alignment: Alignment.center,
                child: Text(labels[index],
                    style: TextStyle(
                        color: badgeText,
                        fontSize: 12,
                        fontWeight: FontWeight.bold)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  bi(q.options[index].$1, q.options[index].$2, sep: '\n'),
                  style: const TextStyle(
                      fontSize: 14, color: darkText, height: 1.4),
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: 8),
                Icon(trailing, color: trailingColor, size: 20),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildExplanation(CultureQuestion q) {
    final bool correct = _selected == q.answer;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: softBlue,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            correct
                ? bi('Correct! 🎉', '정답이에요! 🎉')
                : bi('Not quite!', '아쉬워요!'),
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 15,
              color: correct ? Colors.green.shade700 : Colors.red.shade400,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            bi(q.explanation.$1, q.explanation.$2, sep: '\n'),
            style: const TextStyle(fontSize: 14, height: 1.5, color: darkText),
          ),
        ],
      ),
    );
  }

  Widget _buildFinished() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderGray),
      ),
      child: Column(
        children: [
          const Icon(Icons.emoji_events, color: tileOrange, size: 56),
          const SizedBox(height: 12),
          Text(
            _finishedMessage(),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 15, height: 1.5, color: darkText),
          ),
          const SizedBox(height: 16),
          Text(
            bi('Score: $_correctCount / ${cultureQuestions.length}',
                '점수: $_correctCount / ${cultureQuestions.length}'),
            style: const TextStyle(
                fontSize: 18, fontWeight: FontWeight.w800, color: primaryBlue),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton.icon(
              onPressed: _restart,
              icon: const Icon(Icons.refresh),
              label: Text(bi('Solve all again', '전체 다시 풀기'),
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.bold)),
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryBlue,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
          if (_wrongCount > 0) ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: OutlinedButton(
                onPressed: () => _restart(wrongOnly: true),
                style: OutlinedButton.styleFrom(
                  foregroundColor: primaryBlue,
                  side: const BorderSide(color: primaryBlue),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                child: Text(
                  bi('Retry wrong answers ($_wrongCount)',
                      '틀린 문제만 다시 풀기 ($_wrongCount)'),
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
