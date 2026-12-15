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
export 'records/media/mime.dart';
export 'records/media/vcard.dart';
export 'records/media/wifi.dart';
export 'records/well_known/device_info.dart';
export 'records/well_known/handover.dart';
export 'records/well_known/signature.dart';
export 'records/well_known/smart_poster.dart';
export 'records/well_known/text.dart';
export 'records/well_known/uri.dart';
export 'records/well_known/well_known.dart';

/// Decode raw NDEF messages (containing at least one [NDEFRecord]) from byte array
List<NDEFRecord> decodeRawNdefMessage(
  Uint8List data, {
  TypeFactory typeFactory = NDEFRecord.defaultTypeFactory,
}) {
  if (data.isEmpty) {
    throw FormatException("An NDEF message must contain at least one record");
  }
  var records = <NDEFRecord>[];
  var stream = ByteStream(data);
  while (!stream.isEnd()) {
    var record = NDEFRecord.decodeStream(stream, typeFactory);
    if (records.isEmpty) {
      if (!record.flags.MB) {
        throw FormatException("MB flag is not set in first record");
      }
    } else {
      if (record.flags.MB) {
        throw FormatException("MB flag is set in middle record");
      }
    }
    if (record.flags.ME && !stream.isEnd()) {
      throw FormatException("Unexpected data after the last record");
    }
    records.add(record);
  }
  if (!records.last.flags.ME) {
    throw FormatException("ME flag is not set in last record");
  }
  if (records.last.flags.CF) {
    throw FormatException("CF flag is set in last record");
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
}) {
  var decoded = NDEFRecord.doDecode(tnf, type, payload, id: id);
  return decoded;
}

/// Encode an NDEF message (containing several [NDEFRecord]s) to byte array.
/// Set [canonicalize] to set the MB and ME fields automatically in the first / last record.
Uint8List encodeNdefMessage(
  List<NDEFRecord> records, {
  bool canonicalize = true,
}) {
  var encoded = <int>[];
  for (var i = 0; i < records.length; i++) {
    final record = records[i];
    if (canonicalize) {
      record.flags.MB = i == 0;
      record.flags.ME = i == records.length - 1;
    }
    encoded.addAll(record.encode());
  }

  return Uint8List.fromList(encoded);
}
