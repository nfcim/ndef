import 'dart:typed_data';

import 'package:ndef/ndef.dart';
import 'package:ndef/utilities.dart';
import 'package:test/test.dart';

class _Custom extends ExternalRecord {
  _Custom() : super(decodedType: 'example.org:custom');
}

void main() {
  test('partial records and direct stream reads report format errors', () {
    expect(
      () => decodePartialNdefMessage(
        TypeNameFormat.unknown,
        Uint8List(0),
        Uint8List(0),
        id: Uint8List(256),
      ),
      throwsA(isA<NdefFormatException>()),
    );
    expect(
      () => NDEFRecord.decodeStream(
        ByteStream('d100'.toBytes()),
        NDEFRecord.defaultTypeFactory,
      ),
      throwsA(isA<NdefFormatException>()),
    );
  });

  test('all truncated prefixes of a chunked message are rejected', () {
    final bytes = encodeNdefMessage([
      EmptyRecord(),
      TextRecord(text: 'hello 世界'),
    ], chunkSize: 2);
    for (var i = 0; i < bytes.length; i++) {
      expect(
        () => decodeRawNdefMessage(bytes.sublist(0, i)),
        throwsA(isA<NdefFormatException>()),
        reason: 'length $i',
      );
    }
  });
  test('empty and unknown records have no type', () {
    expect(encodeNdefMessage([NDEFRecord()]), 'd00000'.toBytes());
    final bytes = '9000005d000201aa0102'.toBytes();
    final records = decodeRawNdefMessage(bytes);
    expect(records.first, isA<EmptyRecord>());
    expect(records.last, isA<UnknownRecord>());
    expect(encodeNdefMessage(records), bytes);
    expect(
      () => encodeNdefMessage([EmptyRecord()..id = Uint8List(1)]),
      throwsArgumentError,
    );
  });

  test('decodes a chunked text record as one logical record', () {
    final bytes = 'b101045402656e4856000169'.toBytes();
    final record = decodeRawNdefMessage(bytes).single as TextRecord;
    expect(record.text, 'Hi');
    expect(record.flags.CF, isFalse);
    expect(encodeNdefMessage([record], chunkSize: 4), bytes);
    expect(encodeNdefMessage([record]), 'd101055402656e4869'.toBytes());
  });

  test('UTF-8, long chunks, IDs and mixed messages', () {
    final records = [
      EmptyRecord(),
      TextRecord(language: 'zh', text: '你好🌐' * 75)..id = '0102'.toBytes(),
      UnknownRecord(payload: Uint8List(256)),
    ];
    for (final size in [1, 2, 3, 255, 256, 257, 1000]) {
      final bytes = encodeNdefMessage(records, chunkSize: size);
      final decoded = decodeRawNdefMessage(bytes);
      expect(decoded.length, records.length);
      for (var i = 0; i < records.length; i++) {
        expect(decoded[i].isEqual(records[i]), isTrue);
      }
    }
    expect(() => encodeNdefMessage(records, chunkSize: 0), throwsArgumentError);
  });

  test('rejects invalid chunks and reports the offending byte offset', () {
    for (final (hex, offset) in [
      ('d60000', 0),
      ('f50000', 0),
      ('b50000', 3),
      ('b50000d60000', 3),
      ('b50000550000', 3),
      ('b500005e000000', 3),
      ('b5000056010001', 4),
      ('b00000560000', 0),
      ('d101025402', 4),
      ('d101015400', 4),
    ]) {
      expect(
        () => decodeRawNdefMessage(hex.toBytes()),
        throwsA(
          isA<NdefFormatException>().having((e) => e.offset, 'offset', offset),
        ),
        reason: hex,
      );
    }
  });

  test(
    'registry handles partial and chunked messages without global state',
    () {
      const tnf = TypeNameFormat.nfcExternal;
      const name = 'example.org:custom';
      final registry = RecordRegistry()..register(tnf, name, _Custom.new);
      final original = _Custom()..payload = Uint8List(20);
      final bytes = encodeNdefMessage([original], chunkSize: 5);
      expect(
        decodeRawNdefMessage(bytes, typeFactory: registry.create).single,
        isA<_Custom>(),
      );
      expect(
        decodePartialNdefMessage(
          tnf,
          original.type!,
          original.payload!,
          typeFactory: registry.create,
        ),
        isA<_Custom>(),
      );
      expect(decodeRawNdefMessage(bytes).single, isNot(isA<_Custom>()));
      registry.unregister(tnf, name);
      expect(
        decodeRawNdefMessage(bytes, typeFactory: registry.create).single,
        isNot(isA<_Custom>()),
      );
    },
  );
}
