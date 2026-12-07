import 'dart:convert';

import 'app_theme.dart';
import 'hodu/ai_client.dart';
import 'hodu/ai_client_factory.dart';
import 'hodu/hodu_config.dart';
import 'me_models.dart';
import 'notice_models.dart';
import 'notice_service.dart';

// ================================================================
// AI NOTICE ANALYZER - Notice Explained with the real AI API
// AI API로 공지를 해석하는 분석기
// ================================================================
//
//  [Pasted text] -> AI (Groq / Gemini) -> JSON -> NoticeAnalysis
//
// It uses the SAME API key as Hodu (hodu_secrets.json), so there is
// only one place to put the key:
//
//   1. Copy hodu_secrets.example.json -> hodu_secrets.json
//   2. Paste your key (HODU_GROQ_API_KEY or HODU_GEMINI_API_KEY)
//   3. flutter run --dart-define-from-file=hodu_secrets.json
//
// No key -> [createNoticeAnalyzer] returns the offline
// [LocalNoticeAnalyzer], so the page still works (with toy text).
// ================================================================

/// The analyzer the Notice page uses by default:
/// the AI when a key (or proxy) is set, otherwise the offline one.
NoticeAnalyzer createNoticeAnalyzer({HoduConfig? config}) {
  final HoduConfig c = config ?? HoduConfig.fromEnvironment();
  if (!c.isAiEnabled) return const LocalNoticeAnalyzer();
  return AiNoticeAnalyzer(client: createAiClient(c));
}

class AiNoticeAnalyzer implements NoticeAnalyzer {
  final AiClient client;
  final DateTime Function() clock;

  /// Used when there is no internet: the page then shows the offline
  /// message instead of an error.
  final NoticeAnalyzer offline;

  const AiNoticeAnalyzer({
    required this.client,
    this.clock = DateTime.now,
    this.offline = const LocalNoticeAnalyzer(),
  });

  @override
  Future<NoticeAnalysis> analyze(String noticeText) async {
    final DateTime now = clock();
    final String reply;
    try {
      reply = await client.createReply(
        // Korean mode -> the explanation is written in Korean.
        system: buildNoticePrompt(now, korean: isKoreanMode),
        // "2027 03 01" -> "2027-03-01" so the AI reads it as a date.
        messages: [AiMessage.user(normalizeSpacedDates(noticeText))],
      );
    } on AiException catch (e) {
      // No internet -> offline result. Other problems (wrong key, server
      // busy...) -> the page shows "Couldn't read this notice · Try again".
      if (e.kind == AiErrorKind.network) return offline.analyze(noticeText);
      rethrow;
    }
    return parseNoticeReply(reply, noticeText);
  }
}

/// Instructions for the AI. Today's date is given so it can fill in
/// a missing year ("9월 12일까지").
///
/// [korean]: the user chose 한국어 on the onboarding screen, so the
/// explanation (title, summary, steps) is written in Korean.
String buildNoticePrompt(DateTime now, {bool korean = false}) {
  final String today = '${now.year}-${_two(now.month)}-${_two(now.day)}';
  return '''
You help international students in South Korea understand Korean school notices.
Today is $today. The user sends the text of a Korean notice.

Answer with ONE JSON object only (no markdown, no text around it):
{
  "title": "short title of the notice",
  "summary": "2-4 plain sentences: what the notice means",
  "steps": ["what the student has to do, in order, one short sentence each"],
  "deadlines": [
    {
      "titleEn": "short English name, e.g. Course registration closes",
      "titleKo": "Korean name from the notice, e.g. 수강신청 마감",
      "start": "YYYY-MM-DDTHH:mm or null (only for a period)",
      "end": "YYYY-MM-DDTHH:mm (the single date, or the END of the period)",
      "line": "the original Korean line this date came from",
      "steps": ["what to do for THIS date only"]
    }
  ]
}

Rules:
${korean ? '- Write title, summary and all steps in natural, easy Korean (한국어). Keep titleEn in English. titleKo and line stay in Korean.' : '- Write everything in English except titleKo and line.'}
- Use only dates that are written in the notice. Never invent dates.
- Dates can be written in many ways: "2027-03-01", "2027. 3. 1.", "2027/03/01", "2027년 3월 1일", "3월 1일", "2027 03 01". All of them are dates.
- If the year is missing, use the year from the notice, otherwise the year that makes sense from today.
- No time given: use 23:59 for a deadline (end) and 00:00 for a start. "24:00" means 23:59.
- No dates in the notice: "deadlines": [].
- If the text is not a notice, still explain it briefly and return "deadlines": [].
''';
}

/// Reads the AI's JSON answer. Throws [FormatException] if it is unusable
/// (the page then shows "Couldn't read this notice · Try again").
NoticeAnalysis parseNoticeReply(String reply, String noticeText) {
  // Models sometimes wrap the JSON in ```json ... ``` - keep only {...}.
  final int first = reply.indexOf('{');
  final int last = reply.lastIndexOf('}');
  if (first == -1 || last <= first) {
    throw const FormatException('The AI answer has no JSON object.');
  }
  final Object? decoded = jsonDecode(reply.substring(first, last + 1));
  if (decoded is! Map<String, dynamic>) {
    throw const FormatException('The AI answer is not a JSON object.');
  }

  final List<ScheduleEvent> deadlines = [];
  for (final Object? item in _list(decoded['deadlines'])) {
    if (item is! Map<String, dynamic>) continue;
    final DateTime? end = _date(item['end']);
    if (end == null) continue; // a date we can't read is skipped, not guessed
    DateTime? start = _date(item['start']);
    if (start != null && !start.isBefore(end)) start = null;
    final String titleEn = _text(item['titleEn'], 'Date from notice');
    final String line = _text(item['line'], '');
    deadlines.add(ScheduleEvent(
      titleEn: titleEn,
      titleKo: _text(item['titleKo'], titleEn),
      dateTime: end,
      startDateTime: start,
      description: line.isEmpty ? null : line,
      steps: List.unmodifiable(_strings(item['steps'])),
      sourceEn: 'From Notice Explained',
      sourceKo: '공지에서 추가됨',
    ));
  }
  deadlines.sort((a, b) => a.dateTime.compareTo(b.dateTime));

  return NoticeAnalysis(
    title: _text(decoded['title'], 'Your notice'),
    originalText: noticeText,
    summary: _text(decoded['summary'], ''),
    steps: _strings(decoded['steps']),
    deadlines: deadlines,
  );
}

String _two(int n) => n.toString().padLeft(2, '0');

List<Object?> _list(Object? v) => v is List ? v : const [];

List<String> _strings(Object? v) => [
      for (final Object? s in _list(v))
        if (s is String && s.trim().isNotEmpty) s.trim(),
    ];

String _text(Object? v, String fallback) =>
    v is String && v.trim().isNotEmpty ? v.trim() : fallback;

/// "2026-12-15T23:59" (or "2026-12-15") -> DateTime, null if unreadable.
DateTime? _date(Object? v) {
  if (v is! String || v.trim().isEmpty || v == 'null') return null;
  final String s = v.trim().replaceFirst('T24:00', 'T23:59');
  return DateTime.tryParse(s);
}
