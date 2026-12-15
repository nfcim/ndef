import 'dart:typed_data';

import 'package:test/test.dart';

import 'package:ndef/ndef.dart';
import 'package:ndef/utilities.dart';

class _CountingRecord extends MimeRecord {
  _CountingRecord() : super(decodedType: 'text/plain');

  int reads = 0;

  @override
  Uint8List get payload {
    reads++;
    return Uint8List(256);
  }
}

void main() {
  test('encoding computes a dynamic payload only once per record', () {
    final record = _CountingRecord()..id = Uint8List.fromList([1, 2]);
    final encoded = encodeNdefMessage([record]);
    expect(record.reads, 1);
    final decoded = decodeRawNdefMessage(encoded).single;
    expect(decoded.flags.SR, isFalse);
    expect(decoded.payload, hasLength(256));
    expect(decoded.id, [1, 2]);
  });

  test('empty records can be compared without a type', () {
    expect(NDEFRecord().isEqual(NDEFRecord()), isTrue);
  });

  group('NDEFRecord blank construction', () {
    test('empty record defaults', () {
      var record = NDEFRecord();
      expect(record.tnf, TypeNameFormat.empty);
      expect(record.decodedType, isNull);
      expect(record.type, isNull);
      expect(record.fullType, isNull);
      expect(record.minPayloadLength, 0);
      expect(record.maxPayloadLength, isNull);
      expect(record.payload, isNull);
    });

    test('UriRecord defaults', () {
      var record = UriRecord();
      expect(record.tnf, TypeNameFormat.nfcWellKnown);
      expect(record.decodedType, 'U');
      expect(
        ByteUtils.bytesEqual(record.type, Uint8List.fromList([85])),
        isTrue,
      );
      expect(record.fullType, "urn:nfc:wkt:U");
      expect(record.minPayloadLength, 1);
      expect(record.maxPayloadLength, isNull);
      expect(record.prefix, isNull);
      expect(record.iriString, isNull);
      expect(record.uriString, isNull);
      expect(record.uri, isNull);
      expect(record.payload, isNull);
    });

    test('TextRecord defaults', () {
      var record = TextRecord();
      expect(record.encoding, TextEncoding.UTF8);
      expect(record.encodingString, "UTF-8");
      expect(record.language, isNull);
      expect(record.text, isNull);
    });

    test('WellKnownRecord defaults', () {
      var record = WellKnownRecord();
      expect(record.tnf, TypeNameFormat.nfcWellKnown);
      expect(record.payload, isNull);
      expect(record.id, isNull);
    });
  });

  group('NDEFRecord exceptions', () {
    test('invalid URI prefix throws ArgumentError', () {
      expect(() {
        UriRecord().prefix = "test";
      }, throwsArgumentError);
    });
  });
}
