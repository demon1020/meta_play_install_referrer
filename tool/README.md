# Reproduce the documentation assets

From the repository root, with Flutter installed:

```sh
flutter pub get
flutter test tool/export_demo_test.dart
python3 -m venv /tmp/referrer-docs-venv
/tmp/referrer-docs-venv/bin/pip install Pillow==11.3.0
/tmp/referrer-docs-venv/bin/python tool/generate_assets.py
```

The exporter calls the public parser, verifies sample outputs, and writes
docs/assets/sample.json. The renderer creates overview.png, demo.png, and demo.gif.
Only synthetic data is used. The GIF is an illustrative sequence, not a device recording.
Rendering uses Arial on macOS or DejaVu Sans on Linux, so font metrics may vary.
