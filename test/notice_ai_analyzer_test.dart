import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_programming/hodu/ai_client.dart';
import 'package:mobile_programming/notice_ai_analyzer.dart';

class _OfflineClient implements AiClient {
  @override
  Future<String> createReply({
    required String system,
    required List<AiMessage> messages,
  }) async =>
      throw const AiException(AiErrorKind.network, 'no internet');

  @override
  void close() {}
}

class _FakeClient implements AiClient {
  final String reply;
  String? lastSystem;
  _FakeClient(this.reply);

  @override
  Future<String> createReply({
    required String system,
    required List<AiMessage> messages,
  }) async {
    lastSystem = system;
    return reply;
  }

  @override
  void close() {}
}

void main() {
  const String reply = '''```json
{
  "title": "Course registration",
  "summary": "Sign up for classes.",
  "steps": ["Log in to the portal.", "Pick your classes."],
  "deadlines": [
    {"titleEn": "Classes start", "titleKo": "개강", "start": null,
     "end": "2027-03-09T00:00", "line": "• 개강: 2027. 3. 9.", "steps": []},
    {"titleEn": "Course registration closes", "titleKo": "수강신청 마감",
     "start": "2027-03-02T10:00", "end": "2027-03-04T24:00",
     "line": "• 수강신청", "steps": ["Register before the end."]},
    {"titleEn": "Broken", "end": "not a date"}
  ]
}
```''';

  test('AI answer becomes a NoticeAnalysis with sorted deadlines', () async {
    final _FakeClient client = _FakeClient(reply);
    final AiNoticeAnalyzer analyzer =
        AiNoticeAnalyzer(client: client, clock: () => DateTime(2026, 12, 3));

    final a = await analyzer.analyze('공지');

    expect(client.lastSystem, contains('Today is 2026-12-03'));
    expect(a.title, 'Course registration');
    expect(a.steps, hasLength(2));
    expect(a.deadlines, hasLength(2), reason: 'unreadable date is skipped');
    expect(a.deadlines.first.titleKo, '수강신청 마감');
    expect(a.deadlines.first.dateTime, DateTime(2027, 3, 4, 23, 59));
    expect(a.deadlines.first.startDateTime, DateTime(2027, 3, 2, 10));
    expect(a.deadlines.first.steps, ['Register before the end.']);
  });

  test('No internet -> offline result instead of an error', () async {
    final a = await AiNoticeAnalyzer(client: _OfflineClient())
        .analyze('• 개강: 2099. 3. 9.(월)');
    expect(a.isOffline, isTrue);
  });

  test('An answer without JSON throws FormatException', () {
    expect(() => parseNoticeReply('sorry', 'x'), throwsFormatException);
  });
}
