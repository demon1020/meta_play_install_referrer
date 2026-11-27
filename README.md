# meta_play_install_referrer

Android Flutter package for Google Play install attribution from Meta, Google Ads, and arbitrary referrer parameters. Only data actually present in the referrer is available.

```dart
final result = await MetaPlayInstallReferrer.getAttribution(
  metaInstallReferrerDecryptionKey: optionalMetaKey,
  keys: ['utm_source', 'gclid', 'campaignName'],
  forceRefresh: false,
);
print(result.rawString);
print(result.rawData);
print(result.fullMap); // map is an alias
print(result.filteredMap);
print(result.toJsonString());
```

The decryption key is optional. Only encrypted Meta payloads require it; missing/invalid keys return available data with decryptionError. Embedded app keys are not secure secret storage.

All sanitized keys use camelCase. Raw data preserves original query keys and repeated values; nested structures and repeated values become JSON strings in fullMap. Filters accept original or canonical names, omit missing keys, and leave the full result intact. Omitted keys produce a null filteredMap; an empty list produces an empty map. The exact original payload is always available in rawString.

The first call loads persisted attribution. Subsequent calls use memory. Successful retrievals, including empty referrers, are saved. forceRefresh fetches again and writes only when the result differs. Failed refreshes return an existing cached result. Concurrent fetches are shared. clearAttribution clears data and initialization state; the next call retrieves again. saveAttribution stores an unfiltered result.

Large inputs (over 8192 characters) are parsed in a background isolate. Smaller inputs avoid isolate startup overhead. Profile on target devices before making frame-time guarantees.

Migration: metaInstallReferrerKey is renamed to metaInstallReferrerDecryptionKey. Sanitized Meta fields now use camelCase. useCache is deprecated; use forceRefresh instead, and do not supply both. Legacy stored maps are migrated on read. Additional backend decryption callbacks and device performance benchmarks remain future enhancements.
