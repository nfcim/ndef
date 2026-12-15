import 'dart:convert';
import 'dart:typed_data';

import 'package:ndef/ndef.dart';
import 'package:ndef/utilities.dart';

/// Represent the flags in the header of a NDEF record.
class NDEFRecordFlags {
  /// Message Begin
  // ignore: non_constant_identifier_names
  bool MB = false;

  /// Message End
  // ignore: non_constant_identifier_names
  bool ME = false;

  /// Chunk Flag
  // ignore: non_constant_identifier_names
  bool CF = false;

  /// Short Record */
  // ignore: non_constant_identifier_names
  bool SR = false;

  /// ID Length */
  // ignore: non_constant_identifier_names
  bool IL = false;

  /// Type Name Format */
  // ignore: non_constant_identifier_names
  int TNF = 0;

  /// Constructs [NDEFRecordFlags] with optional [data] to decode.
  NDEFRecordFlags({int? data}) {
    decode(data);
  }

  /// Encodes the flags into a single byte.
  int encode() {
    if (TNF < 0 || TNF > 7) {
      throw RangeError.range(TNF, 0, 7, "TNF");
    }
    return (MB.toInt() << 7) |
        (ME.toInt() << 6) |
        (CF.toInt() << 5) |
        (SR.toInt() << 4) |
        (IL.toInt() << 3) |
        (TNF & 7);
  }

  /// Decodes the flags from a single byte [data].
  void decode(int? data) {
    if (data != null) {
      if (data < 0 || data >= 256) {
        throw RangeError.range(data, 0, 255);
      }

      MB = ((data >> 7) & 1) == 1;
      ME = ((data >> 6) & 1) == 1;
      CF = ((data >> 5) & 1) == 1;
      SR = ((data >> 4) & 1) == 1;
      IL = ((data >> 3) & 1) == 1;
      TNF = data & 7;
    }
  }

  /// Resets the Message Begin (MB) and Message End (ME) flags to false.
  void resetPositionFlag() {
    MB = false;
    ME = false;
  }
}

/// The TNF (Type Name Format) field of a NDEF record.
///
/// Defines the structure and meaning of the type field.
enum TypeNameFormat {
  /// Empty record (no type, ID, or payload).
  empty,

  /// NFC Forum well-known type.
  nfcWellKnown,

  /// Media type (RFC 2046).
  media,

  /// Absolute URI (RFC 3986).
  absoluteURI,

  /// NFC Forum external type.
  nfcExternal,

  /// Unknown type.
  unknown,

  /// Unchanged (for chunked records).
  unchanged,
}

/// Construct an instance of a specific type (subclass) of [NDEFRecord] according to [tnf] and [classType]
typedef TypeFactory = NDEFRecord Function(TypeNameFormat tnf, String classType);

/// A malformed record, with a byte offset into the message or partial payload.
class NdefFormatException extends FormatException {
  /// The underlying decoder failure, if any.
  final Object? cause;
  const NdefFormatException(String message, int offset, {this.cause})
    : super(message, null, offset);
}

/// Per-decoder type registrations. Pass [create] as the decoder's typeFactory.
class RecordRegistry {
  final _builders = <(TypeNameFormat, String), NDEFRecord Function()>{};

  /// Factory used for unregistered types.
  final TypeFactory fallback;
  RecordRegistry({this.fallback = NDEFRecord.defaultTypeFactory});

  /// Add or replace a constructor for this exact type.
  void register(
    TypeNameFormat tnf,
    String type,
    NDEFRecord Function() builder,
  ) {
    _builders[(tnf, type)] = builder;
  }

  /// Restore the fallback for this type.
  void unregister(TypeNameFormat tnf, String type) {
    _builders.remove((tnf, type));
  }

  /// Create a fresh record for the decoder to populate.
  NDEFRecord create(TypeNameFormat tnf, String type) =>
      _builders[(tnf, type)]?.call() ?? fallback(tnf, type);
}

/// The base class of all types of records.
/// Also represents an record of unknown type.
class NDEFRecord {
  /// String representations of the TNF values.
  static const List<String> tnfString = [
    "",
    "urn:nfc:wkt:",
    "",
    "",
    "urn:nfc:ext:",
    "unknown",
    "unchanged",
  ];

  /// Predefined TNF of a specific record type.
  static const TypeNameFormat? classTnf = null;

  /// Gets the Type Name Format of this record.
  TypeNameFormat get tnf {
    return TypeNameFormat.values[flags.TNF];
  }

