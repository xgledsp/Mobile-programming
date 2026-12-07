import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_programming/character_chat_page.dart';
import 'package:mobile_programming/hodu/chat_message.dart';
import 'package:mobile_programming/hodu/history/chat_history_page.dart';
import 'package:mobile_programming/hodu/history/chat_history_store.dart';
import 'package:mobile_programming/hodu/history/chat_session.dart';
import 'package:mobile_programming/hodu/hodu_responder.dart';
import 'package:mobile_programming/hodu/topic_guard.dart';
import 'package:mobile_programming/profile/profile_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

int _n = 0;

ChatMessage _msg(ChatRole role, String text,
        {DateTime? at, ReplySource? source}) =>
    ChatMessage(
      id: 'm${_n++}',
      role: role,
      text: text,
      createdAt: at ?? DateTime(2026, 11, 29, 9, 41),
      source: source,
    );

ChatSession _session(
        String id, String question, String answer, DateTime updated) =>
    ChatSession(
      id: id,
      createdAt: updated,
      updatedAt: updated,
      messages: [
        _msg(ChatRole.hodu, "Hi! I'm Hodu."),
        _msg(ChatRole.user, question),
        _msg(ChatRole.hodu, answer, source: ReplySource.ai),
      ],
    );

/// Lets the saves (started inside the widget test's fake clock) finish.
/// They run on the fake clock, so we move it forward instead of waiting
/// in real time (that would wait forever).
Future<void> _settleSaves(WidgetTester tester) async {
  for (int i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 10));
  }
}

class _EchoResponder implements HoduResponder {
  @override
  Future<HoduReply> reply(String question, List<ChatMessage> history) async =>
      HoduReply('Echo: $question', ReplySource.knowledgeBase);
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  // ------------------------------------------------------------------
  group('ChatMessage JSON', () {
    test('save and load gives the same message', () {
      final ChatMessage m = ChatMessage(
        id: 'a1',
        role: ChatRole.hodu,
        text: '외국인등록증은 출입국에서 받아요.',
        createdAt: DateTime(2026, 11, 29, 9, 42),
        status: MessageStatus.sent,
        source: ReplySource.knowledgeBase,
      );
      final ChatMessage back = ChatMessage.fromJson(
          jsonDecode(jsonEncode(m.toJson())) as Map<String, dynamic>);
      expect(back.id, 'a1');
      expect(back.role, ChatRole.hodu);
      expect(back.text, m.text);
      expect(back.createdAt, m.createdAt);
      expect(back.source, ReplySource.knowledgeBase);
    });

    test('damaged or unknown values fall back to safe defaults', () {
      final ChatMessage m = ChatMessage.fromJson({
        'role': 'robot',
        'status': '???',
        'source': 'unknown',
        'createdAt': 'not a date',
      });
      expect(m.role, ChatRole.hodu);
      expect(m.status, MessageStatus.sent);
      expect(m.source, isNull);
      expect(m.text, '');
    });
  });

