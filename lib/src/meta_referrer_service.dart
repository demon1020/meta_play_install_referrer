import 'package:play_install_referrer/play_install_referrer.dart';

import 'meta_attribution_parser.dart';
import 'meta_attribution_result.dart';
import 'meta_attribution_storage.dart';

typedef ReferrerFetcher = Future<String> Function();

class MetaReferrerService {
  final ReferrerFetcher fetcher;
  final MetaAttributionParser parser;
  final MetaAttributionStorage storage;
  Future<MetaAttributionResult>? _activeFetch;

  MetaReferrerService({
    ReferrerFetcher? fetcher,
    this.parser = const MetaAttributionParser(),
    this.storage = const MetaAttributionStorage(),
  }) : fetcher = fetcher ?? _fetchFromPlay;

  static Future<String> _fetchFromPlay() async {
    final details = await PlayInstallReferrer.installReferrer;
    return details.installReferrer ?? '';
  }

  Future<MetaAttributionResult> get({required String key, bool useCache = true}) async {
    if (useCache) {
      final cached = await storage.read();
      if (cached != null) return cached;
    }
    if (await storage.isInitialized()) {
      return await storage.read() ?? MetaAttributionResult(rawString: '', map: null);
    }
    return _activeFetch ??= _refresh(key).whenComplete(() => _activeFetch = null);
  }

  Future<MetaAttributionResult> _refresh(String key) async {
    try {
      final raw = await fetcher();
      if (raw.isEmpty) {
        await storage.markInitialized();
        final cached = await storage.read();
        return cached ?? MetaAttributionResult(rawString: '', map: null);
      }
      final parsed = await parser.parse(rawString: raw, metaInstallReferrerKey: key);
      final result = MetaAttributionResult(
        rawString: raw,
        map: parsed.map,
        decryptionError: parsed.error,
      );
      await storage.save(result);
      return result;
    } catch (_) {
      final cached = await storage.read();
      if (cached != null) return cached;
      rethrow;
    }
  }
}