  /// Sets the Type Name Format of this record.
  set tnf(TypeNameFormat tnf) {
    flags.TNF = TypeNameFormat.values.indexOf(tnf);
  }

  /// The raw encoded type bytes.
  Uint8List? encodedType;

  /// Sets the decoded type string, encoding it to UTF-8 bytes.
  set decodedType(String? decodedType) {
    encodedType = utf8.encode(decodedType!);
  }

  /// Gets the type as a decoded UTF-8 string.
  String? get decodedType {
    if (encodedType == null) {
      return null;
    }
    return utf8.decode(encodedType!);
  }

  /// Sets the type as raw bytes.
  set type(Uint8List? type) {
    encodedType = type;
  }

  /// Gets the type as raw bytes.
  Uint8List? get type {
    if (encodedType != null) {
      return encodedType;
    } else {
      // no encodedType set, might be a directly initialized subclass
      if (decodedType == null) {
        return null;
      } else {
        return utf8.encode(decodedType!);
      }
    }
  }

  /// Gets the full qualified type including TNF prefix.
  String? get fullType {
    if (decodedType == null) {
      return null;
    }
    return tnfString[flags.TNF] + decodedType!;
  }

  /// Hex String of id, return "(empty)" when the id bytes is null
  String get idString {
    return id?.toHexString() ?? '(empty)';
  }

  /// Sets the ID from a string value.
  set idString(String value) {
    id = latin1.encode(value);
  }

  /// The minimum payload length for this record type.
  static const int classMinPayloadLength = 0;

  /// The maximum payload length for this record type, null means no limit.
  static const int? classMaxPayloadLength = null;

  /// Gets the minimum payload length for this record instance.
  int get minPayloadLength {
    return classMinPayloadLength;
  }

  /// Gets the maximum payload length for this record instance.
  int? get maxPayloadLength {
    return classMaxPayloadLength;
  }

  /// Gets a basic information string containing ID, TNF, and type.
  String get basicInfoString {
    var str = "id=$idString ";
    str += "typeNameFormat=$tnf ";
    str += "type=$decodedType ";
    return str;
  }

  @override
  String toString() {
    var str = "Record: ";
    str += basicInfoString;
    str += "payload=${(payload?.toHexString()) ?? '(null)'}";
    return str;
  }

  /// The ID of the record (optional).
  Uint8List? id;

  /// The payload data of the record.
  Uint8List? payload;

  /// The flags header of the record.
  late NDEFRecordFlags flags;

  /// Constructs an [NDEFRecord] with optional [tnf], [type], [id], and [payload].
  NDEFRecord({
    TypeNameFormat? tnf,
    Uint8List? type,
    this.id,
    Uint8List? payload,
  }) {
    flags = NDEFRecordFlags();
    if (tnf == null) {
      flags.TNF = TypeNameFormat.values.indexOf(this.tnf);
    } else {
      if (this.tnf != TypeNameFormat.empty) {
        throw ArgumentError("TNF has not been set in subclass of Record");
      }
      this.tnf = tnf;
    }
    this.type = type;
    // some subclasses' setters require payload != null
    if (payload != null) {
      this.payload = payload;
    }
  }

  /// Construct an instance of a specific type (subclass) of [NDEFRecord] according to tnf and type
  static NDEFRecord defaultTypeFactory(TypeNameFormat tnf, String classType) {
    NDEFRecord record;
    if (tnf == TypeNameFormat.empty) return EmptyRecord();
    if (tnf == TypeNameFormat.unknown) return UnknownRecord();
    if (tnf == TypeNameFormat.nfcWellKnown) {
      if (classType == ServiceParameterRecord.classType) {
        return ServiceParameterRecord();
      }
      if (classType == ServiceSelectRecord.classType) {
        return ServiceSelectRecord();
      }
      if (classType == TnepStatusRecord.classType) return TnepStatusRecord();
      if (classType == UriRecord.classType) {
        record = UriRecord();
      } else if (classType == TextRecord.classType) {
        record = TextRecord();
      } else if (classType == SmartPosterRecord.classType) {
        record = SmartPosterRecord();
      } else if (classType == SignatureRecord.classType) {
        record = SignatureRecord();
      } else if (classType == HandoverRequestRecord.classType) {
        record = HandoverRequestRecord();
      } else if (classType == HandoverSelectRecord.classType) {
        record = HandoverSelectRecord();
      } else if (classType == HandoverMediationRecord.classType) {
        record = HandoverMediationRecord();
      } else if (classType == HandoverInitiateRecord.classType) {
        record = HandoverInitiateRecord();
      } else if (classType == HandoverCarrierRecord.classType) {
        record = HandoverCarrierRecord();
      } else if (classType == DeviceInformationRecord.classType) {
        record = DeviceInformationRecord();
      } else {
        record = WellKnownRecord();
      }
    } else if (tnf == TypeNameFormat.media) {
      if (classType == CalendarRecord.classType) return CalendarRecord();
      if (classType == BluetoothEasyPairingRecord.classType) {
        record = BluetoothEasyPairingRecord();
      } else if (classType == BluetoothLowEnergyRecord.classType) {
        record = BluetoothLowEnergyRecord();
      } else if (classType == WifiRecord.classType) {
        record = WifiRecord();
      } else if (classType == VCardRecord.classType) {
        record = VCardRecord();
      } else {
        record = MimeRecord();
      }
    } else if (tnf == TypeNameFormat.absoluteURI) {
      record = AbsoluteUriRecord();
    } else if (tnf == TypeNameFormat.nfcExternal) {
      if (classType == AARRecord.classType) {
        record = AARRecord();
      } else {
        record = ExternalRecord();
      }
    } else {
      record = NDEFRecord(tnf: tnf);
    }
    return record;
  }

