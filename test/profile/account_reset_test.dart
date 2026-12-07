import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_programming/hodu/history/chat_history_store.dart';
import 'package:mobile_programming/me_models.dart';
import 'package:mobile_programming/profile/account_reset.dart';
import 'package:mobile_programming/profile/profile_store.dart';
import 'package:mobile_programming/quiz_session.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _signInAs(String email) async {
  final SharedPreferences prefs = await SharedPreferences.getInstance();
  await prefs.setString(ProfileStore.storageKey,
      '{"name":"Test","email":"$email","passwordHash":"x"}');
  await ProfileStore.instance.load();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await ProfileStore.instance.load();
  });

  test('accountStorageIdFor: lowercased hex codes joined with _', () {
    expect(accountStorageIdFor(' AB@c '), '61_62_40_63');
    expect(accountStorageIdFor(''), 'local_guest');
  });

  test('only a real email change resets data', () {
    expect(emailChangeResetsData('a@x.com', 'b@x.com'), isTrue);
    expect(emailChangeResetsData('a@x.com', 'A@X.com'), isFalse);
    expect(emailChangeResetsData('', 'a@x.com'), isFalse);
  });

  test('quiz history moves from the old plain-email name', () async {
    SharedPreferences.setMockInitialValues({
      'quiz_history_v1_a@x.com': '[]',
    });
    await QuizSession.instance.loadFor('a@x.com');
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    expect(prefs.containsKey('quiz_history_v1_a@x.com'), isFalse);
    expect(
        prefs.getString('quiz_history_v1_${accountStorageIdFor('a@x.com')}'),
        '[]');
  });

  test('email change deletes the old data and starts empty', () async {
    await _signInAs('a@x.com');
    await eventStore.load();
    eventStore.add(ScheduleEvent(
      titleEn: 'Midterm',
      titleKo: '중간고사',
      dateTime: DateTime(2027, 4, 20, 9),
      sourceEn: 'My plan',
      sourceKo: '내 일정',
    ));
    await pumpEventQueue();
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String oldId = accountStorageIdFor('a@x.com');
    await prefs.setString('quiz_history_v1_$oldId', '[]');
    await ChatHistoryStore.instance.setCurrentId('chat-1');
    expect(prefs.containsKey('hodu_current_chat_v1_$oldId'), isTrue);
    expect(prefs.containsKey('me_calendar_events_v1_$oldId'), isTrue);

    await ProfileStore.instance.save(name: 'Test', email: 'b@x.com');
    await resetDataAfterEmailChange(oldEmail: 'a@x.com', newEmail: 'b@x.com');

    for (final String prefix in accountDataKeyPrefixes) {
      expect(prefs.containsKey('$prefix$oldId'), isFalse, reason: prefix);
    }
    expect(eventStore.events, isEmpty);
    expect(await ChatHistoryStore.instance.currentId(), isNull);
  });
}
