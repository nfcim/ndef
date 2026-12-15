/// A Dart library to decode & encode NDEF records.
///
/// This library supports multiple types of NDEF (NFC Data Exchange Format) records
/// including well-known, media, absolute URI, and external records.
///
/// Use [decodeRawNdefMessage] to decode raw NDEF messages from byte arrays,
/// [decodePartialNdefMessage] to decode individual records with separate parts,
/// and [encodeNdefMessage] to encode NDEF messages to byte arrays.
library;

import 'dart:typed_data';

import 'package:ndef/record.dart';
import 'package:ndef/utilities.dart';

// export all types of records as library
export 'record.dart';
export 'records/absolute_uri.dart';
export 'records/external/android_application.dart';
export 'records/external/external.dart';
export 'records/media/bluetooth.dart';
export 'records/media/calendar.dart';
export 'records/media/mime.dart';
export 'records/media/vcard.dart';
export 'records/media/wifi.dart';
export 'records/well_known/device_info.dart';
export 'records/well_known/handover.dart';
export 'records/well_known/opaque.dart';
export 'records/well_known/signature.dart';
export 'records/well_known/smart_poster.dart';
export 'records/well_known/text.dart';
export 'records/well_known/tnep.dart';
export 'records/well_known/uri.dart';
export 'records/well_known/well_known.dart';
export 'records/well_known/wlc.dart';

/// Decode one NDEF message. Physical chunks are joined before invoking [typeFactory].
///
/// Throws [NdefFormatException] for malformed input. Its offset identifies the
/// offending header field or the start of the malformed type or payload.
List<NDEFRecord> decodeRawNdefMessage(
  Uint8List data, {
  TypeFactory typeFactory = NDEFRecord.defaultTypeFactory,
}) {
  final records = <NDEFRecord>[];
  final stream = ByteStream(data);
  while (!stream.isEnd()) {
    final start = stream.readLength;
    final record = NDEFRecord.decodeStream(stream, typeFactory);
    if (record.flags.MB != records.isEmpty) {
      throw NdefFormatException('Invalid message begin flag', start);
    }
    if (record.flags.ME && !stream.isEnd()) {
      throw NdefFormatException('Data after message end', stream.readLength);
    }
    records.add(record);
  }
  if (records.isEmpty || !records.last.flags.ME) {
    throw NdefFormatException('Missing message end', stream.readLength);
  }
  return records;
}

/// Decode a NDEF record, providing its parts separately.
/// This is most useful in mobile environment because the APIs will give you these information in a separate manner.
NDEFRecord decodePartialNdefMessage(
  TypeNameFormat tnf,
  Uint8List type,
  Uint8List payload, {
  Uint8List? id,
  TypeFactory typeFactory = NDEFRecord.defaultTypeFactory,
}) {
  return NDEFRecord.doDecode(
    tnf,
    type,
    payload,
    id: id,
    typeFactory: typeFactory,
  );
}

/// Encode an NDEF message (containing several [NDEFRecord]s) to byte array.
/// Set [chunkSize] to limit the payload bytes per physical chunk.
/// Set [canonicalize] to set the MB and ME fields automatically in the first / last record.
Uint8List encodeNdefMessage(
  List<NDEFRecord> records, {
  bool canonicalize = true,
  int? chunkSize,
}) {
  if (chunkSize != null && chunkSize <= 0) {
    throw ArgumentError.value(chunkSize, 'chunkSize', 'Must be positive');
  }
  final encoded = BytesBuilder(copy: false);
  for (var i = 0; i < records.length; i++) {
    final record = records[i];
    if (canonicalize) {
      record.flags.MB = i == 0;
      record.flags.ME = i == records.length - 1;
    }
    encoded.add(
      chunkSize == null ? record.encode() : record.encodeChunked(chunkSize),
    );
  }

  return encoded.takeBytes();
}
