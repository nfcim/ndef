import 'dart:typed_data';

import 'package:test/test.dart';

import 'package:ndef/utilities.dart';

void main() {
  group('ByteUtils', () {
    test('bytesEqual', () {
      expect(ByteUtils.bytesEqual(null, null), isTrue);
      expect(
        ByteUtils.bytesEqual(
          Uint8List.fromList([1, 2, 3]),
          Uint8List.fromList([1, 2]),
        ),
        isFalse,
      );
      expect(
        ByteUtils.bytesEqual(
          Uint8List.fromList([1, 2, 3]),
          Uint8List.fromList([1, 2, 4]),
        ),
        isFalse,
      );
      expect(
        ByteUtils.bytesEqual(
          Uint8List.fromList([1, 2, 3]),
          Uint8List.fromList([1, 2, 3]),
        ),
        isTrue,
      );
      expect(
        ByteUtils.bytesEqual(Uint8List.fromList([1, 2, 3]), null),
        isFalse,
      );
    });

    test('toHexString on empty bytes', () {
      expect(Uint8List(0).toHexString(), "");
      expect(Uint8List.fromList([]).toHexString(), "");
    });
  });

  group('IntRange', () {
    test('contains includes both bounds', () {
      const range = IntRange(0xD800, 0xDBFF);

      expect(range.contains(0xD800), isTrue);
      expect(range.contains(0xDBFF), isTrue);
      expect(range.contains(0xD900), isTrue);
    });

    test('contains excludes values outside the bounds', () {
      const range = IntRange(0xD800, 0xDBFF);

      expect(range.contains(0xD7FF), isFalse);
      expect(range.contains(0xDC00), isFalse);
    });
  });

  group('BytesStartsWith', () {
    test('startsWith is true for a matching prefix', () {
      final bytes = Uint8List.fromList([0xFF, 0xFE, 0x48]);

      expect(bytes.startsWith([0xFF, 0xFE]), isTrue);
    });

    test('startsWith is true for the whole list', () {
      final bytes = Uint8List.fromList([0xFF, 0xFE]);

      expect(bytes.startsWith([0xFF, 0xFE]), isTrue);
    });

    test('startsWith is false for a different prefix', () {
      final bytes = Uint8List.fromList([0xFE, 0xFF, 0x48]);

      expect(bytes.startsWith([0xFF, 0xFE]), isFalse);
    });

    test('startsWith is false when the prefix is longer than the list', () {
      final bytes = Uint8List.fromList([0xFF]);

      expect(bytes.startsWith([0xFF, 0xFE]), isFalse);
    });

    test('startsWith is true for an empty prefix', () {
      final bytes = Uint8List.fromList([0x48]);

      expect(bytes.startsWith([]), isTrue);
    });
  });
}
