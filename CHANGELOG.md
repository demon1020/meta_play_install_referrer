# Changelog

## 1.0.0

Initial public release.

- Retrieve Android install referrer data through Google Play Install Referrer.
- Parse raw query parameters and preserve repeated values and the original referrer string.
- Optionally decrypt supported Meta attribution payloads with an AES-256-GCM key.
- Expose raw, normalized full, filtered, and JSON-serializable attribution results.
- Normalize source aliases and keys to camelCase while retaining generic parameters.
- Cache results in memory and persistent storage, with force refresh and clear operations.
- Parse large payloads in a background isolate.
