import 'package:flutter/material.dart';
import 'app_theme.dart';
import 'hodu/ai_responder.dart';
import 'hodu/chat_controller.dart';
import 'hodu/ai_client.dart';
import 'hodu/ai_client_factory.dart';
import 'hodu/hodu_config.dart';
import 'hodu/chat_message.dart';
import 'hodu/guarded_responder.dart';
import 'hodu/history/chat_history_page.dart';
import 'hodu/history/chat_history_store.dart';
import 'hodu/history/chat_session.dart';
import 'hodu/hodu_responder.dart';
import 'hodu/hybrid_responder.dart';
import 'hodu/knowledge/knowledge_base.dart';
import 'hodu/knowledge_responder.dart';
import 'hodu/quests/quest_context.dart';
import 'hodu/quests/quest_focus.dart';
import 'profile/profile_store.dart';
import 'quest_data.dart';
import 'services/connectivity_service.dart';

// ================================================================
// HODU CHAT PAGE
// ================================================================
//
// The screen only shows what the ChatController holds:
//
//   ChatController  --notifyListeners()-->  ListenableBuilder  --> bubbles
//
// The "brain" (HoduResponder) can be passed in from outside (tests).
// Otherwise:
//   AI key set  -> HybridResponder: AI online, knowledge base offline
//   no AI key   -> KnowledgeResponder: knowledge base only
// Every brain sits behind the GuardedResponder (topic guard).
//
// History: every change is saved as a ChatSession (ChatHistoryStore).
// When the page opens, the last chat is continued. "New Chat" starts an
// empty chat (the old one stays in History), "History" opens the list.
// ================================================================

class CharacterChatPage extends StatefulWidget {
  final AppLanguage language;

  /// Optional brain for Hodu (used by tests and later steps).
  final HoduResponder? responder;

  const CharacterChatPage({
    super.key,
    this.language = AppLanguage.english,
    this.responder,
  });

  @override
  State<CharacterChatPage> createState() => _CharacterChatPageState();
}

class _CharacterChatPageState extends State<CharacterChatPage> {
  late final ChatController _chat;
  late ChatSession _session;

  /// The user's quests (banner + "Open quest" buttons). Reloaded after
  /// every answer, because quests change on the Quests tab.
  QuestContext _quests = QuestContext.empty;
  AiClient? _client;
  HybridResponder? _hybrid;
  final TextEditingController _input = TextEditingController();
  final ScrollController _scroll = ScrollController();

  bool get _isKorean => widget.language == AppLanguage.korean;

  /// Same rule as [bi] in app_theme.dart, but follows this page's own
  /// [CharacterChatPage.language]: "English · 한국어" / "한국어".
  String _bi(String en, String ko, {String sep = ' · '}) =>
      _isKorean ? ko : '$en$sep$ko';

  @override
  void initState() {
    super.initState();
    _chat = ChatController(
      // The guard always runs first, whatever brain is behind it.
      responder: GuardedResponder(
        inner: widget.responder ?? _defaultBrain(),
        language: widget.language,
      ),
    );
    _session = ChatSession.start(DateTime.now());
    _chat.addHoduMessage(_greeting());
    // Every time the chat changes, scroll down to the newest message
    // and save the chat.
    _chat.addListener(_scrollToBottom);
    _chat.addListener(_saveSession);
    // Rebuild the send button when the text field becomes empty / not empty.
    _input.addListener(() => setState(() {}));
    _continueLastChat();
    _refreshQuests();
    _chat.addListener(_refreshQuestsAfterAnswer);
  }

  // ------------------------------------------------------------ quests

  Future<void> _refreshQuests() async {
    final QuestContext quests = await QuestContext.load();
    if (mounted) {
      setState(() => _quests = quests);
    }
  }

  void _refreshQuestsAfterAnswer() {
    if (!_chat.isTyping) {
      _refreshQuests();
    }
  }

  /// "Open quest": close the chat and show the quest on the Quests tab.
  void _openQuest(String questId) {
    QuestFocus.instance.open(questId);
    Navigator.of(context).popUntil((Route<dynamic> route) => route.isFirst);
  }

  // ------------------------------------------------------------ history

