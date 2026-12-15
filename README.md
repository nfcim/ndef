# ndef

[![pub version](https://img.shields.io/pub/v/ndef)](https://pub.dev/packages/ndef)
[![Test](https://github.com/nfcim/ndef/actions/workflows/test.yml/badge.svg)](https://github.com/nfcim/ndef/actions/workflows/test.yml)

`ndef` is a Dart library to decode & encode NDEF records, supporting multiple types including (grouped by Type Name Format):

* NFC Well-known Records (TNF 1 / `urn:nfc:wkt:`), with:
  * Text (class `T`)
  * Device information (class `Di`)
  * URI with well-known prefix (class `U`)
  * Digital signature (class `Sig`)
  * Smart poster (class `Sp`), including sub-record:
    * Action (class `act`)
    * Size (class `s`)
    * Type (class `t`)
  * Connection handover (class `Hr/Hs/Hm/Hi/Hc/ac/cr`)
* Media Records (TNF 2, containing MIME data), with:
  * Bluetooth easy pairing (class `application/vnd.bluetooth.ep.oob`)
  * Bluetooth low energy (class `application/vnd.bluetooth.le.oob`)
  * Wi-Fi Simple Configuration (class `application/vnd.wfa.wsc`)
  * vCard contacts (class `text/vcard`)
* Absolute URI Records (TNF 3)
* External Records (TNF 4 / `urn:nfc:ext:`), with:
  * Android application record (class `android.com:pkg`)

**This library is still under active development and subject to breaking API changes and malfunction. Pull requests and issues are most welcomed, especially on:**

* Bug fixes
* New support for other record types

## Usage

Version 0.5.0 requires Dart 3.11 or later. Install the package with `dart pub add ndef`.

```dart
import 'package:ndef/ndef.dart' as ndef;
import 'package:ndef/utilities.dart';

void main() {
  final uri = ndef.UriRecord.fromString('https://github.com/nfcim/ndef');
  final text = ndef.TextRecord(language: 'en', text: 'Hello');
  final contact = ndef.VCardRecord(
    formattedName: 'Jane Smith',
    name: ndef.VCardName(givenName: 'Jane', familyName: 'Smith'),
    emails: ['jane@example.com'],
  );

  // Encode a complete message and read it back.
  final message = ndef.encodeNdefMessage([uri, text, contact]);
  print(message.toHexString());
  final records = ndef.decodeRawNdefMessage(message);
  print((records[1] as ndef.TextRecord).text); // Hello
  print((records[2] as ndef.VCardRecord).formattedName); // Jane Smith

  // Changes to the fields update the payload and vice versa.
  final original = uri.payload!;
  uri.content = 'github.com/nfcim/flutter_nfc_kit';
  print(uri.payload!.toHexString());
  uri.payload = original;
  print(uri.uri); // https://github.com/nfcim/ndef

  // Some NFC APIs provide the record fields separately.
  final record = ndef.decodePartialNdefMessage(
    ndef.TypeNameFormat.nfcWellKnown,
    uri.type!,
    original,
  );
  print((record as ndef.UriRecord).uri);
}
```

See [example code](example/lib/main.dart) for a more complete example.

Refer to the [documentation](https://pub.dev/documentation/ndef/) for detailed usage.
