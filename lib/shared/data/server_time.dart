/// Reads a time from the API as local time, or null when there is none.
///
/// Times without a zone are WIB; times with one ("…Z", "+07:00") are used as
/// given.
DateTime? parseServerTime(Object? value) {
  if (value is! String) return null;
  final parsed = DateTime.tryParse(value);
  if (parsed == null) return null;
  if (parsed.isUtc) return parsed.toLocal();
  return DateTime.parse('${value.trim()}+07:00').toLocal();
}
