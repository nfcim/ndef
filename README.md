# ndef

[![pub version](https://img.shields.io/pub/v/ndef)](https://pub.dev/packages/ndef)
[![Test](https://github.com/nfcim/ndef/actions/workflows/test.yml/badge.svg)](https://github.com/nfcim/ndef/actions/workflows/test.yml)

`ndef` is a Dart library to decode & encode NDEF records, supporting multiple types including (grouped by Type Name Format):

* Empty records (TNF 0, `EmptyRecord`)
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
  * TNEP service parameters, selection and status (`Tp`, `Ts`, `Te`)
  * Wireless charging capability, control, poll information and status (`WLCCAP`, `WLCCTL`, `WLCINF`, `WLCSTAI`)
  * Multiple URI, Verb and wireless charging foreign object detection (`M`, `V`, `WLCFOD`, raw payloads)
* Media Records (TNF 2, containing MIME data), with:
  * Bluetooth easy pairing (class `application/vnd.bluetooth.ep.oob`)
  * Bluetooth low energy (class `application/vnd.bluetooth.le.oob`)
  * Wi-Fi Simple Configuration (class `application/vnd.wfa.wsc`)
  * vCard contacts (class `text/vcard`)
  * iCalendar data (class `text/calendar`)
* Absolute URI Records (TNF 3)
* External Records (TNF 4 / `urn:nfc:ext:`), with:
  * Android application record (class `android.com:pkg`)
* Unknown records (TNF 5, `UnknownRecord`) for untyped bytes

## Usage

Version 0.6.0 requires Dart 3.11 or later. Install the package with `dart pub add ndef`.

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

## Chunking and custom types

Pass `chunkSize` to `encodeNdefMessage` to limit the number of **payload** bytes per physical record. Headers, IDs and type bytes are extra. The decoder reassembles chunks before interpreting the payload, so a UTF-8 character can span chunks. Re-encoding produces unchunked records by default.

Use `RecordRegistry.register(tnf, type, constructor)` to associate an exact type with a constructor. Pass `typeFactory: registry.create` to either decoder. Registrations are local to that registry. The default factory handles unregistered types. See the [ticket and calendar example](example/lib/advanced.dart) for a custom external type and a chunked message.

Catch `NdefFormatException` when decoding malformed messages. Its zero-based `offset` points to a header or the start of the affected field. For errors inside a chunked payload it points to the start of the first chunk's payload. The optional `cause` contains the underlying error. When decoding separate fields, offsets are relative to the supplied field.

## Record support

* `CalendarRecord.event` writes a UTC event with UTF-8 line folding. For imported calendars, `calendar` retains the source and `events` returns unfolded event lines. Recurrence expansion and time zone conversion of imported dates are left to calendar applications.
* `VCardRecord` retains the original text for unchanged cards. `extraProperties` exposes unmodeled properties. Repeated field parameters are associated by position when editing a card.
* `ServiceParameterRecord`, `ServiceSelectRecord` and `TnepStatusRecord` encode the TNEP records. The caller manages service negotiation and NFC communication.
* Wireless charging fields use raw wire values. The library does not control charging hardware.
* `MultipleUriRecord`, `VerbRecord` and `WlcFodRecord` identify their [registered types](https://nfc-forum.org/build/assigned-numbers) and preserve payload bytes. They do not interpret individual URIs, service identifiers or detection fields. Register a specialized decoder if you have the corresponding payload format.

See the [basic example](example/lib/main.dart) for URI and partial record decoding.

Refer to the [documentation](https://pub.dev/documentation/ndef/) for detailed usage.
