import 'package:shared_preferences/shared_preferences.dart';

import 'meta_attribution_result.dart';
import 'meta_source_normalizer.dart';

class MetaAttributionStorage {
  static const _key = 'meta_play_install_referrer.attribution.v1';
  final Future<SharedPreferences> Function() preferences;
  const MetaAttributionStorage({this.preferences = SharedPreferences.getInstance});

  Future<void> save(MetaAttributionResult result) async {
    final prefs = await preferences();
    final normalized = result.map == null ? null : normalizeAttributionMap(result.map!);
    await prefs.setString(
      _key,
      result.copyWith(map: normalized).toJsonString(),
    );
  }

  Future<MetaAttributionResult?> read() async {
    final prefs = await preferences();
    final value = prefs.getString(_key);
    if (value == null) return null;
    try {
      final result = MetaAttributionResult.fromJsonString(value);
      final normalized = result.map == null ? null : normalizeAttributionMap(result.map!);
      final migrated = result.copyWith(map: normalized);
      if (migrated.toJsonString() != value) await prefs.setString(_key, migrated.toJsonString());
      return migrated;
    } on Object {
      await prefs.remove(_key);
      return null;
    }
  }

  Future<void> clear() async => (await preferences()).remove(_key);
}
