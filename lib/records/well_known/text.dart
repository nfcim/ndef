import 'dart:convert';
import 'dart:typed_data';

import 'package:ndef/records/well_known/well_known.dart';
import 'package:ndef/utilities.dart';

/// Text encoding types supported by [TextRecord].
enum TextEncoding {
  /// UTF-8 encoding.
  UTF8,

  /// UTF-16 encoding.
  UTF16,
}

/// The byte order mark (FF FE) that marks UTF-16 text as little-endian.
const _littleEndianBom = [0xFF, 0xFE];

/// The byte order mark (FE FF) that marks UTF-16 text as big-endian.
const _bigEndianBom = [0xFE, 0xFF];

/// The UTF-16 high surrogate code units (D800 to DBFF), which begin a pair.
const _highSurrogates = IntRange(0xD800, 0xDBFF);

/// The UTF-16 low surrogate code units (DC00 to DFFF), which end a pair.
const _lowSurrogates = IntRange(0xDC00, 0xDFFF);

/// A NDEF record containing text with language code.
///
/// This record stores text content along with its encoding (UTF-8 or UTF-16)
/// and a language code (e.g., "en" for English).
class TextRecord extends WellKnownRecord {
  /// The type identifier for Text records.
  static const String classType = "T";

  @override
  String get decodedType {
    return TextRecord.classType;
  }

  static const int classMinPayloadLength = 1;

  @override
  int get minPayloadLength {
    return classMinPayloadLength;
  }

  @override
  String toString() {
    var str = "TextRecord: ";
    str += basicInfoString;
    str += "encoding=$encodingString ";
    str += "language=$language ";
    str += "text=$text";
    return str;
  }

  /// The text encoding type.
  late TextEncoding encoding;
  String? _language;

  /// The text content.
  String? text;

  /// Constructs a [TextRecord] with optional [encoding], [language], and [text].
  TextRecord({this.encoding = TextEncoding.UTF8, String? language, this.text}) {
    if (language != null) {
      this.language = language;
    }
  }

  /// Gets the language code. Encoding uses 'en' when omitted.
  String? get language {
    return _language;
  }

  /// Sets the language code (must be between 1 and 63 characters).
  set language(String? language) {
    if (language != null && (language.length >= 64 || language.isEmpty)) {
      throw RangeError.range(language.length, 1, 63);
    }
    _language = language;
  }

  /// Gets the encoding as a readable string.
  String get encodingString {
    if (encoding == TextEncoding.UTF8) {
      return "UTF-8";
    } else {
      // encoding == TextEncoding.UTF16
      return "UTF-16";
    }
  }

  @override
  Uint8List get payload {
    final languagePayload = ascii.encode(language ?? 'en');
    final content = text;
    if (content == null) throw ArgumentError.notNull('text');
    late List<int> textPayload;
    late int encodingFlag;
    if (encoding == TextEncoding.UTF8) {
      textPayload = utf8.encode(content);
      encodingFlag = 0;
    } else if (encoding == TextEncoding.UTF16) {
      // use UTF-16 LE only in encoding
      List<int> encodedChar = [0xFEFF];
      encodedChar.addAll(content.codeUnits);
      textPayload = Uint16List.fromList(encodedChar).buffer.asUint8List();
      encodingFlag = 1;
    }
    int flag = (encodingFlag << 7) | languagePayload.length;
    return Uint8List.fromList([flag] + languagePayload + textPayload);
  }

  @override
  set payload(Uint8List? payload) {
    var stream = ByteStream(payload!);

    int flag = stream.readByte();
    int languagePayloadLength = flag & 0x3F;

    if (languagePayloadLength == 0) {
      throw FormatException("Language code length must not be zero");
    }

    if (flag >> 7 == 1) {
      encoding = TextEncoding.UTF16;
    } else {
      encoding = TextEncoding.UTF8;
    }

    var languagePayload = stream.readBytes(languagePayloadLength);
    var textPayload = stream.readAll();
    language = ascii.decode(languagePayload);

    if (encoding == TextEncoding.UTF8) {
      text = utf8.decode(textPayload);
    } else if (encoding == TextEncoding.UTF16) {
      // decode UTF-16 manually
      var bytes = textPayload;
      if (bytes.length.isOdd) {
        throw FormatException('Invalid UTF-16 byte length.');
      }
      // NFC Forum Text RTD 1.0, section 3.4: without a BOM, the text is
      // big-endian.
      var end = Endianness.Big;
      var offset = 0;
      if (bytes.startsWith(_littleEndianBom)) {
        end = Endianness.Little;
        offset = _littleEndianBom.length;
      } else if (bytes.startsWith(_bigEndianBom)) {
        offset = _bigEndianBom.length;
      }
      StringBuffer buffer = StringBuffer();
      for (int i = offset; i < bytes.length;) {
        int firstWord = end == Endianness.Little
            ? (bytes[i + 1] << 8) + bytes[i]
            : (bytes[i] << 8) + bytes[i + 1];
        if (_highSurrogates.contains(firstWord)) {
          if (i + 4 > bytes.length) {
            throw FormatException('Truncated UTF-16 surrogate pair.');
          }
          int secondWord = end == Endianness.Little
              ? (bytes[i + 3] << 8) + bytes[i + 2]
              : (bytes[i + 2] << 8) + bytes[i + 3];
          if (!_lowSurrogates.contains(secondWord)) {
            throw FormatException(
              'High surrogate not followed by a low surrogate.',
            );
          }
          int charCode =
              ((firstWord - _highSurrogates.start) << 10) +
              (secondWord - _lowSurrogates.start) +
              0x10000;
          buffer.writeCharCode(charCode);
          i += 4;
        } else {
          if (_lowSurrogates.contains(firstWord)) {
            throw FormatException('Unpaired UTF-16 low surrogate.');
          }
          buffer.writeCharCode(firstWord);
          i += 2;
        }
      }
      text = buffer.toString();
    }
  }
}
