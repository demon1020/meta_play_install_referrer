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
  Future<void>? _loading;
  MetaAttributionResult? _cached;
  MetaReferrerService({
    ReferrerFetcher? fetcher,
    this.parser = const MetaAttributionParser(),
    this.storage = const MetaAttributionStorage(),
  }) : fetcher = fetcher ?? _fetchFromPlay;
  static Future<String> _fetchFromPlay() async =>
      (await PlayInstallReferrer.installReferrer).installReferrer ?? '';
  Future<void> _load() => _loading ??= storage
      .read()
      .then((value) {
        _cached = value;
      })
      .catchError((Object e) {
        _loading = null;
        throw e;
      });
  Future<MetaAttributionResult?> saved() async {
    await _load();
    return _cached;
  }

  Future<void> save(MetaAttributionResult result) async {
    await _load();
    final full = result.filter(null);
    await storage.save(full);
    _cached = full;
  }

  Future<void> clear() async {
    if (_activeFetch != null) await _activeFetch;
    await storage.clear();
    _cached = null;
    _loading = null;
  }

  Future<MetaAttributionResult> get({
    String? key,
    bool forceRefresh = false,
    bool? useCache,
    Iterable<String>? keys,
  }) async {
    await _load();
    if (!forceRefresh && useCache != false && _cached != null) return _cached!.filter(keys);
    final result = await (_activeFetch ??= _refresh(key).whenComplete(() => _activeFetch = null));
    return result.filter(keys);
  }

  Future<MetaAttributionResult> _refresh(String? key) async {
    try {
      final raw = await fetcher();
      final parsed = await parser.parse(rawString: raw, metaInstallReferrerDecryptionKey: key);
      final result = MetaAttributionResult(
        rawString: raw,
        fullMap: parsed.map,
        rawData: parsed.rawData,
        decryptionError: parsed.error,
      );
      if (_cached?.toJsonString() != result.toJsonString()) await storage.save(result);
      _cached = result;
      return result;
    } catch (_) {
      if (_cached != null) return _cached!;
      rethrow;
    }
  }
}
