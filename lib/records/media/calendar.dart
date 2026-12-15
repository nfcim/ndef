import 'dart:convert';
import 'dart:typed_data';

import 'package:ndef/records/media/mime.dart';
import 'package:uuid/uuid.dart';

/// UTF-8 iCalendar data. Retains the source including components such as
/// VTIMEZONE and VALARM. Use [CalendarRecord.event] to create a UTC event.
class CalendarRecord extends MimeRecord {
  static const classType = 'text/calendar';

  /// Original iCalendar text. Dates in imported calendars are not converted.
  String calendar;

  CalendarRecord({this.calendar = '', super.id})
    : super(decodedType: classType);

  /// Create an event with UTC timestamps. Supply [uid] to update an existing event.
  factory CalendarRecord.event({
    required String summary,
    required DateTime start,
    required DateTime end,
    String? location,
    String? description,
    String? uid,
    DateTime? timestamp,
    Uint8List? id,
  }) {
    if (!end.isAfter(start)) throw ArgumentError('End must follow start');
    final lines = [
      'BEGIN:VCALENDAR',
      'VERSION:2.0',
      'PRODID:-//nfcim//ndef//EN',
      'BEGIN:VEVENT',
      'UID:${_text(uid ?? const Uuid().v4())}',
      'DTSTAMP:${_utc(timestamp ?? DateTime.now())}',
      'DTSTART:${_utc(start)}',
      'DTEND:${_utc(end)}',
      'SUMMARY:${_text(summary)}',
      if (location != null) 'LOCATION:${_text(location)}',
      if (description != null) 'DESCRIPTION:${_text(description)}',
      'END:VEVENT',
      'END:VCALENDAR',
    ];
    return CalendarRecord(
      calendar: '${lines.map(_fold).join('\r\n')}\r\n',
      id: id,
    );
  }

  static String _utc(DateTime date) {
    final utc = date.toUtc();
    RangeError.checkValueInInterval(utc.year, 1, 9999, 'year');
    return '${utc.toIso8601String().split('.').first.replaceAll(RegExp('[-:]'), '')}Z';
  }

  static String _text(String value) => value
      .replaceAll(r'\', r'\\')
      .replaceAll(RegExp(r'\r\n?|\n'), r'\n')
      .replaceAll(';', r'\;')
      .replaceAll(',', r'\,');

  // RFC 5545 section 3.1 counts octets, including the continuation space.
  static String _fold(String line) {
    final result = StringBuffer();
    var length = 0;
    for (final rune in line.runes) {
      final size = rune < 128
          ? 1
          : rune < 2048
          ? 2
          : rune < 65536
          ? 3
          : 4;
      if (length + size > 75) {
        result.write('\r\n ');
        length = 1;
      }
      result.writeCharCode(rune);
      length += size;
    }
    return result.toString();
  }

  /// Unfolded VEVENT content lines, retaining property names and parameters.
  Iterable<List<String>> get events sync* {
    List<String>? current;
    for (final line
        in calendar
            .replaceAll(RegExp(r'\r?\n[ \t]'), '')
            .split(RegExp(r'\r?\n'))) {
      switch (line.toUpperCase()) {
        case 'BEGIN:VEVENT':
          current = [];
        case 'END:VEVENT':
          if (current != null) yield current;
          current = null;
        default:
          current?.add(line);
      }
    }
  }

  static void _check(String text) {
    final lines = text.trim().split(RegExp(r'\r?\n'));
    if (lines.first.toUpperCase() != 'BEGIN:VCALENDAR' ||
        lines.last.toUpperCase() != 'END:VCALENDAR') {
      throw const FormatException('Expected an iCalendar object');
    }
  }

  @override
  Uint8List get payload {
    _check(calendar);
    return utf8.encode(calendar);
  }

  @override
  set payload(Uint8List? bytes) {
    if (bytes == null) throw ArgumentError.notNull('payload');
    final text = utf8.decode(bytes);
    _check(text);
    calendar = text;
  }
}
