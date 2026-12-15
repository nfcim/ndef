import 'package:test/test.dart';

import 'package:ndef/ndef.dart';
import 'package:ndef/utilities.dart';
import '../../helpers.dart';

void main() {
  group('DeviceInformationRecord', () {
    test('round-trips a device without a UUID', () {
      final message = 'd102064469000141010142'.toBytes();
      final record =
          decodeRawNdefMessage(message).single as DeviceInformationRecord;
      expect(record.uuid, isEmpty);
      expect(record.toString(), contains('modelName=B'));
      expect(encodeNdefMessage([record]), message);
    });

    test(
      'replacing the payload clears old fields and checks required fields',
      () {
        final record = DeviceInformationRecord(
          vendorName: 'vendor',
          modelName: 'model',
          uuid: '6361ae18-d5b0-11ea-9d08-40a3ccfd0957',
          uniqueName: 'name',
          versionString: '1',
          undefinedData: [DataElement.fromString(255, 'other')],
        );
        record.payload = '000141010142'.toBytes();
        expect(record.uuidData, isEmpty);
        expect(record.uniqueName, isNull);
        expect(record.versionString, isNull);
        expect(record.undefinedData, isEmpty);
        expect(() => record.payload = '000141'.toBytes(), throwsArgumentError);
      },
    );

    test('encode and decode', () {
      var hexStrings = [
        "d1023b446900056e6663696d01096e666344657669636502076e66634e616d6503106361ae18d5b011ea9d0840a3ccfd09570405312e302e30ff054e4643494d",
      ];
      var messages = [
        [
          DeviceInformationRecord(
            vendorName: "nfcim",
            modelName: "nfcDevice",
            uniqueName: "nfcName",
            uuid: "6361ae18-d5b0-11ea-9d08-40a3ccfd0957",
            versionString: "1.0.0",
            undefinedData: [DataElement.fromString(255, "NFCIM")],
          ),
        ],
      ];

      testParse(hexStrings, messages);
      testGenerate(hexStrings, messages);
    });
  });
}
