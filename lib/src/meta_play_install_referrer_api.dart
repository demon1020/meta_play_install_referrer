import 'meta_attribution_parser.dart';
import 'meta_attribution_result.dart';
import 'meta_referrer_service.dart';

class MetaPlayInstallReferrer {
  static final MetaReferrerService _service = MetaReferrerService();
  static Future<MetaAttributionResult> getAttribution({
    String? metaInstallReferrerDecryptionKey,
    Iterable<String>? keys,
    bool? forceRefresh,
    @Deprecated('Use forceRefresh') bool? useCache,
  }) {
    if (forceRefresh != null && useCache != null) throw ArgumentError('Specify only forceRefresh');
    return _service.get(
      key: metaInstallReferrerDecryptionKey,
      forceRefresh: forceRefresh ?? (useCache == false),
      keys: keys,
    );
  }

  static Future<MetaAttributionResult?> getSavedAttribution() => _service.saved();
  static Future<void> saveAttribution(MetaAttributionResult result) => _service.save(result);
  static Future<void> clearAttribution() => _service.clear();
  static Future<MetaAttributionResult> parse({
    required String rawString,
    String? metaInstallReferrerDecryptionKey,
    Iterable<String>? keys,
  }) async {
    final parsed = await const MetaAttributionParser().parse(
      rawString: rawString,
      metaInstallReferrerDecryptionKey: metaInstallReferrerDecryptionKey,
    );
    return MetaAttributionResult(
      rawString: rawString,
      fullMap: parsed.map,
      rawData: parsed.rawData,
      decryptionError: parsed.error,
    ).filter(keys);
  }
}
