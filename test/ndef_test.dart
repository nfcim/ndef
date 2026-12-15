import 'dart:typed_data';

import 'package:ndef/ndef.dart';
import 'package:ndef/utilities.dart';
import 'package:test/test.dart';

void main() {
  group('decodeRawNdefMessage', () {
    test('rejects empty input', () {
      expect(() => decodeRawNdefMessage(Uint8List(0)), throwsFormatException);
    });

    test('rejects a reserved TNF', () {
      expect(
        () => decodeRawNdefMessage('d70000'.toBytes()),
        throwsFormatException,
      );
    });

    test('rejects records after the message end flag', () {
      expect(
        () => decodeRawNdefMessage('d00000500000'.toBytes()),
        throwsFormatException,
      );
    });

    test('enforces the maximum payload length for smart poster actions', () {
      List<NDEFRecord> decode(String hex) => decodeRawNdefMessage(
        hex.toBytes(),
        typeFactory: SmartPosterRecord.typeFactory,
      );

      expect(
        (decode('d1030161637401').single as ActionRecord).action,
        Action.save,
      );
      expect(() => decode('d103026163740100'), throwsFormatException);
    });
  });

  group('encodeNdefMessage', () {
    test('preserves position flags when canonicalization is disabled', () {
      final record = decodeRawNdefMessage('d00000'.toBytes()).single;
      final encoded = encodeNdefMessage([record], canonicalize: false);
      expect(encoded, 'd00000'.toBytes());
      expect(record.flags.MB, isTrue);
      expect(record.flags.ME, isTrue);
    });

    test('sets flags per position when a record is reused', () {
      final record = UriRecord.fromString('https://example.org');
      final encoded = encodeNdefMessage([record, record, record]);
      final decoded = decodeRawNdefMessage(encoded);
      expect(decoded.map((r) => r.flags.MB), [true, false, false]);
      expect(decoded.map((r) => r.flags.ME), [false, false, true]);
    });
  });
}
