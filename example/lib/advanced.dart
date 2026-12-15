import 'dart:convert';

import 'package:ndef/ndef.dart';

class TicketRecord extends ExternalRecord {
  static const classType = 'example.org:ticket';
  TicketRecord() : super(decodedType: classType);

  String get ticket => utf8.decode(payload!);
  set ticket(String value) => payload = utf8.encode(value);
}

void main() {
  final registry = RecordRegistry()
    ..register(
      TypeNameFormat.nfcExternal,
      TicketRecord.classType,
      TicketRecord.new,
    );
  final ticket = TicketRecord()..ticket = 'A-42';
  final event = CalendarRecord.event(
    summary: 'Workshop',
    start: DateTime.utc(2027, 5, 9, 9),
    end: DateTime.utc(2027, 5, 9, 11),
  );
  final bytes = encodeNdefMessage([ticket, event], chunkSize: 32);
  final records = decodeRawNdefMessage(bytes, typeFactory: registry.create);
  print((records.first as TicketRecord).ticket);
  print((records.last as CalendarRecord).events.single);

  final service = ServiceParameterRecord(
    serviceName: 'urn:nfc:sn:handover',
    maxNdefSize: 2048,
  );
  final select = ServiceSelectRecord(serviceName: service.serviceName);
  print(encodeNdefMessage([select]));
}