  /// Decode a [NDEFRecord] record from raw data.
  static NDEFRecord doDecode(
    TypeNameFormat tnf,
    Uint8List type,
    Uint8List payload, {
    Uint8List? id,
    TypeFactory typeFactory = NDEFRecord.defaultTypeFactory,
  }) {
    return _decode(tnf, type, payload, id, typeFactory, 0, 0);
  }

  static NDEFRecord _decode(
    TypeNameFormat tnf,
    Uint8List type,
    Uint8List payload,
    Uint8List? id,
    TypeFactory factory,
    int typeOffset,
    int payloadOffset,
  ) {
    if (tnf == TypeNameFormat.unchanged) {
      throw NdefFormatException('Unexpected continuation chunk', typeOffset);
    }
    final untyped =
        tnf == TypeNameFormat.empty || tnf == TypeNameFormat.unknown;
    if (type.isEmpty != untyped) {
      throw NdefFormatException('Invalid type length for $tnf', typeOffset);
    }
    if (tnf == TypeNameFormat.empty && (id != null || payload.isNotEmpty)) {
      throw NdefFormatException('Empty record has data', payloadOffset);
    }
    final String name;
    try {
      name = utf8.decode(type);
    } on FormatException catch (e) {
      throw NdefFormatException(
        'Invalid record type',
        typeOffset + (e.offset ?? 0),
        cause: e,
      );
    }
    final record = factory(tnf, name);
    final max = record.maxPayloadLength;
    if (payload.length < record.minPayloadLength ||
        (max != null && payload.length > max)) {
      throw NdefFormatException(
        'Invalid payload length ${payload.length} for $name',
        payloadOffset,
      );
    }
    record.id = id;
    record.type = type;
    try {
      record.payload = payload;
    } on FormatException catch (e) {
      throw NdefFormatException(e.message, payloadOffset, cause: e);
    } on ArgumentError catch (e) {
      throw NdefFormatException(
        'Invalid payload for $name',
        payloadOffset,
        cause: e,
      );
    }
    return record;
  }

  /// Read one logical record, reassembling chunks before decoding the payload.
  static NDEFRecord decodeStream(ByteStream stream, TypeFactory typeFactory) {
    final start = stream.readLength;
    final first = NDEFRecordFlags(data: stream.readByte());
    if (first.TNF >= TypeNameFormat.unchanged.index) {
      throw NdefFormatException(
        'Reserved TNF or unexpected continuation',
        start,
      );
    }
    final tnf = TypeNameFormat.values[first.TNF];
    var flags = first;
    final bytes = BytesBuilder(copy: false);
    late Uint8List type;
    Uint8List? id;
    late int typeOffset, payloadOffset;
    while (true) {
      final offset = stream.readLength - 1;
      if (flags.CF && flags.ME) {
        throw NdefFormatException('Non-final chunk has ME set', offset);
      }
      final firstChunk = identical(flags, first);
      if (!firstChunk &&
          (flags.MB ||
              flags.IL ||
              flags.TNF != TypeNameFormat.unchanged.index)) {
        throw NdefFormatException('Invalid continuation flags', offset);
      }
      final typeLength = stream.readByte();
      final length = flags.SR ? stream.readByte() : stream.readInt(4);
      if (firstChunk) {
        if (tnf == TypeNameFormat.empty &&
            (flags.IL || flags.CF || length != 0)) {
          throw NdefFormatException('Invalid empty record', offset);
        }
        final idLength = flags.IL ? stream.readByte() : 0;
        typeOffset = stream.readLength;
        type = stream.readBytes(typeLength);
        if (flags.IL) id = stream.readBytes(idLength);
        payloadOffset = stream.readLength;
      } else if (typeLength != 0) {
        throw NdefFormatException('Continuation has a type', offset + 1);
      }
      bytes.add(stream.readBytes(length));
      if (!flags.CF) break;
      flags = NDEFRecordFlags(data: stream.readByte());
    }
    final payload = bytes.takeBytes();
    final record = _decode(
      tnf,
      type,
      payload,
      id,
      typeFactory,
      typeOffset,
      payloadOffset,
    );
    if (first.CF) {
      first.CF = false;
      first.ME = flags.ME;
      first.SR = payload.length < 256;
    }
    record.flags = first;
    return record;
  }

