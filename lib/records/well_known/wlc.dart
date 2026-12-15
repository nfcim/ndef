import 'dart:typed_data';

import 'package:ndef/records/well_known/well_known.dart';

/// Wireless charging record with fixed-width fields. All numeric values are
/// raw wire codes. Reserved bits are preserved when editing individual fields.
abstract class _WlcRecord extends WellKnownRecord {
  _WlcRecord(String type, Uint8List? bytes, Uint8List? id)
    : super(decodedType: type, id: id, payload: bytes ?? Uint8List(6));

  @override
  Uint8List get payload => super.payload!;
  @override
  set payload(Uint8List? bytes) {
    if (bytes == null || bytes.length != 6) {
      throw const FormatException('Expected six WLC bytes');
    }
    super.payload = bytes;
  }

  void _write(int index, int shift, int mask, int value) {
    RangeError.checkValueInInterval(value, 0, mask);
    payload[index] = (payload[index] & ~(mask << shift)) | (value << shift);
  }
}

/// Wireless charging capability (WLCCAP).
class WlcCapabilityRecord extends _WlcRecord {
  static const classType = 'WLCCAP';
  WlcCapabilityRecord({Uint8List? payload, Uint8List? id})
    : super(classType, payload, id);
  int get modeRequest => payload[1] >> 6;
  set modeRequest(int value) => _write(1, 6, 3, value);
  int get maxNegotiationWait => (payload[1] >> 2) & 15;
  set maxNegotiationWait(int value) => _write(1, 2, 15, value);
  bool get negotiationWait => payload[1] & 2 != 0;
  set negotiationWait(bool value) => _write(1, 1, 1, value ? 1 : 0);
  bool get readConfirmation => payload[1] & 1 != 0;
  set readConfirmation(bool value) => _write(1, 0, 1, value ? 1 : 0);
  int get capabilityWait => payload[2] & 31;
  set capabilityWait(int value) => _write(2, 0, 31, value);
  int get readWait => payload[3];
  set readWait(int value) => _write(3, 0, 255, value);
  int get writeTimeout => payload[4];
  set writeTimeout(int value) => _write(4, 0, 255, value);
  int get writeWait => payload[5];
  set writeWait(int value) => _write(5, 0, 255, value);
}

/// Wireless charging listener control (WLCCTL).
class WlcControlRecord extends _WlcRecord {
  static const classType = 'WLCCTL';
  WlcControlRecord({Uint8List? payload, Uint8List? id})
    : super(classType, payload, id);
  bool get error => payload[0] & 128 != 0;
  set error(bool value) => _write(0, 7, 1, value ? 1 : 0);
  int get batteryStatus => (payload[0] >> 3) & 3;
  set batteryStatus(int value) => _write(0, 3, 3, value);
  int get counter => payload[0] & 7;
  set counter(int value) => _write(0, 0, 7, value);
  int get powerRequest => payload[1] >> 6;
  set powerRequest(int value) => _write(1, 6, 3, value);
  int get duration => (payload[1] >> 1) & 31;
  set duration(int value) => _write(1, 1, 31, value);
  bool get requestInfo => payload[1] & 1 != 0;
  set requestInfo(bool value) => _write(1, 0, 1, value ? 1 : 0);
  int get powerAdjustment => payload[2].toSigned(8);
  set powerAdjustment(int value) {
    RangeError.checkValueInInterval(value, -128, 127);
    payload[2] = value & 255;
  }

  int get batteryLevel => payload[3];
  set batteryLevel(int value) => _write(3, 0, 255, value);
  int get holdOffWait => payload[5] & 15;
  set holdOffWait(int value) => _write(5, 0, 15, value);
}

/// Wireless charging poll information (WLCINF).
class WlcPollInformationRecord extends _WlcRecord {
  static const classType = 'WLCINF';
  WlcPollInformationRecord({Uint8List? payload, Uint8List? id})
    : super(classType, payload, id);
  int get transmitPower => payload[0];
  set transmitPower(int value) => _write(0, 0, 255, value);
  int get powerClass => payload[1];
  set powerClass(int value) => _write(1, 0, 255, value);
  int get tps => payload[2];
  set tps(int value) => _write(2, 0, 255, value);
  int get cps => payload[3];
  set cps(int value) => _write(3, 0, 255, value);
  int get nmsi => payload[4];
  set nmsi(int value) => _write(4, 0, 255, value);
  int get nmsd => payload[5];
  set nmsd(int value) => _write(5, 0, 255, value);
}

/// Wireless charging status and information (WLCSTAI). Absent fields are null.
class WlcStatusRecord extends WellKnownRecord {
  static const classType = 'WLCSTAI';
  int? batteryLevel,
      receivedPower,
      receivedVoltage,
      batteryTemperature,
      listenerTemperature;
  int _reserved = 0;
  Uint8List _tail = Uint8List(0);

  WlcStatusRecord({
    this.batteryLevel,
    this.receivedPower,
    this.receivedVoltage,
    this.batteryTemperature,
    this.listenerTemperature,
    super.id,
  }) : super(decodedType: classType);

  @override
  Uint8List get payload {
    final fields = [
      batteryLevel,
      receivedPower,
      receivedVoltage,
      batteryTemperature,
      listenerTemperature,
    ];
    final bytes = [_reserved];
    for (var i = 0; i < fields.length; i++) {
      final value = fields[i];
      if (value != null) {
        bytes[0] |= 1 << i;
        bytes.add(RangeError.checkValueInInterval(value, 0, 255));
      }
    }
    return Uint8List.fromList([...bytes, ..._tail]);
  }

  @override
  set payload(Uint8List? bytes) {
    if (bytes == null || bytes.isEmpty) {
      throw const FormatException('Missing WLC status flags');
    }
    var pos = 1;
    int? read(int mask) {
      if (bytes.first & mask == 0) return null;
      if (pos >= bytes.length) {
        throw const FormatException('Truncated WLC status');
      }
      return bytes[pos++];
    }

    _reserved = bytes.first & 0xe0;
    batteryLevel = read(1);
    receivedPower = read(2);
    receivedVoltage = read(4);
    batteryTemperature = read(8);
    listenerTemperature = read(16);
    _tail = bytes.sublist(pos);
  }
}

/// Wireless charging foreign object detection. Payload bytes are opaque.
class WlcFodRecord extends WellKnownRecord {
  static const classType = 'WLCFOD';
  WlcFodRecord({super.payload, super.id}) : super(decodedType: classType);
}
