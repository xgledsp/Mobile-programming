import 'package:flutter/material.dart';
import 'app_theme.dart';
import 'profile/profile_store.dart';
import 'quiz_session.dart';
import 'word_data.dart';

class FarewellPage extends StatelessWidget {
  final int? daysInKorea; // Arrival day to return day. Null if a date is missing.
  final int questsDone; // Arrival + return quests that are done
  final int questsTotal; // All arrival + return quests

  const FarewellPage({
    super.key,
    this.daysInKorea,
    this.questsDone = 0,
    this.questsTotal = 0,
  });

  @override
  Widget build(BuildContext context) {
    // The user's name from the profile (empty if not set).
    final String name = ProfileStore.instance.profile.value.name;
    // Different words the user guessed right in the Word Quiz.
    final int wordsLearned = QuizSession.instance.history
        .where((ReviewEntry e) => e.solved)
        .map((ReviewEntry e) => e.word.hangul)
        .toSet()
        .length;

    return Scaffold(
      backgroundColor: primaryBlue,
      body: SafeArea(
        child: ResponsiveLayout(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Spacer(),
                Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.flight_takeoff, size: 72, color: Colors.white),
                ),
                const SizedBox(height: 30),

                Text(
                  name.isEmpty ? 'See you again!' : 'See you again, $name!',
                  style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                const Text(
                  '또 만나요!',
                  style: TextStyle(fontSize: 16, color: Colors.white70),
                ),
                const SizedBox(height: 40),

                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    "Here's our journey together · 우리의 여정은 이랬어요",
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                ),
                const SizedBox(height: 12),

                Container(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _buildStat(daysInKorea == null ? '-' : '$daysInKorea', 'Days in\nKorea'),
                      Container(height: 40, width: 1, color: borderGray),
                      _buildStat('$questsDone/$questsTotal', 'Quests\ncompleted'),
                      Container(height: 40, width: 1, color: borderGray),
                      _buildStat('$wordsLearned', 'Words\nlearned'),
                    ],
                  ),
                ),

                const Spacer(),

                SizedBox(
                  width: double.infinity,
                  height: 56,
                  // Goes back to the screen that opened Farewell.
                  child: ElevatedButton.icon(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.arrow_back, size: 20),
                    label: const Text(
                      'Back · 돌아가기',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: primaryBlue,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStat(String value, String label) {
    return Column(
      children: [
        Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: darkText)),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(fontSize: 12, color: lightText), textAlign: TextAlign.center),
      ],
    );
  }
}