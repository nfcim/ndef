import 'dart:convert';
import 'dart:typed_data';

import 'package:ndef/records/well_known/well_known.dart';

int _byte(int value) => RangeError.checkValueInInterval(value, 0, 255);

/// A TNEP service advertisement (Tp). Timing fields use their wire codes.
class ServiceParameterRecord extends WellKnownRecord {
  static const classType = 'Tp';

  /// Packed major/minor TNEP version.
  int version;

  /// UTF-8 service URI.
  String serviceName;
  int communicationMode;
  int minWaitingTime;
  int maxWaitingTimeExtensions;

  /// Largest supported NDEF message in bytes.
  int maxNdefSize;

  ServiceParameterRecord({
    this.serviceName = '',
    this.version = 0x10,
    this.communicationMode = 0,
    this.minWaitingTime = 0,
    this.maxWaitingTimeExtensions = 0,
    this.maxNdefSize = 1024,
    super.id,
  }) : super(decodedType: classType);

  @override
  Uint8List get payload {
    final name = utf8.encode(serviceName);
    RangeError.checkValueInInterval(name.length, 1, 255, 'serviceName length');
    RangeError.checkValueInInterval(maxNdefSize, 0, 65535, 'maxNdefSize');
    return Uint8List.fromList([
      _byte(version),
      name.length,
      ...name,
      _byte(communicationMode),
      _byte(minWaitingTime),
      _byte(maxWaitingTimeExtensions),
      maxNdefSize >> 8,
      maxNdefSize & 255,
    ]);
  }

  @override
  set payload(Uint8List? bytes) {
    if (bytes == null || bytes.length < 8 || bytes.length != bytes[1] + 7) {
      throw const FormatException('Invalid TNEP service parameters');
    }
    final end = 2 + bytes[1];
    serviceName = utf8.decode(bytes.sublist(2, end));
    version = bytes[0];
    communicationMode = bytes[end];
    minWaitingTime = bytes[end + 1];
    maxWaitingTimeExtensions = bytes[end + 2];
    maxNdefSize = ByteData.sublistView(bytes).getUint16(end + 3);
  }
}

/// TNEP service selection (Ts). An empty name deselects the service.
class ServiceSelectRecord extends WellKnownRecord {
  static const classType = 'Ts';
  String serviceName;
  ServiceSelectRecord({this.serviceName = '', super.id})
    : super(decodedType: classType);

  @override
  Uint8List get payload {
    final name = utf8.encode(serviceName);
    return Uint8List.fromList([_byte(name.length), ...name]);
  }

  @override
  set payload(Uint8List? bytes) {
    if (bytes == null || bytes.isEmpty || bytes.first != bytes.length - 1) {
      throw const FormatException('Invalid TNEP service name length');
    }
    serviceName = utf8.decode(bytes.sublist(1));
  }
}

/// TNEP status (Te). A status of zero indicates success.
class TnepStatusRecord extends WellKnownRecord {
  static const classType = 'Te';
  int status;
  TnepStatusRecord({this.status = 0, super.id}) : super(decodedType: classType);
  @override
  Uint8List get payload => Uint8List.fromList([_byte(status)]);

  @override
  set payload(Uint8List? bytes) {
    if (bytes == null || bytes.length != 1) {
      throw const FormatException('Expected one TNEP status byte');
    }
    status = bytes.first;
  }
}
