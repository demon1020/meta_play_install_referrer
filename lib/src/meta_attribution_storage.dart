import 'package:shared_preferences/shared_preferences.dart';

import 'meta_attribution_result.dart';
import 'meta_source_normalizer.dart';

class MetaAttributionStorage {
  static const _key = 'meta_play_install_referrer.attribution.v1';
  static const _initializedKey = 'meta_play_install_referrer.initialized.v1';
  final Future<SharedPreferences> Function() preferences;
  const MetaAttributionStorage({this.preferences = SharedPreferences.getInstance});

  Future<void> save(MetaAttributionResult result) async {
    final prefs = await preferences();
    final normalized = result.map == null ? null : normalizeAttributionMap(result.map!);
    await prefs.setString(
      _key,
      result.copyWith(map: normalized).toJsonString(),
    );
    await prefs.setBool(_initializedKey, true);
  }

  Future<bool> isInitialized() async => (await preferences()).getBool(_initializedKey) ?? false;

  Future<void> markInitialized() async => (await preferences()).setBool(_initializedKey, true);

  Future<MetaAttributionResult?> read() async {
    final prefs = await preferences();
    final value = prefs.getString(_key);
    if (value == null) return null;
    try {
      final result = MetaAttributionResult.fromJsonString(value);
      final normalized = result.map == null ? null : normalizeAttributionMap(result.map!);
      final migrated = result.copyWith(map: normalized);
      if (migrated.toJsonString() != value) await prefs.setString(_key, migrated.toJsonString());
      if (prefs.getBool(_initializedKey) != true) {
        await prefs.setBool(_initializedKey, true);
      }
      return migrated;
    } on Object {
      await prefs.remove(_key);
      return null;
    }
  }

  Future<void> clear() async {
    final prefs = await preferences();
    await prefs.remove(_key);
    await prefs.remove(_initializedKey);
  }
}
