# meta_play_install_referrer

Android-only Flutter package for reading Google Play Install Referrer data, parsing UTM metadata, decrypting Meta attribution, and persisting the normalized result.

## Installation

```yaml
dependencies:
  meta_play_install_referrer: ^1.0.0
```

Configure the key at build time:

```bash
flutter build apk --dart-define=META_INSTALL_REFERRER_KEY=001122...
```

```dart
final result = await MetaPlayInstallReferrer.getAttribution(
  metaInstallReferrerKey: const String.fromEnvironment('META_INSTALL_REFERRER_KEY'),
);
print(result.rawString); // exact referrer returned by Google Play
print(result.map);       // normalized UTM and Meta fields
```

Use `getSavedAttribution()`, `saveAttribution(result)`, and `clearAttribution()` for local cache management. `getAttribution` uses the cache by default; pass `useCache: false` to refresh it. A failed refresh leaves a valid cached record untouched.

Facebook and Instagram values (`apps.facebook.com`, `facebook`, `apps.instagram.com`, and `instagram`) normalize to `facebook` and `instagram`. Other sources are preserved.

Malformed payloads, missing keys, invalid hex, and failed authentication preserve the raw referrer and are reported in `decryptionError`. The key is never persisted or logged. A `--dart-define` value is embedded in the application and is not secure secret storage; use backend decryption when the Meta key must remain confidential.

This package supports Android only and requires Google Play services through `play_install_referrer`.