  /// Opens the chat that was open last time, if it still exists.
  Future<void> _continueLastChat() async {
    final String? id = await ChatHistoryStore.instance.currentId();
    final ChatSession? last =
        id == null ? null : await ChatHistoryStore.instance.byId(id);
    if (!mounted || last == null || _session.hasUserMessages) {
      return; // nothing saved, or the user already started typing
    }
    _openSession(last);
  }

  void _openSession(ChatSession session) {
    if (_chat.replaceMessages(session.messages)) {
      _session = session;
      ChatHistoryStore.instance.setCurrentId(session.id);
    }
  }

  /// Saves the chat after every change (not while Hodu is still typing).
  void _saveSession() {
    if (_chat.isTyping) {
      return;
    }
    _session = _session.withMessages(_chat.messages, DateTime.now());
    if (_session.hasUserMessages) {
      ChatHistoryStore.instance.save(_session);
      ChatHistoryStore.instance.setCurrentId(_session.id);
    }
  }

  /// "New Chat": the current chat stays in History, an empty one starts.
  void _startNewChat() {
    if (_chat.isTyping) {
      return;
    }
    final bool hadQuestions = _session.hasUserMessages;
    _session = ChatSession.start(DateTime.now());
    _chat.replaceMessages(const []);
    _chat.addHoduMessage(_greeting());
    ChatHistoryStore.instance.setCurrentId(null);
    if (hadQuestions) {
      _showSnack(_bi('New chat started. The previous one is saved in History.',
          '새 대화를 시작했어요. 이전 대화는 기록에 저장됐어요.',
          sep: '\n'));
    }
  }