  /// Encode this [NDEFRecord] to raw byte data.
  Uint8List encode() => encodeChunked(null);

  /// Encode using at most [chunkSize] payload bytes per physical record.
  /// A null size produces one physical record.
  Uint8List encodeChunked(int? chunkSize) {
    if (chunkSize != null && chunkSize <= 0) {
      throw ArgumentError.value(chunkSize, 'chunkSize', 'Must be positive');
    }
    final empty = tnf == TypeNameFormat.empty;
    final untyped = empty || tnf == TypeNameFormat.unknown;
    final encodedType = type ?? (untyped ? Uint8List(0) : null);
    if (encodedType == null) {
      throw ArgumentError.notNull("type");
    }
    // Subclasses can construct the entire payload on each getter call.
    final encodedPayload = payload ?? (empty ? Uint8List(0) : null);
    if (encodedPayload == null) {
      throw ArgumentError.notNull("payload");
    }
    final encodedId = id;
    RangeError.checkValueInInterval(encodedType.length, 0, 255, "type.length");
    if (encodedId != null) {
      RangeError.checkValueInInterval(encodedId.length, 0, 255, "id.length");
    }

    if (encodedType.isEmpty != untyped ||
        tnf == TypeNameFormat.unchanged ||
        (empty && (encodedId != null || encodedPayload.isNotEmpty))) {
      throw ArgumentError('Invalid type, ID or payload for $tnf');
    }
    flags.IL = encodedId != null;
    flags.SR = encodedPayload.length < 256;
    final result = BytesBuilder(copy: false);
    var pos = 0;
    do {
      final end = chunkSize == null
          ? encodedPayload.length
          : (pos + chunkSize).clamp(pos, encodedPayload.length);
      final first = pos == 0;
      final length = end - pos;
      final header = NDEFRecordFlags()
        ..TNF = first ? flags.TNF : TypeNameFormat.unchanged.index
        ..MB = first && flags.MB
        ..ME = end == encodedPayload.length && flags.ME
        ..CF = end < encodedPayload.length
        ..SR = length < 256
        ..IL = first && flags.IL;
      result.add([
        header.encode(),
        first ? encodedType.length : 0,
        if (header.SR) length else ...ByteUtils.intToBytes(length, 4),
        if (header.IL) encodedId!.length,
        if (first) ...encodedType,
        if (first) ...?encodedId,
      ]);
      result.add(Uint8List.sublistView(encodedPayload, pos, end));
      pos = end;
    } while (pos < encodedPayload.length);
    return result.takeBytes();
  }

  /// Checks if this record is equal to [other] by comparing TNF, type, ID, and payload.
  bool isEqual(NDEFRecord other) {
    return tnf == other.tnf &&
        ByteUtils.bytesEqual(type, other.type) &&
        ByteUtils.bytesEqual(id, other.id) &&
        ByteUtils.bytesEqual(payload, other.payload);
  }
}

/// A TNF_EMPTY record with no type, ID or payload.
class EmptyRecord extends NDEFRecord {
  EmptyRecord() : super(type: Uint8List(0), payload: Uint8List(0));
}

/// A TNF_UNKNOWN record carrying uninterpreted bytes and an optional ID.
class UnknownRecord extends NDEFRecord {
  UnknownRecord({Uint8List? payload, super.id})
    : super(
        tnf: TypeNameFormat.unknown,
        type: Uint8List(0),
        payload: payload ?? Uint8List(0),
      );
}
