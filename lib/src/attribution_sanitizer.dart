import 'dart:convert';

String camelKey(String key) {
  final words = key
      .replaceAllMapped(RegExp(r'([a-z0-9])([A-Z])'), (m) => '${m[1]} ${m[2]}')
      .split(RegExp(r'[^a-zA-Z0-9]+'))
      .where((s) => s.isNotEmpty)
      .toList();
  if (words.isEmpty) return key;
  return words.first.toLowerCase() +
      words.skip(1).map((s) => s[0].toUpperCase() + s.substring(1).toLowerCase()).join();
}

Object? sanitizeValue(Object? value) {
  if (value is Map) {
    return {
      for (final entry in value.entries) camelKey(entry.key.toString()): sanitizeValue(entry.value),
    };
  }
  if (value is List) return value.map(sanitizeValue).toList();
  return value;
}

Map<String, String?> sanitizeMap(Map<String, Object?> values) => {
  for (final entry in values.entries)
    camelKey(entry.key): entry.value == null
        ? null
        : entry.value is Map || entry.value is List
        ? jsonEncode(sanitizeValue(entry.value))
        : entry.value.toString(),
};
