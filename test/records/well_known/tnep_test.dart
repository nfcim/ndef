import 'package:ndef/ndef.dart';
import 'package:ndef/utilities.dart';
import 'package:test/test.dart';

void main() {
  test('service parameters use byte counts and network byte order', () {
    final bytes = 'd1020954701002c3a90004021234'.toBytes();
    final tp = decodeRawNdefMessage(bytes).single as ServiceParameterRecord;
    expect(tp.serviceName, 'é');
    expect(tp.maxNdefSize, 0x1234);
    expect(tp.minWaitingTime, 4);
    expect(tp.maxWaitingTimeExtensions, 2);
    expect(encodeNdefMessage([tp]), bytes);
  });
  test('service selection, deselection and status', () {
    final bytes = '91020454730361626311020154730051020154657f'.toBytes();
    final records = decodeRawNdefMessage(bytes);
    expect((records.first as ServiceSelectRecord).serviceName, 'abc');
    expect((records[1] as ServiceSelectRecord).serviceName, isEmpty);
    expect((records.last as TnepStatusRecord).status, 127);
    expect(encodeNdefMessage(records), bytes);
  });
  test('malformed length and overflow', () {
    for (final hex in ['d10201547000', 'd10201547303', 'd1020254650000']) {
      expect(() => decodeRawNdefMessage(hex.toBytes()), throwsFormatException);
    }
    expect(
      () => ServiceSelectRecord(serviceName: 'é' * 128).payload,
      throwsRangeError,
    );
    expect(() => TnepStatusRecord(status: 256).payload, throwsRangeError);
  });
}