  // ------------------------------------------------------------------
  group('ChatSession', () {
    final ChatSession s = _session(
      's1',
      'What do I bring to the dorm check in?',
      'Bring these 3 things to the B-dong office:\n• Passport',
      DateTime(2026, 11, 29, 9, 42),
    );

    test('title is the first question', () {
      expect(s.title, 'What do I bring to the dorm check in?');
    });

    test('preview is the first line of Hodu\'s last answer', () {
      expect(s.preview, 'Bring these 3 things to the B-dong office:');
    });

    test('topic comes from the first question', () {
      expect(s.topic, TopicCategory.housing);
    });

    test('a chat with only the greeting has no questions', () {
      final ChatSession greetingOnly = ChatSession.start(DateTime(2026))
          .withMessages([_msg(ChatRole.hodu, 'Hi')], DateTime(2026));
      expect(greetingOnly.hasUserMessages, isFalse);
      expect(greetingOnly.title, 'New chat');
      expect(s.hasUserMessages, isTrue);
    });

    test('long titles are shortened at a word', () {
      final String t = ChatSession.shorten(
          'How do I open a bank account as an international student in Seoul',
          40);
      expect(t.length, lessThanOrEqualTo(41));
      expect(t, endsWith('…'));
      expect(t, isNot(contains('  ')));
    });

    test('search looks in every message, ignoring case', () {
      expect(s.matches('PASSPORT'), isTrue);
      expect(s.matches('dorm'), isTrue);
      expect(s.matches('bitcoin'), isFalse);
      expect(s.matches('   '), isTrue);
    });

    test('JSON round trip keeps everything', () {
      final ChatSession back = ChatSession.fromJson(
          jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>);
      expect(back.id, 's1');
      expect(back.updatedAt, s.updatedAt);
      expect(back.messages.length, 3);
      expect(back.title, s.title);
    });

    test('topic labels exist in both languages', () {
      for (final TopicCategory t in TopicCategory.values) {
        expect(topicLabel(t, korean: false), isNotEmpty);
        expect(topicLabel(t, korean: true), contains(RegExp(r'[가-힣]')));
      }
    });
  });

