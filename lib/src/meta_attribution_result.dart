import 'dart:convert';
import 'attribution_sanitizer.dart';
import 'meta_source_normalizer.dart';

class MetaAttributionResult {
  final String rawString;
  final Map<String, String?>? fullMap;
  Map<String, String?>? get map => fullMap;
  final Map<String, Object?>? rawData;
  final Map<String, String?>? filteredMap;
  final String? decryptionError;
  static const schemaVersion = 2;
  MetaAttributionResult({
    required this.rawString,
    Map<String, String?>? map,
    Map<String, String?>? fullMap,
    Map<String, Object?>? rawData,
    Map<String, String?>? filteredMap,
    this.decryptionError,
  }) : fullMap = (fullMap ?? map) == null
           ? null
           : Map.unmodifiable(normalizeAttributionMap(sanitizeMap(fullMap ?? map!))),
       rawData = rawData == null ? null : Map.unmodifiable(rawData),
       filteredMap = filteredMap == null ? null : Map.unmodifiable(filteredMap);
  Map<String, Object?> toJson() => {
    'schemaVersion': schemaVersion,
    'rawString': rawString,
    'fullMap': fullMap,
    'rawData': rawData,
    'filteredMap': filteredMap,
    'decryptionError': decryptionError,
  };
  String toJsonString() => jsonEncode(toJson());
  factory MetaAttributionResult.fromJson(Map<String, Object?> json) {
    if ((json['schemaVersion'] as num? ?? 1) > schemaVersion) {
      throw const FormatException('Unsupported schema');
    }
    return MetaAttributionResult(
      rawString: json['rawString'] as String? ?? '',
      fullMap: (json['fullMap'] ?? json['map']) is Map
          ? ((json['fullMap'] ?? json['map'])! as Map).cast<String, String?>()
          : null,
      rawData: (json['rawData'] as Map?)?.cast<String, Object?>(),
      filteredMap: (json['filteredMap'] as Map?)?.cast<String, String?>(),
      decryptionError: json['decryptionError'] as String?,
    );
  }
  factory MetaAttributionResult.fromJsonString(String value) =>
      MetaAttributionResult.fromJson((jsonDecode(value) as Map).cast<String, Object?>());
  MetaAttributionResult copyWith({
    String? rawString,
    Map<String, String?>? map,
    String? decryptionError,
    bool clearDecryptionError = false,
  }) => MetaAttributionResult(
    rawString: rawString ?? this.rawString,
    map: map ?? fullMap,
    rawData: rawData,
    filteredMap: filteredMap,
    decryptionError: clearDecryptionError ? null : decryptionError ?? this.decryptionError,
  );
  MetaAttributionResult filter(Iterable<String>? keys) {
    final wanted = keys?.map((k) => camelKey(k).toLowerCase()).toSet();
    return MetaAttributionResult(
      rawString: rawString,
      fullMap: fullMap,
      rawData: rawData,
      decryptionError: decryptionError,
      filteredMap: wanted == null
          ? null
          : {
              for (final e in (fullMap ?? <String, String?>{}).entries)
                if (wanted.contains(e.key.toLowerCase())) e.key: e.value,
            },
    );
  }
}
