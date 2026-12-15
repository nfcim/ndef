import 'package:ndef/ndef.dart';
import 'package:ndef/utilities.dart';
import 'package:test/test.dart';

void main() {
  test('AAR, external type and absolute URI round-trip together', () {
    final records = [
      AARRecord(packageName: 'org.example.app'),
      ExternalRecord(
        decodedType: 'example.org:binary',
        id: 'ff'.toBytes(),
        payload: '0001fe'.toBytes(),
      ),
      AbsoluteUriRecord(uri: 'https://example.org/'),
    ];
    final bytes = encodeNdefMessage(records);
    final decoded = decodeRawNdefMessage(bytes);
    expect((decoded.first as AARRecord).packageName, 'org.example.app');
    expect(decoded[1], isA<ExternalRecord>());
    expect(decoded[1].fullType, 'urn:nfc:ext:example.org:binary');
    expect(decoded[1].id, 'ff'.toBytes());
    expect((decoded.last as AbsoluteUriRecord).uri, 'https://example.org/');
    expect(encodeNdefMessage(decoded), bytes);
  });

  test('LE role and appearance use one and two bytes respectively', () {
    final record = BluetoothLowEnergyRecord()
      ..roleCapabilities = 'Central'
      ..appearance = 'Phone';
    expect(record.payload, '021c0103194000'.toBytes());
    record.deviceName = 'Beacon';
    record.address = LEAddress(
      type: LEAddressType.random,
      address: '11:22:33:44:55:66',
    );
    final decoded =
        decodeRawNdefMessage(encodeNdefMessage([record])).single
            as BluetoothLowEnergyRecord;
    expect(decoded.roleCapabilities, 'Central');
    expect(decoded.appearance, 'Phone');
    expect(decoded.deviceName, 'Beacon');
    expect(decoded.address!.type, LEAddressType.random);
    expect(decoded.address!.address, '11:22:33:44:55:66');
    decoded.payload = '021c00'.toBytes();
    expect(decoded.address, isNull);
    expect(decoded.roleCapabilities, 'Peripheral');
  });
}
