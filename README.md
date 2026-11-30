# meta_play_install_referrer

**Flutter Android install attribution with Google Play Install Referrer and optional Meta decryption.**

Read the install referrer provided by Google Play on Android. This Flutter package parses available campaign values, optionally decrypts supported Meta (Facebook and Instagram) attribution data, and caches the result on the device.

![Install referrer data parsed into app-readable attribution fields](doc/assets/overview.png)

## What is this package for?

When someone installs your Android app through Google Play, the store may provide a referrer string with campaign information. This package reads and parses that string so your app can use the values.

This package only reads install-referrer information. It does not send data to Meta or your backend, track in-app events, or provide an analytics dashboard. To report sign-ups or purchases, send the attribution and your app's events to your own backend. Campaign values depend on the referrer Google Play provides; some or all fields may be missing.

It is useful when you want to collect available install campaign fields in your own app without writing your own referrer parser. It can read supplied Google Ads and custom UTM parameters without a Meta key. A click ID such as `gclid` is returned as supplied; this package does not look it up to fetch campaign details.

## Platform and attribution support

| Platform or source | Support |
|---|---|
| Android app installed through Google Play | Live install-referrer retrieval |
| Other Android app stores | No store-specific live retrieval |
| iOS, web, macOS, Windows, Linux | No live install-referrer retrieval |
| Meta (Facebook and Instagram) | Public fields and the supported encrypted payload, with a valid key |
| Google Ads and custom UTMs | Parses values supplied in the referrer; no Meta key needed |

The `parse()` method can parse a referrer string on any platform. Live retrieval uses Google's [Play Install Referrer API](https://developer.android.com/google/play/installreferrer) through the [`play_install_referrer` Flutter package](https://pub.dev/packages/play_install_referrer).

## Install

Requirements: Dart >=3.11.0 <4.0.0, Flutter >=3.41.0, and Android with Google Play for live retrieval.

```sh
flutter pub add meta_play_install_referrer
```

## Quick start

Most apps only need `getAttribution()`. It retrieves the referrer on the first call and caches the result automatically for later calls.

```dart
import 'package:meta_play_install_referrer/meta_play_install_referrer.dart';

Future<void> loadInstallAttribution() async {
  try {
    final result = await MetaPlayInstallReferrer.getAttribution();

    final source = result.fullMap?['utmSource'];
    final campaign = result.fullMap?['utmCampaign'];

    // Send this to your own backend if you need server-side reporting.
    final dataForYourServer = result.toJson();
    print('Source: $source, campaign: $campaign');
    print(dataForYourServer);
  } catch (error) {
    // For example, Google Play services may be unavailable.
    print('Could not read install attribution: $error');
  }
}
```

Call `loadInstallAttribution()` from your app's startup or onboarding flow. The result may contain no campaign values if Google Play did not provide any.

If you want only selected fields, pass `keys`:

```dart
final result = await MetaPlayInstallReferrer.getAttribution(
  keys: const ['utmSource', 'utmCampaign'],
);
final selectedValues = result.filteredMap;
```

You can request names in snake_case or camelCase. The returned map uses camelCase. For example, `utm_campaign` becomes `utmCampaign`.

## Optional: decrypt Meta attribution data

Use this only if your install referrer contains Meta's supported encrypted payload. The key must be 64 hexadecimal characters (32 bytes). Provide the key at build time:

```dart
final result = await MetaPlayInstallReferrer.getAttribution(
  metaInstallReferrerDecryptionKey: const String.fromEnvironment(
    'META_REFERRER_DECRYPTION_KEY',
  ),
);

if (result.decryptionError != null) {
  // The encrypted part could not be decrypted. Other available values remain usable.
}
```

For example, run your app with:

```sh
flutter run --dart-define=META_REFERRER_DECRYPTION_KEY=YOUR_64_CHARACTER_HEX_KEY
```

A key included in a mobile app can be extracted, so treat it as public. Without a key, unencrypted referrer fields can still be read. If you add a key after a result has been cached, call `getAttribution(forceRefresh: true)` to retrieve and parse the referrer again. If decryption fails, check `result.decryptionError`.

## Methods: which ones should I use?

