## 0.1.0

* Initial release, preliminary decoding & encoding support
* Support types:
  * NFC Well Known
    * Text
    * URI with well-known prefix
    * Digital signature
    * Smart poster
    * Connection handover
  * Media (MIME data)
    * Bluetooth easy pairing / Bluetooth low energy
    * other MIME data
  * Absolute URI

## 0.2.0

* Fix some bugs on Connection handover records
* Fix encoding / decoding of text records in UTF-16 (remove dependency of discontinued `utf` library)
* Use extension methods to simplify usage

## 0.2.1

* Fix some bugs caused by `null` when use blank records
* Simplify method to compare bytes (remove dependency of `collection` library)

## 0.2.2

* Adjust exception information
* Move Version class from HandoverRecord to utilities

## 0.2.3

* Bump dependencies including `uuid` and `version`
* Minor bug fixes

## 0.3.0

* Upgrade to Flutter 2.0
* Add null-safety support (#8)
* Fix some typos in code
* Use more precise exception in precondition-checking code (#9)

## 0.3.1

Note: this tag is not pushed to GitHub, but published to pub.dev.

* Remove unneeded `required` in `decodePartialNdefMessage`
* Remove unused test
* Change to a formal version of MIT License

## 0.3.2

* Upgrade to Dart v3
* Fix multiple bugs (#14, #15, #17, #18)

## 0.3.3

* Restructure the project (no functional changes)
* Fix numerous lint warnings

## 0.3.4

* No functional changes
* Fix more lint warnings

## 0.3.5

* Fix encoding of payload length (#21, #22)
* Add more documentation to public APIs

## 0.4.0

* Add WiFi Simple Configuration NDEF Record and related tests (#27, thanks to @ljanecek)
* Fix some linter issues

## 0.5.0

### Breaking changes

* Require Dart 3.11 or later and `uuid ^4.7.0`.
* Pass a non-null `type` to `LEAddress`. `UriRecord.fromString`, `UriRecord.fromUri`, the `NDEFRecord.idString` setter, and several Bluetooth and byte conversion APIs now require non-null arguments (#34).
* Custom decoders passed to `decodeRawNdefMessage` must match the `TypeFactory` signature.
* Validation now runs in release builds. Invalid input can throw `FormatException`, `ArgumentError`, or `RangeError` where earlier versions used assertions or threw strings (#32).

### Features and fixes

* Add `VCardRecord` to read and write `text/vcard` contacts (#33, thanks to @klaasdannen).
* Decode UTF-16 text with either byte order mark, default to big-endian when the mark is absent, and reject malformed surrogate pairs (#35, thanks to @roberthartman).
* Fix `ByteUtils.bigIntToBytes` and its overflow check (#28, thanks to @klaasdannen).
* Fix recursive absolute URI lookups, Bluetooth payload encoding, and validation of smart poster actions.
* Preserve message flags when canonicalization is disabled and handle repeated records correctly.
* Reject empty messages, reserved TNFs, data after the end flag, and oversized fixed-length payloads.
* Fix Bluetooth service UUIDs and support device information records without a UUID.
* Compute each record payload once during encoding and handle missing types in record comparisons.


## 0.6.0

### Breaking changes

* Handle malformed messages with `NdefFormatException`, a `FormatException` with a byte offset and optional cause. Code catching `ArgumentError` or `RangeError` from the message decoders should catch `NdefFormatException` instead.
* Return one logical record per chunk sequence. Reject invalid chunk sequences and malformed empty or untyped records.
* Validate Wi-Fi credential lengths and Bluetooth LE attribute sizes. Use one byte for the LE role and two bytes for appearance.

### Features and fixes

* Add optional `chunkSize` encoding, `EmptyRecord`, `UnknownRecord` and a per-decoder `RecordRegistry` for complete and partial messages.
* Add iCalendar event creation, TNEP service and status records, and wireless charging capability, control, poll information and status records.
* Recognize Multiple URI, Verb and WLCFOD records and preserve their raw payloads.
* Preserve unchanged vCards, unknown properties and field parameters. Clear stale Wi-Fi credentials and Bluetooth LE attributes when decoding a new payload.
* Default text encoding to English when no language is supplied.
