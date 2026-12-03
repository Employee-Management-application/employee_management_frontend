/// Strict readers for decoded JSON objects.
///
/// Every reader throws [FormatException] when a field is missing or has the
/// wrong type, so a response that does not follow the API contract fails
/// loudly instead of being silently patched up.
library;

final _isoDate = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

/// Returns `json[key]` as a [T], or throws [FormatException].
T readField<T>(Map<String, dynamic> json, String key) {
  if (!json.containsKey(key)) {
    throw FormatException('Missing field "$key"');
  }
  final value = json[key];
  if (value is! T) {
    throw FormatException(
      'Field "$key" should be $T but was ${value.runtimeType}',
    );
  }
  return value;
}

/// Returns `json[key]`, a `YYYY-MM-DD` string, as a calendar date.
DateTime readDate(Map<String, dynamic> json, String key) {
  final raw = readField<String>(json, key);
  final match = _isoDate.firstMatch(raw);
  if (match == null) {
    throw FormatException('Field "$key" should be YYYY-MM-DD but was "$raw"');
  }
  final year = int.parse(match.group(1)!);
  final month = int.parse(match.group(2)!);
  final day = int.parse(match.group(3)!);
  final date = DateTime(year, month, day);
  // DateTime rolls invalid dates over (2021-02-30 becomes 2021-03-02).
  if (date.year != year || date.month != month || date.day != day) {
    throw FormatException('Field "$key" is not a valid date: "$raw"');
  }
  return date;
}

/// Returns `json[key]` as a JSON object, or throws [FormatException].
Map<String, dynamic> readObject(Map<String, dynamic> json, String key) =>
    readField<Map<String, dynamic>>(json, key);
