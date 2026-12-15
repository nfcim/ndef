import 'package:ndef/ndef.dart';
import 'package:ndef/utilities.dart';
import 'package:test/test.dart';

void main() {
  test('capability bit fields preserve neighboring bits', () {
    final record = WlcCapabilityRecord(payload: '1057a3030405'.toBytes());
    expect(record.modeRequest, 1);
    expect(record.maxNegotiationWait, 5);
    expect(record.readConfirmation, isTrue);
    record.capabilityWait = 7;
    record.negotiationWait = false;
    expect(record.payload, '1055a7030405'.toBytes());
    expect(() => record.modeRequest = 4, throwsRangeError);
  });
  test(
    'control, poll and status round-trip with signed and optional fields',
    () {
      final records = [
        WlcControlRecord()
          ..counter = 5
          ..powerAdjustment = -3
          ..batteryStatus = 1
          ..requestInfo = true,
        WlcPollInformationRecord()
          ..transmitPower = 100
          ..powerClass = 1,
        WlcStatusRecord(
          batteryLevel: 70,
          receivedVoltage: 5,
          listenerTemperature: 22,
        ),
      ];
      final decoded = decodeRawNdefMessage(encodeNdefMessage(records));
      expect(decoded[0].payload, '0d01fd000000'.toBytes());
      expect((decoded[0] as WlcControlRecord).powerAdjustment, -3);
      expect((decoded[1] as WlcPollInformationRecord).powerClass, 1);
      expect(decoded.last.payload, '15460516'.toBytes());
      expect((decoded.last as WlcStatusRecord).receivedPower, isNull);
      expect(
        () => WlcStatusRecord().payload = '0301'.toBytes(),
        throwsFormatException,
      );
      expect(
        () => WlcCapabilityRecord(payload: '0000'.toBytes()),
        throwsFormatException,
      );
    },
  );

  test('opaque RTDs preserve arbitrary bytes, IDs and types', () {
    for (final record in [MultipleUriRecord(), VerbRecord(), WlcFodRecord()]) {
      record.payload = '00ff0011'.toBytes();
      record.id = '01'.toBytes();
      final bytes = encodeNdefMessage([record]);
      final decoded = decodeRawNdefMessage(bytes).single;
      expect(decoded.runtimeType, record.runtimeType);
      expect(encodeNdefMessage([decoded]), bytes);
    }
  });
}
