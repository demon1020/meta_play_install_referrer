# Flutter Android Install Attribution — Google Play Install Referrer & Meta Decryption

**meta_play_install_referrer** · Developed by **Baburam Nabik**

A Flutter package for Android install attribution using Google Play Install Referrer. Retrieve available campaign parameters, decrypt supported Meta attribution payloads, normalize data into camelCase, and access raw, complete, or custom-filtered results—with built-in caching.

![Google Play install attribution flowing through raw, full and filtered outputs into an optional in-house dashboard](doc/assets/overview.png)

Query parsing · Optional Meta decryption · CamelCase maps · JSON serialization · Custom filtering · Local caching

## Why use this package?

An install-referrer string is only the starting point. Applications still need to decode parameters, handle supported encrypted Meta payloads, standardize field names, select useful values, and avoid repeatedly retrieving the same attribution.

This package combines those tasks into a Flutter API. It uses the Flutter [play_install_referrer package](https://pub.dev/packages/play_install_referrer) internally to access Google Play Install Referrer, then adds parsing, optional Meta decryption, normalized outputs, filtering, and caching.

## Use cases and business benefits

- **Less integration work:** one API for retrieval, parsing, sanitization, filtering, and persistence.
- **Keyless non-Meta attribution:** read available Google Ads install referrer parameters and custom UTM campaign tracking data without a Meta key.
- **Flexible data access:** retain the original string alongside full and filtered maps and JSON output.
- **Efficient repeated access:** use memory caching and avoid writes when a refreshed result is unchanged.
- **In-house attribution reporting:** send available fields to your backend and show them in your own admin panel.
- **Potential tooling savings:** teams needing basic referrer-based reporting may reduce reliance on paid attribution tooling.
- **Marketing insights:** combine acquisition data with your conversion, retention, purchase, and spend data to evaluate campaigns.

For Android apps distributed through Google Play, this can be a useful foundation for company-owned reporting. Savings depend on requirements, backend costs, and maintenance. Better marketing decisions may improve revenue; this package does not guarantee revenue growth or replace every feature of an attribution platform.

## Platform and attribution-source support

| Environment | Live retrieval |
|---|---|
| Android with Google Play | Supported |
| Other Android distribution channels | No store-specific integration |
| iOS, web, macOS, Windows, Linux | Unsupported |

| Source | Available capability |
|---|---|
| Meta: Facebook and Instagram attribution | Public referrer fields and supported encrypted payload decryption with a valid key |
| Google Ads | Supplied referrer parameters; no Meta key required |
| Other platforms and custom campaigns | Generic query parsing; no dedicated platform integration implied |

Fields depend on the actual referrer. Click identifiers are not automatically resolved into campaign details. Missing metadata is not fetched from advertising APIs.

See the [Google Play Install Referrer API](https://developer.android.com/google/play/installreferrer) and [library guidance](https://developer.android.com/google/play/installreferrer/library). Google recommends retrieving once after installation; information is available for 90 days and remains unchanged unless the app is reinstalled.

## Installation and requirements

Requires Dart **>=3.11.0 <4.0.0**, Flutter **>=3.41.0**, and Android with Google Play for live retrieval.

Add the published package to your Flutter app:

```sh
flutter pub add meta_play_install_referrer
```

To use a local checkout while developing this package, use a path dependency instead:

```yaml
dependencies:
  meta_play_install_referrer:
    path: ../meta_play_install_referrer
```

Clone this repository alongside your app and adjust the path as needed, then run `flutter pub get`. See the [changelog](CHANGELOG.md) for release history.

## Quick start: Flutter install referrer without a Meta key

For normal retrieval, your app needs one package call:

```dart
final attribution = await MetaPlayInstallReferrer.getAttribution();
```

It reads the Google Play referrer and reuses the cached result on later calls. If Meta's encrypted referrer is present, pass `metaInstallReferrerDecryptionKey`; otherwise leave the optional argument out. Send `attribution.toJson()` to your own backend if you need server-side reporting—the package does not upload it.

Complete Flutter entry point:

```dart
import 'package:flutter/material.dart';
import 'package:meta_play_install_referrer/meta_play_install_referrer.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MaterialApp(home: AttributionScreen()));
}

class AttributionScreen extends StatelessWidget {
  const AttributionScreen({super.key});

  static final Future<MetaAttributionResult> attribution =
      MetaPlayInstallReferrer.getAttribution();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FutureBuilder<MetaAttributionResult>(
        future: attribution,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Attribution unavailable'));
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          // Demo only: choose appropriate fields for production display.
          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: SelectableText(snapshot.data!.toJsonString()),
            ),
          );
        },
      ),
    );
  }
}
```

The Future is created once, outside build. Attribution loading does not delay runApp.

## Meta install referrer decryption

With the same package import and initialized Flutter bindings:

```dart
final result = await MetaPlayInstallReferrer.getAttribution(
  metaInstallReferrerDecryptionKey:
      const String.fromEnvironment('META_INSTALL_REFERRER_KEY'),
);
if (result.decryptionError != null) {
  // Available public fields and the original referrer remain accessible.
}
```

The key is optional. Detected encrypted Meta payloads require a valid 32-byte hexadecimal key. Missing keys and authentication failures populate decryptionError. Google Ads and ordinary custom parameters do not need this key.

A build-time key is embedded in the app; it is not confidential secret storage. This package does not currently provide a backend decryption callback. If a key becomes available after a keyless result was cached, use forceRefresh: true to retry decryption.

## Raw, full, filtered, and JSON outputs

| Field or method | Meaning |
|---|---|
| rawString | Exact supplied or retrieved referrer string |
| rawData | Parsed query keys with original spelling; repeated values are lists |
| fullMap | Sanitized camelCase keys and string/null values |
| map | Alias for fullMap |
| filteredMap | Requested subset; null when no keys are supplied |
| decryptionError | Meta decryption failure message, otherwise null |
| toJson() | JSON-compatible result object |
| toJsonString() | Serialized JSON result |

Nested query JSON remains a string in rawData. It is parsed and re-encoded with sanitized nested keys in fullMap. Decrypted Meta data is additionally included under rawData['decryptedMeta']; the untouched original remains in rawString.

Parse sample data without contacting Google Play:

```dart
final result = await MetaPlayInstallReferrer.parse(
  rawString: 'utm_source=google&utm_medium=cpc&gclid=demo-click'
      '&custom_id=a&custom_id=b',
  keys: ['utm_source', 'gclid'],
);
final original = result.rawString;
final raw = result.rawData;
final full = result.fullMap;
final alias = result.map;
final selected = result.filteredMap;
final jsonObject = result.toJson();
final jsonText = result.toJsonString();
```

Selected output:

```json
{"utmSource":"google","gclid":"demo-click"}
```

The raw custom_id is ["a","b"]; fullMap['customId'] is the JSON string '["a","b"]'. A value such as {"creative_id":"demo"} becomes the JSON string '{"creativeId":"demo"}' in the sanitized map.

## Custom attribution filtering and camelCase

```dart
final result = await MetaPlayInstallReferrer.getAttribution(
  keys: ['utm_source', 'utmCampaign', 'gclid'],
);
```

Original and canonical names are accepted, with case-insensitive matching after normalization. Returned keys use camelCase. Omitted keys produce a null filteredMap, an empty list produces an empty map, and missing fields are omitted. Filtering does not replace the full cached result.

Facebook/Instagram source aliases are normalized. Currently, recognized Meta and Google sources set utmMedium to paid, even when the original value was cpc or organic. Consult rawData for the original medium; this normalization is not independent proof of a paid conversion. Keys that normalize to the same name can collide; use rawString/rawData when exact distinctions matter.

## Caching, refresh, persistence, and clearing

For ordinary app use, call `getAttribution()` and let the package cache its result. You
do not need to call `getSavedAttribution()` or `saveAttribution()` as part of the normal
retrieval flow. Use the manual methods only when you need to read or write a result
created outside that flow (for example, one returned by `parse()`).

```dart
// Normal flow: retrieves when needed and caches automatically.
final result = await MetaPlayInstallReferrer.getAttribution();

// Optional cache management for advanced cases:
final saved = await MetaPlayInstallReferrer.getSavedAttribution(); // null if none
await MetaPlayInstallReferrer.saveAttribution(result); // manually persist a result
await MetaPlayInstallReferrer.clearAttribution();
```

The first service call loads stored data. Later calls reuse memory. Successful retrievals, including empty referrers, are cached. Concurrent fetches share a request. Refresh compares results and writes only when changed; failed refreshes return an existing cached result when available.

Manual save stores the unfiltered result. Clear removes data and initialization state, allowing the next retrieval to fetch again. Do not use forceRefresh on every launch. The service does not monitor external storage changes.

## Marketing analytics dashboard integration

**Google Play install → package → application backend → company admin panel → campaign analysis**

The backend and admin panel are components **you build**. The package has no dashboard or upload service.

Choose fields appropriate to your reporting and serialize them for your own authenticated backend:

```dart
final result = await MetaPlayInstallReferrer.getAttribution(
  keys: ['utmSource', 'utmCampaign', 'gclid'],
);
final payload = <String, Object?>{
  'installationId': 'synthetic-install-001', // Replace with your own identifier.
  'attribution': result.filteredMap,
};
// Send payload using your application's backend client.
```

Do not include the Meta decryption key. Your application handles identifiers, event collection, deduplication, storage, and dashboards. Useful views include source/campaign installation counts, sign-up and purchase cohorts, retention and revenue by acquisition cohort, and campaign returns when spend is separately imported.

The referrer alone does not contain your purchase revenue or advertising spend. Install reporting and in-app conversion measurement are distinct; see [Google's app conversion guidance](https://support.google.com/google-ads/answer/16056245?hl=en).

## Demo

**Illustrative demo using sample data.** Values are generated through the public parser; this is not a device recording.

![Animated sample of Google referrer parsing into raw, camelCase and filtered attribution maps](doc/assets/demo.gif)

[Static demo fallback](doc/assets/demo.png) · [Asset generation instructions](tool/README.md)

## Runnable example

An Android example app is included in [`example/`](example). From the repository root:

```sh
cd example
flutter pub get
flutter run
```

The app shows live Google Play retrieval, cached access, force refresh, and parsing a sample
referrer without contacting Google Play. Live retrieval requires an Android device installed
through Google Play; the sample parser works on an emulator or other supported Flutter host.

## Errors, limitations, and troubleshooting

- Catch retrieval exceptions for unavailable Play services or other failures when no cached result exists. Inspect decryptionError separately.
- An empty referrer is a valid cached result. No attribution field is guaranteed.
- Ordinary non-JSON values are preserved. Malformed input can still fail parsing; handle exceptions from parse.
- Decryption supports the implemented Meta payload shape; this is not a general encrypted-platform decoder.
- Local persistence is not encrypted by this package. Avoid logging raw attribution or secrets in production.
- Inputs longer than 8,192 characters use background-isolate parsing; smaller inputs avoid isolate startup overhead. Jank-free performance has not been verified on devices.
- This is referrer-based attribution, not a cross-platform, multi-touch, fraud-detection, or conversion-postback service.

## Migration and API reference

metaInstallReferrerKey is now **metaInstallReferrerDecryptionKey**. Meta map keys use camelCase. Legacy stored maps are migrated on read.

| API | Parameters / behavior |
|---|---|
| getAttribution | Optional decryption key, keys, forceRefresh (effective default false) |
| parse | Required rawString; optional decryption key and keys; no Play retrieval |
| getSavedAttribution | Returns cached/stored result or null |
| saveAttribution | Persists a complete unfiltered result |
| clearAttribution | Clears data and initialization state |
| MetaAttributionResult.fromJson / fromJsonString | Deserialize result data |

useCache is deprecated. useCache: false maps to a forced refresh; do not supply it together with forceRefresh. The decryption parameter rename and camelCase changes require call-site updates.

## Developer and license

Developed by **Baburam Nabik**.

Copyright (c) 2026 Baburam Nabik. Licensed under the [MIT License](LICENSE), allowing use, modification, and distribution, including commercial use, subject to its notice requirements and warranty disclaimer.
