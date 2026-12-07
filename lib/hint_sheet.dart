import 'package:flutter/material.dart';
import 'word_data.dart';
import 'dart:math' as math;
import 'app_theme.dart';

/// Opens the "Hodu's Hint" bottom sheet for the word quiz.
/// Hints unlock step by step: meaning -> first syllable -> full spelling.
/// [onHintUsed] is called with the new count every time a hint is unlocked.
void showHintSheet(
  BuildContext context, {
  required QuizWord word,
  required int hintsUsed,
  required void Function(int) onHintUsed,
}) {
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.white,
    showDragHandle: true, // Small gray bar at the top of the sheet
    isScrollControlled: true, // Let the sheet grow taller when needed
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (BuildContext context) => _HintSheet(
      word: word,
      hintsUsed: hintsUsed,
      onHintUsed: onHintUsed,
    ),
  );
}

class _HintSheet extends StatefulWidget {
  final QuizWord word;
  final int hintsUsed;
  final void Function(int) onHintUsed;

  const _HintSheet({
    required this.word,
    required this.hintsUsed,
    required this.onHintUsed,
  });

  @override
  State<_HintSheet> createState() => _HintSheetState();
}

class _HintSheetState extends State<_HintSheet> {
  // How many hint steps are unlocked (1 to 3).
  late int _level;

  @override
  void initState() {
    super.initState();
    // At least the first hint is shown when the sheet opens.
    // If hints were already used, continue from there.
    _level = math.max(1, widget.hintsUsed);
    // Tell the quiz page after this frame is drawn (not during build).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.onHintUsed(_level);
    });
  }

  void _nextHint() {
    if (_level >= 3) return; // Already at the last hint
    setState(() {
      _level += 1;
    });
    widget.onHintUsed(_level);
  }

  /// Top row: Hodu avatar, title, progress text and close button.
  Widget _buildHeader() {
    return Row(
      children: [
        const CircleAvatar(
          radius: 22,
          backgroundColor: softBlue,
          child: Text('🌱', style: TextStyle(fontSize: 22)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                langOnly("Hodu's Hint", '호두의 힌트'),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: darkText,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                isKoreanMode
                    ? '힌트 3개 중 $_level개 열림'
                    : '호두의 힌트 · Hint $_level of 3 unlocked',
                style: const TextStyle(fontSize: 12, color: lightText),
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: bi('Close', '닫기'),
          icon: const Icon(Icons.close, size: 20, color: lightText),
          style: IconButton.styleFrom(backgroundColor: bgColor),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }

  /// Three-part progress bar: Meaning / First syllable / Full spelling.
  /// Unlocked steps are blue, locked steps are gray.
  Widget _buildProgressBar() {
    final List<String> labels = [
      bi('Meaning', '뜻', sep: '\n'),
      bi('First syllable', '첫 글자', sep: '\n'),
      bi('Full spelling', '전체 철자', sep: '\n'),
    ];
    return Row(
      children: List.generate(3, (int i) {
        // Step i is unlocked when it is below the current level.
        final bool unlocked = i < _level;
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: i == 2 ? 0 : 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 4,
                  decoration: BoxDecoration(
                    color: unlocked ? primaryBlue : borderGray,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  labels[i],
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: unlocked ? FontWeight.bold : FontWeight.normal,
                    color: unlocked ? primaryBlue : lightText,
                  ),
                ),
              ],
            ),
          ),
        );
      }),
    );
  }

  /// Card for one unlocked hint: small label on top, big text below.
  /// The newest hint is highlighted with a light blue background.
  Widget _buildHintCard({
    required String label,
    required String content,
    required bool highlight,
  }) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: highlight ? softBlue : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: highlight ? primaryBlue.withValues(alpha: 0.3) : borderGray,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.8,
              color: highlight ? primaryBlue : lightText,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            content,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: darkText,
            ),
          ),
        ],
      ),
    );
  }

  /// Locked preview of the next hint. Hidden after all hints are open.
  Widget _buildLockedCard() {
    // Text for the hint that opens next (level 1 -> 2, or level 2 -> 3).
    final String title = _level == 1
        ? bi('Next: Reveal the first syllable', '다음: 첫 글자 보기', sep: '\n')
        : bi('Next: Reveal the full spelling', '다음: 전체 철자 보기', sep: '\n');
    final String subtitle = _level == 1
        ? bi('Shows the first block, e.g. 학 / 하 / 한',
            '첫 번째 글자를 보여줘요. 예) 학 / 하 / 한',
            sep: '\n')
        : bi('Shows every letter (jamo) of the word',
            '단어의 모든 자모를 보여줘요',
            sep: '\n');

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderGray),
      ),
      child: Row(
        children: [
          const CircleAvatar(
            radius: 16,
            backgroundColor: Colors.white,
            child: Icon(Icons.lock, size: 16, color: lightText),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: darkText,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(fontSize: 11, color: lightText),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(),
          const SizedBox(height: 16),
          _buildProgressBar(),
          const SizedBox(height: 16),
          // Hint 1: meaning
          _buildHintCard(
            label: bi('Meaning', '뜻'),
            content: widget.word.meaning,
            highlight: _level == 1,
          ),

          // Hint 2: first syllable (학교 -> 학)
          if (_level >= 2)
            _buildHintCard(
              label: bi('First syllable', '첫 글자'),
              content: widget.word.hangul.substring(0, 1),
              highlight: _level == 2,
            ),

          // Hint 3: full spelling in jamo (ㅎ ㅏ ㄱ ㄱ ㅛ)
          if (_level >= 3)
            _buildHintCard(
              label: bi('Full spelling', '전체 철자'),
              content: widget.word.jamo.join(' '),
              highlight: _level == 3,
            ),

          // Locked preview of the next hint
          if (_level < 3) _buildLockedCard(),

          const SizedBox(height: 16),

          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: OutlinedButton.icon(
              onPressed: _level < 3 ? _nextHint : null,
              icon: const Icon(Icons.lightbulb_outline, size: 20),
              label: Text(
                // Show a different text when every hint is open.
                _level < 3
                    ? bi('Next hint', '다음 힌트')
                    : bi('All hints used', '힌트를 모두 썼어요'),
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: primaryBlue, 
                side: BorderSide(
                  color: _level < 3 ? primaryBlue : borderGray,
                  width: 1.5,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius:
                      BorderRadius.circular(22), 
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
