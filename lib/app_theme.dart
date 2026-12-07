import 'package:flutter/material.dart';

// We moved AppLanguage here so all files can access it without circular imports.
// (You can remove the AppLanguage enum from onboarding.dart if you put it here).
enum AppLanguage {
  english,
  korean,
}

// ================================================================
// APP LANGUAGE  —  언어 규칙 (모든 페이지 공통)
// ================================================================
//
// The language picked on the onboarding screen decides how EVERY page
// shows its text:
//
//   English mode -> English AND Korean ("Save · 저장"), so users get used
//                   to Korean while still understanding everything.
//   Korean mode  -> Korean ONLY ("저장").
//
// How to write text on a page:
//   bi('Save', '저장')        -> "Save · 저장" / "저장"   (one line)
//   bi('Save', '저장', sep: '\n')  -> two lines in English mode
//   langOnly('Save', '저장')  -> "Save" / "저장"
//        use it when the Korean is ALREADY shown next to it in its own
//        widget (e.g. a big English title with a small Korean subtitle):
//        hide that Korean widget in Korean mode with `if (!isKoreanMode)`.
//
// [appLanguage] is set in onboarding.dart (_startMyJourney). Pages that
// already take an `AppLanguage language` parameter get the same value.
// ================================================================

/// The language chosen on the onboarding screen.
final ValueNotifier<AppLanguage> appLanguage =
    ValueNotifier<AppLanguage>(AppLanguage.english);

/// True when the user chose 한국어 on the onboarding screen.
bool get isKoreanMode => appLanguage.value == AppLanguage.korean;

/// English mode: "English · 한국어" (or [sep] between them).
/// Korean mode: "한국어" only.
String bi(String en, String ko, {String sep = ' · '}) =>
    isKoreanMode ? ko : '$en$sep$ko';

/// English mode: [en]. Korean mode: [ko].
/// For text whose Korean partner is shown in a separate widget.
String langOnly(String en, String ko) => isKoreanMode ? ko : en;

// --- REUSABLE COLORS ---
const Color primaryBlue = Color(0xFF0969C7);
const Color darkText = Color(0xFF333333);
const Color lightText = Color(0xFF777777);
const Color borderGray = Color(0xFFE2E2E2);
const Color bgColor = Color(0xFFF8F9FA);

// --- WORD QUIZ TILE COLORS (Figma: Right spot / Wrong spot / Not in word) ---
const Color tileOrange = Color(0xFFF5A623);
const Color tileGray = Color(0xFFA5A9A8);
const Color softBlue = Color(0xFFEAF3FC);

// --- RESPONSIVE LAYOUT WRAPPER ---
// This centers the content and keeps it at a max width of 600 on Tablets.
class ResponsiveLayout extends StatelessWidget {
  final Widget child;
  const ResponsiveLayout({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: child,
      ),
    );
  }
}