  Future<void> _openHistory() async {
    final String? chosenId = await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(
        builder: (_) => ChatHistoryPage(
          language: widget.language,
          currentSessionId: _session.hasUserMessages ? _session.id : null,
          questTitle: (String id) => _quests.byId(id)?.titleKo,
        ),
      ),
    );
    if (!mounted) {
      return;
    }
    if (chosenId != null && chosenId != _session.id) {
      final ChatSession? chosen =
          await ChatHistoryStore.instance.byId(chosenId);
      if (chosen != null && mounted) {
        _openSession(chosen);
      }
      return;
    }
    // The open chat may have been deleted on the History page.
    if (_session.hasUserMessages &&
        await ChatHistoryStore.instance.byId(_session.id) == null) {
      if (mounted) {
        _startNewChat();
      }
    }
  }

  void _showSnack(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  /// AI with automatic offline fallback when a key (or proxy) is
  /// configured, otherwise only the offline knowledge base.
  HoduResponder _defaultBrain() {
    final KnowledgeResponder offline = KnowledgeResponder(
      language: widget.language,
      loadQuests: QuestContext.load,
    );
    final HoduConfig config = HoduConfig.fromEnvironment();
    if (!config.isAiEnabled) {
      return offline;
    }
    _client = createAiClient(config);
    _hybrid = HybridResponder(
      online: AiResponder(
        client: _client!,
        language: widget.language,
        knowledgeBase: const KnowledgeBase(),
        loadQuests: QuestContext.load,
      ),
      offline: offline,
    );
    return _hybrid!;
  }

  /// "Online" in the header: the AI is available and the last request
  /// did not fail because of the network. Tests that pass their own
  /// responder are treated as online.
  bool get _isOnline =>
      widget.responder != null || (_hybrid?.isOnline.value ?? false);

  @override
  void dispose() {
    _client?.close();
    _hybrid?.dispose();
    _chat.removeListener(_scrollToBottom);
    _chat.removeListener(_saveSession);
    _chat.removeListener(_refreshQuestsAfterAnswer);
    _chat.dispose();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  /// Uses the name from Edit profile when there is one.
  String _greeting() {
    final String name = ProfileStore.instance.profile.value.firstName;
    final String ko =
        '안녕하세요${name.isEmpty ? '' : ', $name님'}! 저는 호두예요. 비자, 기숙사, 은행, '
        '학교 생활 등 한국 생활에 대해 무엇이든 물어보세요.';
    final String en =
        "Hi${name.isEmpty ? '' : ' $name'}! I'm Hodu (호두). Ask me anything about life "
        'in Korea — visas, dorms, banks, school notices and more.';
    return _bi(en, ko, sep: '\n\n');
  }

  bool get _canSend => _input.text.trim().isNotEmpty && !_chat.isTyping;

  void _send() {
    if (!_canSend) {
      return;
    }
    final String text = _input.text;
    _input.clear();
    _chat.send(text);
  }

  void _scrollToBottom() {
    // Wait until the new bubble is drawn, then scroll to it.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) {
        return;
      }
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  // ---------------------------------------------------------------- build
  //
  //  ┌ Header ......... back, Hodu avatar + name + status, History, New Chat
  //  ├ Disclaimer ..... "AI can make mistakes · check official sources"
  //  ├ Banner ......... "Hodu remembers ✓ … — now on …"
  //  ├ Messages ....... Hodu: avatar + white bubble, user: light-blue bubble,
  //  │                  each with its time
  //  └ Input bar ...... text field + send button
  //
  // The page lives inside the Home tab, so the bottom navigation bar of
  // the app stays visible under it (see MainScaffold).

  /// Light blue of the user's bubbles and the input area (Figma).
  static const Color _userBubble = Color(0xFFE6EFFA);

  HistoryStrings get _strings => HistoryStrings(korean: _isKorean);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        bottom: false,
        child: ResponsiveLayout(
          child: Column(
            children: [
              _buildHeader(),
              _buildDisclaimer(),
              // Shown while there is no internet (ConnectivityService) or the
              // last AI request failed because of the network.
              if (_hybrid != null)
                ListenableBuilder(
                  listenable: Listenable.merge(
                      [ConnectivityService.instance, _hybrid!.isOnline]),
                  builder: (BuildContext context, Widget? _) =>
                      ConnectivityService.instance.isOffline || !_hybrid!.isOnline.value
                          ? Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: _buildOfflineNotice(),
                            )
                          : const SizedBox.shrink(),
                ),
              _buildQuestBanner(),
              Expanded(
                child: ListenableBuilder(
                  listenable: _chat,
                  builder: (BuildContext context, Widget? _) => _buildMessageList(),
                ),
              ),
              _buildInputBar(),
            ],
          ),
        ),
      ),

    );
  }

  // ------------------------------------------------------------ header

  Widget _buildHeader() {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        // On narrow phones the buttons show only their icons.
        // English mode labels are longer ("History · 기록"), so they need
        // more room before the text is shown.
        final bool compact = constraints.maxWidth < (_isKorean ? 380 : 520);
        return Padding(
          padding: const EdgeInsets.fromLTRB(4, 8, 12, 4),
          child: Row(
            children: [
              IconButton(
                tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                icon: const Icon(Icons.arrow_back_ios_new, size: 20, color: darkText),
                onPressed: () => Navigator.of(context).maybePop(),
              ),
              const HoduAvatar(radius: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _isKorean ? '호두' : 'Hodu 호두',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 20, fontWeight: FontWeight.w800, color: darkText),
                    ),
                    ListenableBuilder(
                      listenable: Listenable.merge([_chat, if (_hybrid != null) _hybrid!.isOnline]),
                      builder: (BuildContext context, Widget? _) => _buildStatusText(),
                    ),
                  ],
                ),
              ),
              _headerButton(
                icon: Icons.history,
                label: _bi('History', '기록'),
                compact: compact,
                onPressed: _openHistory,
              ),
              const SizedBox(width: 6),
              _headerButton(
                icon: Icons.chat_bubble_outline,
                label: _bi('New Chat', '새 대화'),
                compact: compact,
                onPressed: _startNewChat,
              ),
            ],
          ),
        );
      },
    );
  }

  /// Light-blue pill button in the header ("History", "New Chat").
  Widget _headerButton({
    required IconData icon,
    required String label,
    required bool compact,
    required VoidCallback onPressed,
  }) {
    final ButtonStyle style = TextButton.styleFrom(
      foregroundColor: primaryBlue,
      backgroundColor: softBlue,
      padding: EdgeInsets.symmetric(horizontal: compact ? 8 : 12),
      minimumSize: const Size(36, 36),
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      shape: const StadiumBorder(),
    );
    if (compact) {
      return Tooltip(
        message: label,
        child: TextButton(onPressed: onPressed, style: style, child: Icon(icon, size: 18)),
      );
    }
    return TextButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 16),
      label: Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
      style: style,
    );
  }

  /// Small note in the header area: AI answers can be wrong.
  Widget _buildDisclaimer() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: borderGray),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.info_outline, size: 14, color: lightText),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  _bi('AI can make mistakes · check official sources',
                      'AI 답변은 틀릴 수 있어요 · 중요한 정보는 공식 기관에서 확인하세요',
                      sep: '\n'),
                  style: const TextStyle(fontSize: 11, color: lightText),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Orange notice while the AI cannot be reached (added by xgledsp).
  Widget _buildOfflineNotice() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 10,
      ),
      color: Colors.orange.shade50,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.wifi_off,
            size: 17,
            color: Colors.orange.shade900,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _bi('Hodu cannot reach the AI service. Check Wi-Fi or mobile data; the offline guide is still available.',
                  'AI 서비스에 연결할 수 없어요. Wi-Fi 또는 모바일 데이터를 확인해 주세요. 호두 오프라인 가이드는 계속 사용할 수 있어요.',
                  sep: '\n'),
              style: TextStyle(
                fontSize: 12,
                color: Colors.orange.shade900,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// "Typing..." / "Online" / "Offline mode" under Hodu's name.
  Widget _buildStatusText() {
    final (String text, Color color) = _chat.isTyping
        ? (_bi('Typing...', '입력 중...'), Colors.green.shade600)
        : _isOnline
            ? (_bi('Online', '온라인'), Colors.green.shade600)
            : (_bi('Offline mode', '오프라인 모드'), Colors.orange.shade800);
    return Text(text, style: TextStyle(fontSize: 12, color: color));
  }

  // ------------------------------------------------------------ messages

  Widget _buildMessageList() {
    final List<ChatMessage> messages = _chat.messages;
    // +1 for the typing bubble at the end.
    final int count = messages.length + (_chat.isTyping ? 1 : 0);

    return ListView.builder(
      controller: _scroll,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      itemCount: count,
      itemBuilder: (BuildContext context, int index) {
        if (index >= messages.length) {
          return const _TypingBubble();
        }
        final ChatMessage message = messages[index];
        return message.isUser ? _buildUserBubble(message) : _buildHoduBubble(message);
      },
    );
  }

  /// Hodu: avatar on the left, white bubble with a light border.
  Widget _buildHoduBubble(ChatMessage message) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const HoduAvatar(radius: 18),
          const SizedBox(width: 8),
          Flexible(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 420),
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: borderGray),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(message.text,
                      style: const TextStyle(fontSize: 15, height: 1.45, color: darkText)),
                  ..._questButton(message.questId),
                  const SizedBox(height: 8),
                  _buildMeta(message),
                ],
              ),
            ),
          ),
          const SizedBox(width: 24),
        ],
      ),
    );
  }

  /// User: light-blue bubble on the right.
  Widget _buildUserBubble(ChatMessage message) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16, left: 56),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Container(
            constraints: const BoxConstraints(maxWidth: 420),
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            decoration: BoxDecoration(
              color: _userBubble,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(message.text,
                    style: const TextStyle(fontSize: 15, height: 1.45, color: darkText)),
                const SizedBox(height: 8),
                _buildMeta(message),
              ],
            ),
          ),
          if (message.isFailed) _buildRetryRow(),
        ],
      ),
    );
  }

  /// Time under the text, e.g. "9:41 AM". Offline answers also say they
  /// come from Hodu's guide (AI answers are covered by the disclaimer).
  Widget _buildMeta(ChatMessage message) {
    final bool fromGuide = message.source == ReplySource.knowledgeBase;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(_strings.time(message.createdAt),
            style: const TextStyle(fontSize: 12, color: lightText)),
        if (fromGuide) ...[
          const Text('  ·  ', style: TextStyle(fontSize: 12, color: lightText)),
          const Icon(Icons.menu_book_outlined, size: 12, color: lightText),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              _bi("Hodu's guide · works offline", '호두 가이드 · 오프라인 가능', sep: '\n'),
              style: const TextStyle(fontSize: 12, color: lightText),
            ),
          ),
        ],
      ],
    );
  }

  /// "Open quest: 기숙사 입주 →" inside Hodu's bubble. Hidden when the
  /// quest was deleted in the meantime.
  List<Widget> _questButton(String? questId) {
    final Quest? quest = _quests.byId(questId);
    if (quest == null) {
      return const [];
    }
    return [
      const SizedBox(height: 12),
      Material(
        color: softBlue,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => _openQuest(quest.id),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                const Icon(Icons.flag_outlined, size: 18, color: primaryBlue),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${_bi('Open quest', '퀘스트 열기')}: ${quest.titleKo}',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: primaryBlue,
                    ),
                  ),
                ),
                const Icon(Icons.arrow_forward, size: 18, color: primaryBlue),
              ],
            ),
          ),
        ),
      ),
    ];
  }

  /// "Hodu remembers: ✓ 입국 준비 ✓ 휴대폰 개통 — now on 기숙사 입주".
  /// Tap it to open the current quest. Hidden when there are no quests.
  Widget _buildQuestBanner() {
    if (_quests.isEmpty) {
      return const SizedBox.shrink();
    }
    final List<Quest> done = _quests.completed;
    final Quest? now = _quests.current;
    // Only the last three finished quests fit on the banner.
    final List<Quest> shown =
        done.length > 3 ? done.sublist(done.length - 3) : done;
    final String more = done.length > 3 ? '+${done.length - 3} ' : '';
    final String checks = shown.map((Quest q) => '✓ ${q.titleKo}').join(' ');

    final String prefix = '${_bi('Hodu remembers', '호두가 기억해요')}: ';
    final String tail = now == null
        ? ' — ${_bi('all quests done!', '모든 퀘스트 완료!')}'
        : (_isKorean ? '지금: ${now.titleKo}' : 'now on · 지금: ${now.titleKo}');
    final String text = done.isEmpty
        ? '$prefix$tail'
        : '$prefix$more$checks${now == null ? tail : ' — $tail'}';

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Material(
        color: softBlue,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: now == null ? null : () => _openQuest(now.id),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.check, size: 18, color: primaryBlue),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    text,
                    style: const TextStyle(
                        fontSize: 13, height: 1.35, color: primaryBlue),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ------------------------------------------------------------ input

  Widget _buildInputBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      color: _userBubble,
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _input,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _send(),
              minLines: 1,
              maxLines: 4,
              decoration: InputDecoration(
                hintText: _isKorean ? '호두에게 메시지 입력' : 'Message Hodu... 메시지 입력',
                hintStyle: const TextStyle(color: lightText),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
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
          ),
          const SizedBox(width: 12),
          ListenableBuilder(
            listenable: _chat,
            builder: (BuildContext context, Widget? _) => IconButton.filled(
              tooltip: _bi('Send', '보내기'),
              onPressed: _canSend ? _send : null,
              style: IconButton.styleFrom(
                backgroundColor: primaryBlue,
                disabledBackgroundColor: borderGray,
                fixedSize: const Size(54, 54),
              ),
              icon: const Icon(Icons.arrow_upward, color: Colors.white, size: 24),
            ),
          ),
        ],
      ),
    );
  }

  /// Shown under a user message that Hodu could not answer.
  Widget _buildRetryRow() {
    return TextButton.icon(
      onPressed: _chat.isTyping ? null : _chat.retryFailed,
      icon: Icon(Icons.refresh, size: 16, color: Colors.red.shade700),
      label: Text(
        _bi('Not answered · Tap to retry', '전송 실패 · 다시 시도'),
        style: TextStyle(fontSize: 12, color: Colors.red.shade700),
      ),
    );
  }
}

/// "Hodu is typing": avatar + bubble with three blinking dots.
class _TypingBubble extends StatefulWidget {
  const _TypingBubble();

  @override
  State<_TypingBubble> createState() => _TypingBubbleState();
}

class _TypingBubbleState extends State<_TypingBubble> with SingleTickerProviderStateMixin {
  late final AnimationController _animation = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat();

  @override
  void dispose() {
    _animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const HoduAvatar(radius: 18),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: borderGray),
            ),
            child: AnimatedBuilder(
              animation: _animation,
              builder: (BuildContext context, Widget? _) {
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List<Widget>.generate(3, (int i) {
                    // Each dot lights up a bit after the previous one.
                    final bool lit = (_animation.value * 3 - i) % 3 < 1;
                    return Container(
                      width: 7,
                      height: 7,
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      decoration: BoxDecoration(
                        color: lit ? primaryBlue : borderGray,
                        shape: BoxShape.circle,
                      ),
                    );
                  }),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
