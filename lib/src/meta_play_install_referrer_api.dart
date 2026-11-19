import 'meta_attribution_parser.dart';
import 'meta_attribution_result.dart';
import 'meta_referrer_service.dart';

class MetaPlayInstallReferrer {
  static final MetaReferrerService _service = MetaReferrerService();

  static Future<MetaAttributionResult> getAttribution({
    required String metaInstallReferrerKey,
    bool useCache = true,
  }) => _service.get(key: metaInstallReferrerKey, useCache: useCache);

  static Future<MetaAttributionResult?> getSavedAttribution() => _service.storage.read();

  static Future<void> saveAttribution(MetaAttributionResult result) =>
      _service.storage.save(result);

  static Future<void> clearAttribution() => _service.storage.clear();

  static Future<MetaAttributionResult> parse({
    required String rawString,
    required String metaInstallReferrerKey,
  }) async {
    final parsed = await const MetaAttributionParser().parse(
      rawString: rawString,
      metaInstallReferrerKey: metaInstallReferrerKey,
    );
    return MetaAttributionResult(
      rawString: rawString,
      map: parsed.map,
      decryptionError: parsed.error,
    );
  }
}
