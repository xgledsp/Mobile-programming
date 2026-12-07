import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_programming/app_theme.dart';
import 'package:mobile_programming/character_chat_page.dart';
import 'package:mobile_programming/hodu/chat_message.dart';
import 'package:mobile_programming/hodu/hodu_responder.dart';
import 'package:mobile_programming/home_page.dart';
import 'package:mobile_programming/me_page.dart';
import 'package:mobile_programming/profile/password_hasher.dart';
import 'package:mobile_programming/profile/profile_form.dart';
import 'package:mobile_programming/profile/profile_store.dart';
import 'package:mobile_programming/profile_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Fewer rounds in tests so they stay fast (the app uses 20,000).
final PasswordHasher _fastHasher = PasswordHasher(iterations: 500);

String _hex(String hex) => base64.encode([
      for (int i = 0; i < hex.length; i += 2)
        int.parse(hex.substring(i, i + 2), radix: 16),
    ]);

Future<void> _resetProfile([UserProfile profile = UserProfile.empty]) async {
  SharedPreferences.setMockInitialValues(<String, Object>{
    if (profile != UserProfile.empty)
      ProfileStore.storageKey: jsonEncode(profile.toJson()),
  });
  ProfileStore.instance.hasher = _fastHasher;
  await ProfileStore.instance.load();
}

