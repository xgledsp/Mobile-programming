import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_programming/app_theme.dart';
import 'package:mobile_programming/character_chat_page.dart';
import 'package:mobile_programming/main_scaffold.dart';
import 'package:mobile_programming/word_quiz_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

// The Hodu chat opens INSIDE the Home tab (own navigation stack), so the
// bottom bar stays visible, like in the Figma design.

final Finder _bottomBar = find.byType(BottomNavigationBar);

Future<void> _openApp(WidgetTester tester) async {
  // A large phone (430 x 932), so the bottom bar (not the tablet rail) is
  // used. Test fonts draw every letter as a wide square, so 360-wide
  // phones overflow in tests even when they fit on a real phone.
  tester.view.physicalSize = const Size(1290, 2796);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const MaterialApp(home: MainScaffold(language: AppLanguage.english)));
  await tester.pumpAndSettle();
}

Future<void> _openHodu(WidgetTester tester) async {
  await tester.tap(find.textContaining('Ask Hodu anything'));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  testWidgets('the chat opens inside the Home tab, bottom bar stays visible',
      (WidgetTester tester) async {
    await _openApp(tester);
    await _openHodu(tester);

    expect(find.byType(CharacterChatPage), findsOneWidget);
    expect(_bottomBar.hitTestable(), findsOneWidget);
  });

  testWidgets('the back button closes the chat, not the app', (WidgetTester tester) async {
    await _openApp(tester);
    await _openHodu(tester);

    // Same as pressing the Android back button.
    final bool handled = await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(handled, isTrue);
    expect(find.byType(CharacterChatPage), findsNothing);
    expect(find.textContaining('Ask Hodu anything'), findsOneWidget);
  });

  testWidgets('tapping Home while in the chat goes back to Home', (WidgetTester tester) async {
    await _openApp(tester);
    await _openHodu(tester);

    await tester.tap(find.text('Home 홈'));
    await tester.pumpAndSettle();

    expect(find.byType(CharacterChatPage), findsNothing);
  });

  testWidgets('the chat stays open while visiting another tab', (WidgetTester tester) async {
    await _openApp(tester);
    await _openHodu(tester);

    await tester.tap(find.text('Me 나'));
    await tester.pumpAndSettle();
    expect(find.byType(CharacterChatPage).hitTestable(), findsNothing);

    // Coming back from another tab shows the chat again (it was not closed).
    await tester.tap(find.text('Home 홈'));
    await tester.pumpAndSettle();
    expect(find.byType(CharacterChatPage).hitTestable(), findsOneWidget);
  });

  testWidgets('the word quiz still opens full screen (no bottom bar)', (WidgetTester tester) async {
    // The quiz page (not part of Hodu) is wider than the screen with the
    // square test font. This test only checks WHERE the page opens, so
    // layout-overflow warnings are ignored here, all other errors still fail.
    final FlutterExceptionHandler? original = FlutterError.onError;
    FlutterError.onError = (FlutterErrorDetails details) {
      if (!details.exceptionAsString().contains('overflowed')) {
        original?.call(details);
      }
    };
    addTearDown(() => FlutterError.onError = original);

    await _openApp(tester);
    await tester.scrollUntilVisible(find.textContaining('Start Quiz'), 200);
    await tester.tap(find.textContaining('Start Quiz'));
    await tester.pumpAndSettle();

    expect(find.byType(WordQuizPage), findsOneWidget);
    expect(_bottomBar.hitTestable(), findsNothing);
  });
}
