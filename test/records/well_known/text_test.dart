import 'dart:typed_data';

import 'package:test/test.dart';

import 'package:ndef/ndef.dart';
import '../../helpers.dart';

void main() {
  group('TextRecord', () {
    test('encode and decode UTF-8', () {
      var hexStrings = [
        "d1010f5402656e48656c6c6f20576f726c6421",
      ];
      var messages = [
        [TextRecord(language: 'en', text: 'Hello World!')],
      ];

      testParse(hexStrings, messages);
      testGenerate(hexStrings, messages);
    });

    test('encode and decode UTF-16', () {
      var hexStrings = [
        "d101145485656d6f6a69fffe3dd801de3dd802de3ed828dd",
      ];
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
        "d1010954" "82656e" "feff00480069",
      ];
      var messages = [
        [
          TextRecord(
            language: 'en',
            text: 'Hi',
            encoding: TextEncoding.UTF16,
          ),
        ],
      ];

      testParse(hexStrings, messages);
    });

    test('decode UTF-16 without a byte order mark throws', () {
      // FF 00 is not a byte order mark, so this must not be read as UTF-16LE.
      expect(
        () => decodePartialNdefMessage(
          TypeNameFormat.nfcWellKnown,
          Uint8List.fromList([0x54]),
          Uint8List.fromList(
            [0x82, 0x65, 0x6E, 0xFF, 0x00, 0x48, 0x00, 0x69, 0x00],
          ),
        ),
        throwsArgumentError,
      );
    });

    test('payload length > 255 bytes', () {
      var hexStrings = [
        "c1010000013b5402656e4142434445464748494a4b4c4d4e4f505152535455565758595a4142434445464748494a4b4c4d4e4f505152535455565758595a4142434445464748494a4b4c4d4e4f505152535455565758595a4142434445464748494a4b4c4d4e4f505152535455565758595a4142434445464748494a4b4c4d4e4f505152535455565758595a4142434445464748494a4b4c4d4e4f505152535455565758595a4142434445464748494a4b4c4d4e4f505152535455565758595a4142434445464748494a4b4c4d4e4f505152535455565758595a4142434445464748494a4b4c4d4e4f505152535455565758595a4142434445464748494a4b4c4d4e4f505152535455565758595a4142434445464748494a4b4c4d4e4f505152535455565758595a4142434445464748494a4b4c4d4e4f505152535455565758595a",
      ];
      var messages = [
        [
          TextRecord(
            language: 'en',
            text: 'ABCDEFGHIJKLMNOPQRSTUVWXYZ' * 12,
          ),
        ],
      ];

      testParse(hexStrings, messages);
      testGenerate(hexStrings, messages);
    });
  });
}
