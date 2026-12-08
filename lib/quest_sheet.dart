import 'package:flutter/material.dart';
import 'app_theme.dart';
import 'quest_data.dart';
import 'quest_icons.dart';

/// Opens the sheet to create a new quest, or to edit [quest] if one is given.
/// Returns the saved quest, or null if the user closed the sheet.
Future<Quest?> showQuestSheet(
  BuildContext context, {
  Quest? quest,
  bool isReturn = false, // true on the Return tab: shows the time group picker
  String? phase, // Time group picked in advance (e.g. "+ Add" in a group)
}) {
  return showModalBottomSheet<Quest>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (BuildContext context) =>
        _QuestSheet(quest: quest, isReturn: isReturn, initialPhase: phase),
  );
}

class _QuestSheet extends StatefulWidget {
  final Quest? quest; // null = create a new quest
  final bool isReturn;
  final String? initialPhase;
  const _QuestSheet({this.quest, this.isReturn = false, this.initialPhase});

  @override
  State<_QuestSheet> createState() => _QuestSheetState();
}

/// The longest a quest title may be, in characters.
const int maxQuestTitleLength = 50;

class _QuestSheetState extends State<_QuestSheet> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _titleKoController = TextEditingController();
  String _iconKey = 'flag';
  String _phase = 'anytime';
  String? _error; // Shown under the title box when it is empty

  bool get _isEditing => widget.quest != null;

  @override
  void initState() {
    super.initState();
    // Edit: the quest's own group. "+ Add" in a group: that group.
    _phase = widget.quest?.phase ?? widget.initialPhase ?? 'anytime';
    final Quest? quest = widget.quest;
    if (quest != null) {
      // Edit: start with the quest's current values.
      _titleController.text = quest.title;
      _titleKoController.text = quest.titleKo;
      _iconKey = quest.iconKey;
    }
  }

  @override
  void dispose() {
    // Free the text boxes when the sheet closes.
    _titleController.dispose();
    _titleKoController.dispose();
    super.dispose();
  }

  /// Checks the title, builds the quest and closes the sheet with it.
  void _save() {
    final String title = _titleController.text.trim();
    if (title.isEmpty) {
      setState(() => _error = bi('Please enter a quest title', '퀘스트 제목을 입력해 주세요'));
      return;
    }
    final String titleKo = _titleKoController.text.trim();
    if (title.length > maxQuestTitleLength ||
        titleKo.length > maxQuestTitleLength) {
      setState(() => _error = bi(
          'Quest titles can be at most $maxQuestTitleLength characters',
          '퀘스트 제목은 최대 $maxQuestTitleLength자까지 입력할 수 있어요'));
      return;
    }

    final Quest? old = widget.quest;
    final Quest saved = Quest(
      // When editing, keep the same id and done state.
      id: old?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
      title: title,
      titleKo: titleKo,
      iconKey: _iconKey,
      phase: _phase,
      done: old?.done ?? false,
    );
    Navigator.of(context).pop(saved);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      // Extra bottom space so the keyboard does not cover the sheet.
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        20 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _isEditing ? bi('Edit quest', '퀘스트 수정') : bi('New quest', '새 퀘스트'),
              style: const TextStyle(
                  fontSize: 18, fontWeight: FontWeight.w800, color: darkText),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _titleController,
              maxLength: maxQuestTitleLength,
              decoration: InputDecoration(
                labelText: bi('Title (English)', '제목 (영어)'),
                hintText: langOnly('e.g. Get a T-money card', '예: Get a T-money card'),
                errorText: _error,
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
              // Hide the error as soon as the user starts typing.
              onChanged: (_) {
                if (_error != null) setState(() => _error = null);
              },
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _titleKoController,
              maxLength: maxQuestTitleLength,
              decoration: InputDecoration(
                labelText: bi('Title (Korean, optional)', '한국어 제목 (선택)'),
                hintText: '예: 교통카드 만들기',
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              bi('Icon', '아이콘'),
              style: const TextStyle(
                  fontSize: 13, fontWeight: FontWeight.bold, color: darkText),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final String key in questIcons.keys) _buildIconChoice(key),
              ],
            ),
            if (widget.isReturn) ...[
              const SizedBox(height: 16),
              Text(
                bi('When', '언제 할까요?'),
                style: const TextStyle(
                    fontSize: 13, fontWeight: FontWeight.bold, color: darkText),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final String p in returnPhases)
                    ChoiceChip(
                      avatar: Icon(phaseIcons[p], size: 16),
                      label: Text(phaseTitles[p] ?? p),
                      showCheckmark: false,
                      selected: _phase == p,
                      onSelected: (_) => setState(() => _phase = p),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryBlue,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                child: Text(
                  _isEditing ? bi('Save', '저장') : bi('Add quest', '추가'),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// One icon the user can pick. The picked one is blue.
  Widget _buildIconChoice(String key) {
    final bool selected = key == _iconKey;
    return GestureDetector(
      onTap: () => setState(() => _iconKey = key),
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: selected ? primaryBlue : softBlue,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(
          questIcons[key],
          color: selected ? Colors.white : primaryBlue,
          size: 22,
        ),
      ),
    );
  }
}
