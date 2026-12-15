import 'dart:convert';

import 'package:ndef/ndef.dart';
import 'package:test/test.dart';

void main() {
  test('writes folded UTF-8 content lines and UTC event dates', () {
    final summary = '🌍' * 40;
    final record = CalendarRecord.event(
      summary: summary,
      location: 'room 1, 2\nA;B',
      start: DateTime.parse('2026-12-15T09:00:00+08:00'),
      end: DateTime.utc(2026, 12, 15, 2),
      uid: 'meeting@example.com',
    );
    for (final line in record.calendar.split('\r\n')) {
      expect(utf8.encode(line).length, lessThanOrEqualTo(75));
    }
    final bytes = encodeNdefMessage([record]);
    final decoded = decodeRawNdefMessage(bytes).single as CalendarRecord;
    expect(
      decoded.events.single,
      containsAll([
        'SUMMARY:$summary',
        r'LOCATION:room 1\, 2\nA\;B',
        'DTSTART:20261215T010000Z',
        'UID:meeting@example.com',
      ]),
    );
    expect(encodeNdefMessage([decoded]), bytes);
  });

  test('retains imported timezone and recurrence properties', () {
    const source =
        'BEGIN:VCALENDAR\r\nVERSION:2.0\r\nBEGIN:VEVENT\r\nDTSTART;TZID=Asia/Shanghai:20261215T090000\r\nRRULE:FREQ=DAILY\r\nEND:VEVENT\r\nEND:VCALENDAR\r\n';
    final record = CalendarRecord()..payload = utf8.encode(source);
    expect(record.events.single.last, 'RRULE:FREQ=DAILY');
    expect(record.payload, utf8.encode(source));
    expect(() => record.payload = utf8.encode('bad'), throwsFormatException);
  });
}
