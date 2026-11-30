# Install referrer example

This Android app demonstrates cached and live Google Play Install Referrer retrieval,
force refresh, filtered output, and parsing a sample string without a Play Store request.

From the repository root, run:

```sh
cd example
flutter pub get
flutter run
```

Live retrieval needs an Android device installed through Google Play. The sample parser
does not need a store installation.

To enable decryption of supported encrypted Meta referrers, provide a valid 64-character
hexadecimal (32-byte) key at build/run time:

```sh
flutter run --dart-define=META_REFERRER_DECRYPTION_KEY=<your-64-character-hex-key>
```

The example passes this value as `metaInstallReferrerDecryptionKey` to
`getAttribution()`. Without it, live retrieval still works for unencrypted referrer
fields. Do not commit a real key to source control; a key embedded in a client app can be
extracted.
