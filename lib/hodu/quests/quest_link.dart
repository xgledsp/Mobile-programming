import '../../quest_data.dart';
import '../knowledge/kb_entry.dart';
import '../text_match.dart';
import 'quest_context.dart';

// ================================================================
// QUEST LINKS - "Open quest: 기숙사 입주 →" in Hodu's answers
// ================================================================
//
// Online:  the AI ends its answer with a tag like [quest:dorm].
//          extractQuestLink() removes the tag from the text and keeps the
//          id - but only if that quest really exists (the AI could invent
//          an id).
// Offline: questForEntry() finds the user's quest whose name matches the
//          keywords of the knowledge-base answer, e.g. a quest called
//          "기숙사 입주" matches the dorm check-in answer.
// ================================================================

class LinkedText {
  final String text;
  final String? questId;

  const LinkedText(this.text, this.questId);
}

final RegExp _questTag =
    RegExp(r'\[\s*quest\s*:\s*([A-Za-z0-9_-]+)\s*\]', caseSensitive: false);

/// Removes every [quest:ID] tag from [answer]. The last tag whose id is a
/// real quest in [quests] becomes the link.
LinkedText extractQuestLink(String answer, QuestContext quests) {
  String? questId;
  for (final RegExpMatch m in _questTag.allMatches(answer)) {
    final String id = m.group(1)!;
    if (quests.byId(id) != null) {
      questId = id;
    }
  }
  final String clean = answer
      .replaceAll(_questTag, '')
      .replaceAll(RegExp(r'[ \t]+\n'), '\n')
      .replaceAll(RegExp(r'\n{3,}'), '\n\n')
      .trim();
  return LinkedText(clean, questId);
}

/// The user's quest that best matches a knowledge-base answer, or null.
/// Unfinished quests win over finished ones (the user still needs them).
Quest? questForEntry(KbEntry entry, QuestContext quests) {
  Quest? best;
  int bestScore = 0;
  for (final Quest q in quests.all) {
    final String name = TextMatch.normalize('${q.title} ${q.titleKo}');
    final int hits = TextMatch.countKeywords(name, entry.keywords);
    if (hits == 0) {
      continue;
    }
    final int score = hits * 2 + (q.done ? 0 : 1);
    if (score > bestScore) {
      best = q;
      bestScore = score;
    }
  }
  return best;
}