| Method | What it does | Should I use it? |
|---|---|---|
| `getAttribution()` | Reads the Play referrer, parses it, and caches the result. | **Yes. This is the normal method for most apps.** |
| `parse(rawString: ...)` | Parses a referrer string you already have; does not contact Google Play. | Only if you already have a raw string or want to parse sample data. |
| `getSavedAttribution()` | Reads the result saved on this device; returns `null` if none exists. | Optional. Usually unnecessary because `getAttribution()` handles caching. |
| `saveAttribution(result)` | Manually saves a result on this device. | Optional. Useful for saving a result created with `parse()` or obtained elsewhere. |
| `clearAttribution()` | Deletes the result saved by this package. | Optional. Use if you need to clear the local attribution data. |

To request Google Play again instead of using a cached result:

```dart
final refreshed = await MetaPlayInstallReferrer.getAttribution(
  forceRefresh: true,
);
```

Do not force refresh on every app launch. The referrer is install-related data and typically does not change. `getAttribution()` uses its cached result unless you force a refresh.

## What is in the result?

- `rawString`: the original referrer text.
- `rawData`: parsed values with their original key names.
- `fullMap`: cleaned values with camelCase keys, such as `utmSource`.
- `filteredMap`: only the keys you requested with `keys`; otherwise `null`.
- `decryptionError`: an explanation if supported Meta data could not be decrypted; otherwise `null`.
- `toJson()` / `toJsonString()`: result as JSON data / JSON text.

Repeated query parameters are kept as a list in `rawData`; in `fullMap`, their value is represented as a JSON string. Nested JSON query values are also represented as JSON strings in the normalized map. When a supported Meta payload is decrypted, its fields are added to `fullMap` and its decrypted object is available at `rawData['decryptedMeta']`. The original input is retained in `rawString`.

Meta and Google source aliases are normalized. For recognized Meta and Google sources, `utmMedium` is set to `paid`. This is a package normalization rule, not proof that an individual install or conversion came from a paid ad. Check `rawData` for the supplied values. No field is guaranteed to exist.

## Send attribution to your backend

This package only returns and locally caches the referrer. To use it in your own reports, send the relevant fields to your server with your app's normal authenticated networking code:

```dart
final result = await MetaPlayInstallReferrer.getAttribution(
  keys: const ['utmSource', 'utmCampaign', 'gclid'],
);

final payload = <String, Object?>{
  'attribution': result.filteredMap,
};
// POST payload using your app's backend client.
```

Do not send the Meta decryption key to your backend as part of this attribution payload. To report sign-ups, purchases, retention, or return on ad spend, your app/backend must also record those events and obtain ad spend separately. The package does not create an installation ID or perform event deduplication for you.

## Try the example app

The [`example/`](example) folder has a small Android app showing live retrieval, refresh, and parsing sample text. See [example instructions](example/README.md) for setup, including the optional Meta key. Live retrieval requires installing the app through Google Play on an Android device.

The animated preview below uses sample data; it is not a recording of a live install:

![Sample referrer parsing into raw, camelCase, and filtered values](doc/assets/demo.gif)

If the GIF does not display, see the [static preview](doc/assets/demo.png). Asset generation notes are in [tool/README.md](tool/README.md).

## Limits

- Live referrer retrieval is Android/Google Play only. `parse()` can parse a string on other Flutter platforms.
- Meta decryption works only for the supported Meta payload format and requires the correct key.
- This package reads install attribution. It does not track clicks, record purchases, calculate ad spend, or replace a full attribution platform.
- Catch exceptions from `getAttribution()` in case Play services or referrer retrieval is unavailable. Check `decryptionError` separately; a decryption failure does not necessarily prevent use of other available fields.
- An empty referrer is a valid result and is cached. Parsing invalid input with `parse()` may throw an exception.
- Local cached data is not encrypted by this package. Avoid logging raw referrer values or keys in production.
- If you add a decryption key after an unencrypted result was cached, use `getAttribution(forceRefresh: true)` to retry parsing with the key.

## More information

- [Runnable example](example/README.md)
- [Changelog](CHANGELOG.md)
- [License](LICENSE)

## License

Developed by **Baburam Nabik**. Licensed under the [MIT License](LICENSE). See the [changelog](CHANGELOG.md) for release notes.