void main() {
  setUp(() => _resetProfile());

  // ------------------------------------------------------------------
  group('PasswordHasher', () {
    // Official PBKDF2-HMAC-SHA256 test vectors (password "password",
    // salt "salt", 32-byte key). They prove this is the real algorithm.
    final Map<int, String> vectors = {
      1: '120fb6cffcf8b32c43e7225256c4f837a86548c92ccc35480805987cb70be17b',
      2: 'ae4d0c95af6b46d32d0adff928f06dd02a303f8ef3c251dfd6e2d85a95474c43',
      4096: 'c5e478d59288c841aa530db6845c4c8d962893a001ce4e11a4963873aa98134a',
    };
    vectors.forEach((int rounds, String hex) {
      test('matches the official test vector with $rounds round(s)', () {
        final String stored =
            'pbkdf2-sha256\$$rounds\$${base64.encode(utf8.encode('salt'))}\$${_hex(hex)}';
        expect(PasswordHasher.verify('password', stored), isTrue);
        expect(PasswordHasher.verify('Password', stored), isFalse);
      });
    });

    test('the right password matches, a wrong one does not', () {
      final String stored = _fastHasher.hash('seoul2026!');
      expect(PasswordHasher.verify('seoul2026!', stored), isTrue);
      expect(PasswordHasher.verify('seoul2026', stored), isFalse);
      expect(PasswordHasher.verify('', stored), isFalse);
    });

    test('the password itself is never in the stored text', () {
      final String stored = _fastHasher.hash('mySecretPassword');
      expect(stored, isNot(contains('mySecretPassword')));
      expect(stored, startsWith('pbkdf2-sha256\$500\$'));
    });

    test('the same password gets a different hash every time (random salt)',
        () {
      expect(_fastHasher.hash('same-password'),
          isNot(_fastHasher.hash('same-password')));
    });

    test('Korean passwords work', () {
      expect(PasswordHasher.verify('비밀번호123', _fastHasher.hash('비밀번호123')),
          isTrue);
    });

    test('damaged stored text never matches (and never crashes)', () {
      for (final String bad in [
        '',
        'abc',
        'md5\$1\$a\$b',
        'pbkdf2-sha256\$x\$a\$b',
        'pbkdf2-sha256\$1\$!!notbase64\$b',
        'pbkdf2-sha256\$0\$YQ==\$YQ=='
      ]) {
        expect(PasswordHasher.verify('password', bad), isFalse, reason: bad);
      }
    });
  });

  // ------------------------------------------------------------------
  group('UserProfile and ProfileStore', () {
    test('first name', () {
      expect(const UserProfile(name: 'Sarah Chen').firstName, 'Sarah');
      expect(const UserProfile(name: '  Nikola  ').firstName, 'Nikola');
      expect(UserProfile.empty.firstName, '');
    });

    test('save and load keep name and email', () async {
      await ProfileStore.instance
          .save(name: ' Sarah Chen ', email: 'sarah@example.com');
      await ProfileStore.instance.load();
      expect(ProfileStore.instance.profile.value.name, 'Sarah Chen');
      expect(ProfileStore.instance.profile.value.email, 'sarah@example.com');
      expect(ProfileStore.instance.profile.value.hasPassword, isFalse);
    });

    test('a new password is stored only as a hash', () async {
      await ProfileStore.instance
          .save(name: 'A', email: 'a@b.co', newPassword: 'longpassword');
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final String raw = prefs.getString(ProfileStore.storageKey)!;
      expect(raw, isNot(contains('longpassword')));
      expect(ProfileStore.instance.checkPassword('longpassword'), isTrue);
      expect(ProfileStore.instance.checkPassword('wrong'), isFalse);
    });

    test('saving without a new password keeps the old one', () async {
      await ProfileStore.instance
          .save(name: 'A', email: 'a@b.co', newPassword: 'longpassword');
      await ProfileStore.instance.save(name: 'B', email: 'b@b.co');
      expect(ProfileStore.instance.checkPassword('longpassword'), isTrue);
      expect(ProfileStore.instance.profile.value.name, 'B');
    });

    test('with no password set, nothing needs to be checked', () {
      expect(ProfileStore.instance.checkPassword('anything'), isTrue);
    });

    test('listeners hear about saves (Home updates its greeting)', () async {
      int calls = 0;
      void listener() => calls++;
      ProfileStore.instance.profile.addListener(listener);
      await ProfileStore.instance.save(name: 'Mina', email: 'mina@example.com');
      ProfileStore.instance.profile.removeListener(listener);
      expect(calls, 1);
    });

    test('damaged storage gives an empty profile', () async {
      SharedPreferences.setMockInitialValues(
          <String, Object>{ProfileStore.storageKey: '{oops'});
      await ProfileStore.instance.load();
      expect(ProfileStore.instance.profile.value.name, '');
    });
  });

  // ------------------------------------------------------------------
  group('form checks', () {
    ProfileFormErrors check({
      String name = 'Sarah Chen',
      String email = 'sarah.chen@example.com',
      String current = '',
      String newPw = '',
      String confirm = '',
      bool hasPassword = true,
      bool korean = false,
    }) =>
        validateProfileForm(
          name: name,
          email: email,
          currentPassword: current,
          newPassword: newPw,
          confirmPassword: confirm,
          hasPassword: hasPassword,
          isCurrentPasswordRight: (String p) => p == 'oldpassword',
          korean: korean,
        );

    test('a normal profile without password change is fine', () {
      expect(check().isEmpty, isTrue);
    });

    test('name is required and limited', () {
      expect(check(name: '   ').name, startsWith('Please enter your name'));
      expect(check(name: 'a' * 41).name, contains('40'));
    });

    test('email must look like an email', () {
      expect(check(email: '').email, isNotNull);
      for (final String bad in [
        'sarah',
        'sarah@',
        '@example.com',
        'sarah@example',
        'a b@c.com'
      ]) {
        expect(check(email: bad).email, isNotNull, reason: bad);
      }
      expect(check(email: ' sarah@uni.ac.kr ').email, isNull);
    });

    test('new password: at least 8 characters and both fields equal', () {
      expect(
          check(current: 'oldpassword', newPw: 'short', confirm: 'short')
              .newPassword,
          contains('8'));
      expect(
          check(
                  current: 'oldpassword',
                  newPw: 'longpassword',
                  confirm: 'longpasswort')
              .confirmPassword,
          startsWith("The new passwords don't match"));
    });

    test('changing the password needs the right current password', () {
      expect(
          check(newPw: 'longpassword', confirm: 'longpassword').currentPassword,
          contains('current password'));
      expect(
          check(current: 'nope', newPw: 'longpassword', confirm: 'longpassword')
              .currentPassword,
          startsWith('The current password is not correct'));
      expect(
          check(
                  current: 'oldpassword',
                  newPw: 'longpassword',
                  confirm: 'longpassword')
              .isEmpty,
          isTrue);
    });

    test('first password: no current password needed', () {
      expect(
          check(
                  hasPassword: false,
                  newPw: 'longpassword',
                  confirm: 'longpassword')
              .isEmpty,
          isTrue);
    });

    test('typing only the current password asks for a new one (never ignored)', () {
      final ProfileFormErrors e = check(current: 'oldpassword');
      expect(e.isEmpty, isFalse);
      expect(e.newPassword, startsWith('Enter a new password, or clear the current password field'));
    });

    test('typing only the confirm field also asks for the new password', () {
      expect(check(current: 'oldpassword', confirm: 'longpassword').newPassword, isNotNull);
    });

    test('messages are Korean in Korean mode', () {
      expect(check(name: '', korean: true).name, '이름을 입력해 주세요');
    });
  });

  // ------------------------------------------------------------------
  group('Edit profile page', () {
    Future<bool?> openPage(WidgetTester tester,
        {AppLanguage language = AppLanguage.english}) async {
      bool? result = false;
      tester.view.physicalSize = const Size(1290, 5400); // tall enough for bilingual labels
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      // A Scaffold underneath, like the Me page, to show "Profile saved".
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (BuildContext context) => TextButton(
              onPressed: () async {
                result = await Navigator.of(context).push<bool>(
                  MaterialPageRoute<bool>(
                      builder: (_) => ProfilePage(language: language)),
                );
              },
              child: const Text('open'),
            ),
          ),
        ),
      ));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      return result;
    }

    Finder field(String label) => find.descendant(
          of: find
              .ancestor(of: find.textContaining(label), matching: find.byType(Column))
              .first,
          matching: find.byType(TextField),
        );

    Future<void> save(WidgetTester tester) async {
      await tester.ensureVisible(find.textContaining('Save changes'));
      await tester.tap(find.textContaining('Save changes'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpAndSettle();
    }

    testWidgets('shows the design: title, fields, hint and buttons',
        (WidgetTester tester) async {
      await _resetProfile(const UserProfile(
          name: 'Sarah Chen', email: 'sarah.chen@example.com'));
      await openPage(tester);
      expect(find.textContaining('Edit your profile'), findsOneWidget);
      expect(
          find.textContaining('Keep your account details up to date.'), findsOneWidget);
      expect(find.text('Sarah Chen'), findsOneWidget);
      expect(find.text('sarah.chen@example.com'), findsOneWidget);
      expect(find.textContaining('Confirm new password'), findsOneWidget);
      expect(find.textContaining('Leave the new password fields blank'),
          findsOneWidget);
      expect(find.textContaining('Cancel'), findsOneWidget);
    });

    testWidgets('saving a new name stores it and closes the page',
        (WidgetTester tester) async {
      await openPage(tester);
      await tester.enterText(field('Your name'), 'Nikola Momchilov');
      await tester.enterText(field('Email address'), 'nikola@example.com');
      await save(tester);

      expect(find.byType(ProfilePage), findsNothing);
      expect(find.textContaining('Profile saved'), findsOneWidget);
      expect(ProfileStore.instance.profile.value.name, 'Nikola Momchilov');
    });

    testWidgets('errors appear under the fields and nothing is saved',
        (WidgetTester tester) async {
      await openPage(tester);
      await tester.enterText(field('Your name'), '');
      await tester.enterText(field('Email address'), 'not-an-email');
      await save(tester);

      expect(find.byType(ProfilePage), findsOneWidget);
      expect(find.textContaining('Please enter your name'), findsOneWidget);
      expect(
          find.textContaining('This email address does not look right'), findsOneWidget);
      expect(ProfileStore.instance.profile.value.name, '');
    });

    testWidgets('changing the password checks the current one',
        (WidgetTester tester) async {
      await ProfileStore.instance
          .save(name: 'Sarah', email: 's@ex.com', newPassword: 'oldpassword');
      await openPage(tester);

      await tester.enterText(field('Current password'), 'wrong-one');
      await tester.enterText(field('New password'), 'newpassword1');
      await tester.enterText(field('Confirm new password'), 'newpassword1');
      await save(tester);
      expect(find.textContaining('The current password is not correct'), findsOneWidget);
      expect(ProfileStore.instance.checkPassword('oldpassword'), isTrue);

      await tester.enterText(field('Current password'), 'oldpassword');
      await save(tester);
      expect(find.textContaining('Profile and password saved'), findsOneWidget);
      expect(ProfileStore.instance.checkPassword('newpassword1'), isTrue);
    });

    testWidgets('only the current password typed: error, nothing saved, no success message',
        (WidgetTester tester) async {
      await ProfileStore.instance.save(name: 'Sarah', email: 's@ex.com', newPassword: 'oldpassword');
      await openPage(tester);
      await tester.enterText(field('Current password'), 'oldpassword');
      await save(tester);

      expect(find.byType(ProfilePage), findsOneWidget);
      expect(find.textContaining('Enter a new password, or clear the current password field'), findsOneWidget);
      expect(find.textContaining('saved'), findsNothing);
      expect(ProfileStore.instance.checkPassword('oldpassword'), isTrue);
    });

    testWidgets('Save without any change says so and stays open', (WidgetTester tester) async {
      await ProfileStore.instance.save(name: 'Sarah', email: 's@ex.com');
      await openPage(tester);
      await save(tester);
      expect(find.textContaining('No changes to save'), findsOneWidget);
      expect(find.byType(ProfilePage), findsOneWidget);
    });

    testWidgets('without a password yet, the current password field is off',
        (WidgetTester tester) async {
      await openPage(tester);
      final TextField current =
          tester.widget<TextField>(field('Current password'));
      expect(current.enabled, isFalse);
      expect(find.textContaining('No password set yet'), findsOneWidget);
    });

    testWidgets('the eye button shows and hides the password',
        (WidgetTester tester) async {
      await openPage(tester);
      expect(
          tester.widget<TextField>(field('New password')).obscureText, isTrue);
      await tester.tap(find.byTooltip('Show password · 비밀번호 보기').first);
      await tester.pump();
      expect(
          tester.widget<TextField>(field('New password')).obscureText, isFalse);
    });

    testWidgets('cancel with unsaved changes asks first',
        (WidgetTester tester) async {
      await openPage(tester);
      await tester.enterText(field('Your name'), 'Changed');
      await tester.ensureVisible(find.textContaining('Cancel'));
      await tester.tap(find.textContaining('Cancel'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Discard changes?'), findsOneWidget);
      await tester.tap(find.textContaining('Keep editing'));
      await tester.pumpAndSettle();
      expect(find.byType(ProfilePage), findsOneWidget);

      await tester.tap(find.textContaining('Cancel'));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Discard ·'));
      await tester.pumpAndSettle();
      expect(find.byType(ProfilePage), findsNothing);
      expect(ProfileStore.instance.profile.value.name, '');
    });

    testWidgets('cancel without changes closes at once',
        (WidgetTester tester) async {
      await openPage(tester);
      await tester.ensureVisible(find.textContaining('Cancel'));
      await tester.tap(find.textContaining('Cancel'));
      await tester.pumpAndSettle();
      expect(find.byType(ProfilePage), findsNothing);
    });

    testWidgets('changing the email asks first; Cancel keeps the old email',
        (WidgetTester tester) async {
      await _resetProfile(
          const UserProfile(name: 'Sarah', email: 'sarah@example.com'));
      await openPage(tester);
      await tester.enterText(field('Email address'), 'new@example.com');
      await save(tester);

      expect(find.textContaining('Change your email?'), findsOneWidget);
      await tester.tap(find.descendant(
          of: find.byType(AlertDialog), matching: find.textContaining('Cancel')));
      await tester.pumpAndSettle();

      expect(find.byType(ProfilePage), findsOneWidget);
      expect(ProfileStore.instance.profile.value.email, 'sarah@example.com');
    });

    testWidgets('confirming the email change saves it and resets the data',
        (WidgetTester tester) async {
      await _resetProfile(
          const UserProfile(name: 'Sarah', email: 'sarah@example.com'));
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final String oldKey =
          'me_calendar_events_v1_${accountStorageIdFor('sarah@example.com')}';
      await prefs.setString(oldKey, '[]');

      await openPage(tester);
      await tester.enterText(field('Email address'), 'new@example.com');
      await save(tester);
      await tester.tap(find.textContaining('Change and reset'));
      // The reset touches the file system (real async work), so let it run.
      for (int i = 0; i < 5; i++) {
        await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 50)));
        await tester.pump();
      }
      await tester.pumpAndSettle();

      expect(find.byType(ProfilePage), findsNothing);
      expect(ProfileStore.instance.profile.value.email, 'new@example.com');
      expect(prefs.containsKey(oldKey), isFalse);
    });

    testWidgets('changing only the name does not ask about the email',
        (WidgetTester tester) async {
      await _resetProfile(
          const UserProfile(name: 'Sarah', email: 'sarah@example.com'));
      await openPage(tester);
      await tester.enterText(field('Your name'), 'Sarah Chen');
      await tester.enterText(field('Email address'), 'SARAH@example.com');
      await save(tester);

      expect(find.textContaining('Change your email?'), findsNothing);
      expect(find.byType(ProfilePage), findsNothing);
    });

    testWidgets('Korean mode', (WidgetTester tester) async {
      await openPage(tester, language: AppLanguage.korean);
      expect(find.text('프로필 수정'), findsOneWidget);
      expect(find.text('변경 내용 저장'), findsOneWidget);
    });
  });

  // ------------------------------------------------------------------
  group('the name is used in the app', () {
    testWidgets('Me -> "edit your profile" opens the page',
        (WidgetTester tester) async {
      await tester.pumpWidget(
          const MaterialApp(home: MePage(language: AppLanguage.english)));
      await tester.pumpAndSettle();
      await tester.tap(find.text('edit your profile'));
      await tester.pumpAndSettle();
      expect(find.byType(ProfilePage), findsOneWidget);
    });

    testWidgets('Home greets with the first name and updates after saving',
        (WidgetTester tester) async {
      await tester.pumpWidget(
          const MaterialApp(home: HomePage(language: AppLanguage.english)));
      expect(find.text('Hi, 안녕하세요'), findsOneWidget);

      await tester.runAsync(() => ProfileStore.instance
          .save(name: 'Sarah Chen', email: 'sarah@example.com'));
      await tester.pump();
      expect(find.text('Hi, Sarah! 안녕하세요'), findsOneWidget);
    });

    testWidgets('Hodu greets the user by name', (WidgetTester tester) async {
      await tester.runAsync(() => ProfileStore.instance
          .save(name: 'Sarah Chen', email: 'sarah@example.com'));
      await tester
          .pumpWidget(MaterialApp(home: CharacterChatPage(responder: _Echo())));
      await tester.pumpAndSettle();
      expect(find.textContaining("Hi Sarah! I'm Hodu"), findsOneWidget);
    });
  });
}

class _Echo implements HoduResponder {
  @override
  Future<HoduReply> reply(String question, List<ChatMessage> history) async =>
      HoduReply('Echo: $question', ReplySource.ai);
}
