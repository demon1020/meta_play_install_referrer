import 'dart:convert';
import 'dart:isolate';
import 'attribution_sanitizer.dart';
import 'meta_attribution_decryptor.dart';
import 'meta_source_normalizer.dart';

class MetaAttributionParser {
  final MetaAttributionDecryptor decryptor;
  const MetaAttributionParser({this.decryptor = const MetaAttributionDecryptor()});
  Future<ParsedAttribution> parse({
    required String rawString,
    String? metaInstallReferrerDecryptionKey,
  }) => rawString.length > 8192
      ? Isolate.run(() => _parse(rawString, metaInstallReferrerDecryptionKey))
      : _parse(rawString, metaInstallReferrerDecryptionKey);
  Future<ParsedAttribution> _parse(String raw, String? key) async {
    final all = Uri(query: raw).queryParametersAll;
    final data = <String, Object?>{
      for (final e in all.entries) e.key: e.value.length == 1 ? e.value.single : e.value,
    };
    final fields = <String, Object?>{...data};
    for (final e in data.entries) {
      if (e.value is! String) continue;
      try {
        final decoded = jsonDecode(e.value! as String);
        if (decoded is Map || decoded is List) fields[e.key] = decoded;
      } on FormatException {
        /* Preserve ordinary strings. */
      }
    }
    String? error;
    final content = fields['utm_content'];
    final source = content is Map ? content['source'] : null;
    if (source is Map && (source.containsKey('data') || source.containsKey('nonce'))) {
      fields['appId'] = (content as Map)['app'];
      fields['timestamp'] = content['t'];
      fields['isMetaReferrer'] = 'true';
      try {
        if (key == null || key.isEmpty) {
          throw const MetaDecryptionException('Meta decryption key is missing');
        }
        final decrypted = await decryptor.decrypt(
          keyHex: key,
          dataHex: source['data']?.toString() ?? '',
          nonceHex: source['nonce']?.toString() ?? '',
        );
        data['decryptedMeta'] = decrypted;
        fields.addAll(decrypted);
      } catch (e) {
        error = e.toString();
      }
    }
    return ParsedAttribution(
      map: normalizeAttributionMap(sanitizeMap(fields)),
      rawData: data,
      error: error,
    );
  }
}

class ParsedAttribution {
  final Map<String, String?> map;
  final Map<String, Object?> rawData;
  final String? error;
  const ParsedAttribution({required this.map, required this.rawData, this.error});
}
