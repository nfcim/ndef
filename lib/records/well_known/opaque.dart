import 'package:ndef/records/well_known/well_known.dart';

/// Multiple URI RTD (M). Preserves the encoded payload without interpreting
/// the URI tags or processing instructions.
class MultipleUriRecord extends WellKnownRecord {
  static const classType = 'M';
  MultipleUriRecord({super.payload, super.id}) : super(decodedType: classType);
}

/// Verb RTD (V). Preserves the service-specific payload as supplied.
class VerbRecord extends WellKnownRecord {
  static const classType = 'V';
  VerbRecord({super.payload, super.id}) : super(decodedType: classType);
}
