import 'dart:typed_data';

import 'package:test/test.dart';

import 'package:ndef/ndef.dart';
import '../../helpers.dart';

void main() {
  test(
    'text defaults to English and missing content gives an argument error',
    () {
      final encoded = encodeNdefMessage([TextRecord(text: 'Hello')]);
      expect(
        (decodeRawNdefMessage(encoded).single as TextRecord).language,
        'en',
      );
      expect(() => TextRecord().encode(), throwsArgumentError);
    },
  );
  group('TextRecord', () {
    test('encode and decode UTF-8', () {
      var hexStrings = ["d1010f5402656e48656c6c6f20576f726c6421"];
      var messages = [
        [TextRecord(language: 'en', text: 'Hello World!')],
      ];

      testParse(hexStrings, messages);
      testGenerate(hexStrings, messages);
    });

    test('encode and decode UTF-16', () {
      var hexStrings = ["d101145485656d6f6a69fffe3dd801de3dd802de3ed828dd"];
      var messages = [
        [
          TextRecord(
            language: 'emoji',
            text: '😁😂🤨',
            encoding: TextEncoding.UTF16,
          ),
        ],
      ];

      testParse(hexStrings, messages);
      testGenerate(hexStrings, messages);
    });

    test('decode UTF-16 with a big-endian byte order mark', () {
      // Status byte 0x82: UTF-16 flag, language length 2. Text is the
      // big-endian BOM (FE FF) followed by "Hi".
      var hexStrings = [
        "d1010954"
            "82656e"
            "feff00480069",
      ];
      var messages = [
        [TextRecord(language: 'en', text: 'Hi', encoding: TextEncoding.UTF16)],
      ];

      testParse(hexStrings, messages);
    });

    test('decode UTF-16 with a BOM followed by a leading U+FEFF', () {
      // Status byte 0x82: UTF-16 flag, language length 2. Text is the
      // big-endian BOM (FE FF), then U+FEFF (FE FF), then "H". Only the first
      // two bytes are the BOM, so U+FEFF must be kept.
      var record =
          decodePartialNdefMessage(
                TypeNameFormat.nfcWellKnown,
                Uint8List.fromList([0x54]),
                Uint8List.fromList([
                  0x82,
                  0x65,
                  0x6E,
                  0xFE,
                  0xFF,
                  0xFE,
                  0xFF,
                  0x00,
                  0x48,
                ]),
              )
              as TextRecord;

      expect(record.text, '\uFEFFH');
    });

    test('decode UTF-16 with a little-endian byte order mark', () {
      // Status byte 0x82: UTF-16 flag, language length 2. Text is the
      // little-endian BOM (FF FE) followed by "Hi".
      var record =
          decodePartialNdefMessage(
                TypeNameFormat.nfcWellKnown,
                Uint8List.fromList([0x54]),
                Uint8List.fromList([
                  0x82,
                  0x65,
                  0x6E,
                  0xFF,
                  0xFE,
                  0x48,
                  0x00,
                  0x69,
                  0x00,
                ]),
              )
              as TextRecord;

      expect(record.text, 'Hi');
    });

    test('decode UTF-16 without a byte order mark as big-endian', () {
      // Status byte 0x82: UTF-16 flag, language length 2. Text is "Hi" with
      // no BOM, so it is big-endian.
      var record =
          decodePartialNdefMessage(
                TypeNameFormat.nfcWellKnown,
                Uint8List.fromList([0x54]),
                Uint8List.fromList([0x82, 0x65, 0x6E, 0x00, 0x48, 0x00, 0x69]),
              )
              as TextRecord;

      expect(record.text, 'Hi');
    });

    test('decode UTF-16 without a byte order mark that starts with FF', () {
      // U+FF21 (fullwidth "A") is FF 21 in big-endian. It must not be read as
      // a little-endian BOM, which needs FF FE.
      var record =
          decodePartialNdefMessage(
                TypeNameFormat.nfcWellKnown,
                Uint8List.fromList([0x54]),
                Uint8List.fromList([0x82, 0x65, 0x6E, 0xFF, 0x21, 0x00, 0x69]),
              )
              as TextRecord;

      expect(record.text, '\uFF21i');
    });

    test(
      'decode UTF-16 with a high surrogate not followed by a low one throws',
      () {
        expect(
          () => decodePartialNdefMessage(
            TypeNameFormat.nfcWellKnown,
            Uint8List.fromList([0x54]),
            Uint8List.fromList([0x82, 0x65, 0x6E, 0xD8, 0x00, 0x00, 0x41]),
          ),
          throwsFormatException,
        );
      },
    );

    test('decode UTF-16 with an unpaired low surrogate throws', () {
      // Text is DC 00, a low surrogate with no high surrogate before it.
      expect(
        () => decodePartialNdefMessage(
          TypeNameFormat.nfcWellKnown,
          Uint8List.fromList([0x54]),
          Uint8List.fromList([0x82, 0x65, 0x6E, 0xDC, 0x00]),
        ),
        throwsFormatException,
      );
    });

    test('decode UTF-16 with a truncated surrogate pair throws', () {
      // Text is D8 3D, a high surrogate with no low surrogate after it.
      expect(
        () => decodePartialNdefMessage(
          TypeNameFormat.nfcWellKnown,
          Uint8List.fromList([0x54]),
          Uint8List.fromList([0x82, 0x65, 0x6E, 0xD8, 0x3D]),
        ),
        throwsFormatException,
      );
    });

    test('decode big-endian UTF-16 with a valid surrogate pair', () {
      // Text is the big-endian BOM (FE FF), then U+1F601 as D8 3D DE 01.
      var record =
          decodePartialNdefMessage(
                TypeNameFormat.nfcWellKnown,
                Uint8List.fromList([0x54]),
                Uint8List.fromList([
                  0x82,
                  0x65,
                  0x6E,
                  0xFE,
                  0xFF,
                  0xD8,
                  0x3D,
                  0xDE,
                  0x01,
                ]),
              )
              as TextRecord;

      expect(record.text, '\u{1F601}');
    });

    test('decode UTF-16 with an odd number of bytes throws', () {
      expect(
        () => decodePartialNdefMessage(
          TypeNameFormat.nfcWellKnown,
          Uint8List.fromList([0x54]),
          Uint8List.fromList([0x82, 0x65, 0x6E, 0x00, 0x48, 0x00]),
        ),
        throwsFormatException,
      );
    });

    test('payload length > 255 bytes', () {
      var hexStrings = [
        "c1010000013b5402656e4142434445464748494a4b4c4d4e4f505152535455565758595a4142434445464748494a4b4c4d4e4f505152535455565758595a4142434445464748494a4b4c4d4e4f505152535455565758595a4142434445464748494a4b4c4d4e4f505152535455565758595a4142434445464748494a4b4c4d4e4f505152535455565758595a4142434445464748494a4b4c4d4e4f505152535455565758595a4142434445464748494a4b4c4d4e4f505152535455565758595a4142434445464748494a4b4c4d4e4f505152535455565758595a4142434445464748494a4b4c4d4e4f505152535455565758595a4142434445464748494a4b4c4d4e4f505152535455565758595a4142434445464748494a4b4c4d4e4f505152535455565758595a4142434445464748494a4b4c4d4e4f505152535455565758595a",
      ];
      var messages = [
        [TextRecord(language: 'en', text: 'ABCDEFGHIJKLMNOPQRSTUVWXYZ' * 12)],
      ];

      testParse(hexStrings, messages);
      testGenerate(hexStrings, messages);
    });
  });
}