  // ------------------------------------------------------------------
  group('ChatHistoryStore per account', () {
    final ChatHistoryStore store = ChatHistoryStore.instance;

    Future<void> signInAs(String email) async {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setString(ProfileStore.storageKey,
          '{"name":"Test","email":"$email","passwordHash":"x"}');
      await ProfileStore.instance.load();
    }

    tearDown(() async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      await ProfileStore.instance.load();
    });

    test('another account does not see my chats', () async {
      await signInAs('a@test.com');
      await store.save(
          _session('mine', 'SIM card?', 'Prepaid.', DateTime(2026, 11, 27)));
      await store.setCurrentId('mine');

      await signInAs('b@test.com');
      expect(await store.loadAll(), isEmpty);
      expect(await store.currentId(), isNull);

      await signInAs('a@test.com');
      expect((await store.loadAll()).single.id, 'mine');
      expect(await store.currentId(), 'mine');
    });

    test('chats under the old shared name move to the first account',
        () async {
      await store.save(
          _session('old', 'Bank?', 'Branch.', DateTime(2026, 11, 27)));
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.setString(ChatHistoryStore.sessionsKey,
          prefs.getString(ChatHistoryStore.sessionsKeyForAccount())!);

      await signInAs('a@test.com');
      expect((await store.loadAll()).single.id, 'old');
      expect(prefs.containsKey(ChatHistoryStore.sessionsKey), isFalse);
    });
  });

  // ------------------------------------------------------------------
  group('ChatHistoryStore', () {
    final ChatHistoryStore store = ChatHistoryStore.instance;

    test('saves and loads, newest first', () async {
      await store.save(_session(
          'old', 'SIM card?', 'Prepaid works.', DateTime(2026, 11, 27)));
      await store.save(
          _session('new', 'Dorm?', 'Bring passport.', DateTime(2026, 11, 29)));
      final List<ChatSession> all = await store.loadAll();
      expect(all.map((ChatSession s) => s.id), ['new', 'old']);
    });

    test('saving the same chat again updates it instead of adding', () async {
      final ChatSession first =
          _session('c', 'Bank?', 'Go to a branch.', DateTime(2026, 11, 28));
      await store.save(first);
      await store.save(first.withMessages(
        [...first.messages, _msg(ChatRole.user, 'Which bank?')],
        DateTime(2026, 11, 29),
      ));
      final List<ChatSession> all = await store.loadAll();
      expect(all, hasLength(1));
      expect(all.single.messages, hasLength(4));
    });

    test('a chat without questions is not saved', () async {
      await store.save(ChatSession.start(DateTime(2026))
          .withMessages([_msg(ChatRole.hodu, 'Hi')], DateTime(2026)));
      expect(await store.loadAll(), isEmpty);
    });

    test('many saves at the same time are all kept', () async {
      await Future.wait([
        for (int i = 0; i < 5; i++)
          store.save(_session(
              'p$i', 'Question $i?', 'Answer $i', DateTime(2026, 11, 20 + i))),
      ]);
      expect(await store.loadAll(), hasLength(5));
    });

    test('only the newest 50 chats are kept', () async {
      for (int i = 0; i < ChatHistoryStore.maxSessions + 3; i++) {
        await store.save(_session(
            'k$i', 'Q$i', 'A$i', DateTime(2026, 1, 1).add(Duration(hours: i))));
      }
      final List<ChatSession> all = await store.loadAll();
      expect(all, hasLength(ChatHistoryStore.maxSessions));
      expect(all.any((ChatSession s) => s.id == 'k0'), isFalse,
          reason: 'oldest is dropped');
    });

    test('delete removes the chat and forgets it as current', () async {
      await store.save(_session('d', 'Q', 'A', DateTime(2026, 11, 29)));
      await store.setCurrentId('d');
      await store.delete('d');
      expect(await store.byId('d'), isNull);
      expect(await store.currentId(), isNull);
    });

    test('damaged storage gives an empty history instead of a crash', () async {
      SharedPreferences.setMockInitialValues(
          <String, Object>{
            ChatHistoryStore.sessionsKeyForAccount(): '{not valid json'
          });
      expect(await store.loadAll(), isEmpty);
    });
  });

  // ------------------------------------------------------------------
  group('history groups and dates', () {
    final DateTime now = DateTime(2026, 11, 29, 15);

    test('today, yesterday, this week, earlier', () {
      expect(historyGroupFor(DateTime(2026, 11, 29, 0, 5), now),
          HistoryGroup.today);
      expect(historyGroupFor(DateTime(2026, 11, 28, 23, 59), now),
          HistoryGroup.yesterday);
      expect(
          historyGroupFor(DateTime(2026, 11, 24), now), HistoryGroup.thisWeek);
      expect(
          historyGroupFor(DateTime(2026, 11, 22), now), HistoryGroup.earlier);
    });

    test('English and Korean formats', () {
      const HistoryStrings en = HistoryStrings(korean: false);
      const HistoryStrings ko = HistoryStrings(korean: true);
      expect(en.time(DateTime(2026, 9, 8, 9, 42)), '9:42 AM');
      expect(en.time(DateTime(2026, 9, 8, 16, 15)), '4:15 PM');
      expect(ko.time(DateTime(2026, 9, 8, 16, 15)), '오후 4:15');
      expect(en.date(DateTime(2026, 9, 8)), 'Sep 8');
      expect(ko.date(DateTime(2026, 9, 8)), '9월 8일');
      expect(en.dateRange([DateTime(2026, 9, 6), DateTime(2026, 9, 1)]),
          'Sep 1–6');
      expect(en.groupTitle(HistoryGroup.today), 'Today · 오늘');
      expect(ko.groupTitle(HistoryGroup.today), '오늘');
    });
  });

  // ------------------------------------------------------------------
  group('History page', () {
    final DateTime now = DateTime(2026, 11, 29, 15);

    Future<void> seed() async {
      final ChatHistoryStore store = ChatHistoryStore.instance;
      await store.save(_session('today', 'Dormitory check-in?',
          'Bring these 3 things.', DateTime(2026, 11, 29, 9, 42)));
      await store.save(_session('yday', 'Getting my SIM card',
          "You're connected!", DateTime(2026, 11, 28, 16, 15)));
      await store.save(_session('week', 'My first subway ride',
          'Tap your T-money card.', DateTime(2026, 11, 25, 12)));
    }

    Future<String?> openPage(WidgetTester tester, {String? current}) async {
      String? result = 'not closed';
      await tester.pumpWidget(MaterialApp(
        home: Builder(
          builder: (BuildContext context) => TextButton(
            onPressed: () async {
              result = await Navigator.of(context)
                  .push<String>(MaterialPageRoute<String>(
                builder: (_) => ChatHistoryPage(
                    currentSessionId: current, clock: () => now),
              ));
            },
            child: const Text('open'),
          ),
        ),
      ));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      return result;
    }

    testWidgets('shows groups, titles, previews and marks the current chat',
        (WidgetTester tester) async {
      await tester.runAsync(seed);
      await openPage(tester, current: 'today');
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pumpAndSettle();

      expect(find.text('Today · 오늘'), findsOneWidget);
      expect(find.text('Yesterday · 어제'), findsOneWidget);
      expect(find.text('This week · 이번 주'), findsOneWidget);
      expect(find.text('Dormitory check-in?'), findsOneWidget);
      expect(find.text('Hodu: Bring these 3 things.'), findsOneWidget);
      expect(find.textContaining('Current conversation'), findsOneWidget);
      expect(find.text('9:42 AM'), findsOneWidget);
    });

    testWidgets('search filters the list', (WidgetTester tester) async {
      await tester.runAsync(seed);
      await openPage(tester);
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 't-money');
      await tester.pumpAndSettle();
      expect(find.text('My first subway ride'), findsOneWidget);
      expect(find.text('Dormitory check-in?'), findsNothing);

      await tester.enterText(find.byType(TextField), 'bitcoin');
      await tester.pumpAndSettle();
      expect(find.textContaining('No chats match your search'), findsOneWidget);
    });

    testWidgets('empty history shows a friendly message',
        (WidgetTester tester) async {
      await openPage(tester);
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)));
      await tester.pumpAndSettle();
      expect(find.textContaining('No conversations yet'), findsOneWidget);
    });
  });

  // ------------------------------------------------------------------
  group('chat page with history', () {
    Future<void> openChat(WidgetTester tester) async {
      await tester.pumpWidget(
          MaterialApp(home: CharacterChatPage(responder: _EchoResponder())));
      await _settleSaves(tester); // lets the last chat load from storage
      await tester.pumpAndSettle();
    }

    Future<void> ask(WidgetTester tester, String text) async {
      await tester.enterText(find.byType(TextField), text);
      await tester.pump();
      await tester.tap(find.widgetWithIcon(IconButton, Icons.arrow_upward));
      await tester.pumpAndSettle();
      await _settleSaves(tester);
    }

    testWidgets('a question is saved to the history',
        (WidgetTester tester) async {
      await openChat(tester);
      await ask(tester, 'How do I open a bank account?');

      final List<ChatSession> saved = await ChatHistoryStore.instance.loadAll();
      expect(saved, hasLength(1));
      expect(saved.single.title, 'How do I open a bank account?');
      expect(saved.single.preview, 'Echo: How do I open a bank account?');
    });

    testWidgets('New Chat empties the chat and keeps the old one in history',
        (WidgetTester tester) async {
      await openChat(tester);
      await ask(tester, 'Where do I get a SIM card?');

      await tester.tap(find.textContaining('New Chat'));
      await tester.pumpAndSettle();
      await _settleSaves(tester);

      expect(find.text('Where do I get a SIM card?'), findsNothing);
      expect(find.textContaining("I'm Hodu"), findsOneWidget);
      expect(find.textContaining('saved in History'), findsOneWidget);

      final List<ChatSession> saved = await ChatHistoryStore.instance.loadAll();
      expect(saved.single.title, 'Where do I get a SIM card?');
    });

    testWidgets('opening the chat again continues the last conversation',
        (WidgetTester tester) async {
      await openChat(tester);
      await ask(tester, 'What is the add/drop period?');

      // Leave and come back: a brand new chat page.
      await tester.pumpWidget(const SizedBox());
      await openChat(tester);

      expect(find.text('What is the add/drop period?'), findsOneWidget);
    });
  });
}
