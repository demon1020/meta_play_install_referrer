import 'dart:convert';

/// The raw Play referrer and its normalized attribution values.
class MetaAttributionResult {
  final String rawString;
  final Map<String, String?>? map;
  final String? decryptionError;

  const MetaAttributionResult({
    required this.rawString,
    required this.map,
    this.decryptionError,
  });

  Map<String, Object?> toJson() => <String, Object?>{
        'rawString': rawString,
        'map': map,
        'decryptionError': decryptionError,
      };

  String toJsonString() => jsonEncode(toJson());

  factory MetaAttributionResult.fromJson(Map<String, Object?> json) {
    final raw = json['rawString'];
    final rawString = raw is String ? raw : '';
    final rawMap = json['map'];
    Map<String, String?>? map;
    if (rawMap is Map) {
      map = <String, String?>{};
      rawMap.forEach((key, value) {
        if (key is String) {
          map?[key] = value?.toString();
        }
      });
    }
    final error = json['decryptionError'];
    return MetaAttributionResult(
      rawString: rawString,
      map: map,
      decryptionError: error is String ? error : null,
    );
  }

  factory MetaAttributionResult.fromJsonString(String value) {
    final decoded = jsonDecode(value);
    if (decoded is! Map) {
      throw const FormatException('Cached attribution is not a JSON object');
    }
    return MetaAttributionResult.fromJson(
      decoded.map<String, Object?>((key, value) => MapEntry(key.toString(), value)),
    );
  }

  MetaAttributionResult copyWith({
    String? rawString,
    Map<String, String?>? map,
    String? decryptionError,
    bool clearDecryptionError = false,
  }) {
    return MetaAttributionResult(
      rawString: rawString ?? this.rawString,
      map: map ?? this.map,
      decryptionError: clearDecryptionError ? null : decryptionError ?? this.decryptionError,
    );
  }
}
