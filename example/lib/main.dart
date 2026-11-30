// The package supports Flutter 3.41+, where material.dart is the standard UI library.
// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:meta_play_install_referrer/meta_play_install_referrer.dart';

const _metaReferrerDecryptionKey =
    String.fromEnvironment('META_REFERRER_DECRYPTION_KEY');

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const AttributionExampleApp());
}

class AttributionExampleApp extends StatelessWidget {
  const AttributionExampleApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Install referrer example',
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
    ),
    home: const AttributionPage(),
  );
}

class AttributionPage extends StatefulWidget {
  const AttributionPage({super.key});

  @override
  State<AttributionPage> createState() => _AttributionPageState();
}

class _AttributionPageState extends State<AttributionPage> {
  Future<MetaAttributionResult>? _request;
  String _mode = 'Live Google Play referrer';

  void _loadLive({bool refresh = false}) {
    setState(() {
      _mode = refresh
          ? 'Fresh Google Play referrer'
          : 'Live Google Play referrer';
      _request = MetaPlayInstallReferrer.getAttribution(
        metaInstallReferrerDecryptionKey:
            _metaReferrerDecryptionKey.isEmpty ? null : _metaReferrerDecryptionKey,
        keys: const ['utmSource', 'utmMedium', 'utmCampaign', 'gclid'],
        forceRefresh: refresh,
      );
    });
  }

  void _parseSample() {
    setState(() {
      _mode = 'Parsed sample (no Play Store request)';
      _request = MetaPlayInstallReferrer.parse(
        rawString:
            'utm_source=google&utm_medium=cpc&utm_campaign=example&gclid=demo-click',
        keys: const ['utmSource', 'utmMedium', 'utmCampaign', 'gclid'],
      );
    });
  }

  @override
  void initState() {
    super.initState();
    _loadLive();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Install referrer example')),
    body: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(_mode, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton(
                  onPressed: () => _loadLive(),
                  child: const Text('Load cached / live'),
                ),
                OutlinedButton(
                  onPressed: () => _loadLive(refresh: true),
                  child: const Text('Force refresh'),
                ),
                OutlinedButton(
                  onPressed: _parseSample,
                  child: const Text('Parse sample'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Expanded(
              child: FutureBuilder<MetaAttributionResult>(
                future: _request,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return SelectableText(
                      'Could not retrieve attribution:\n${snapshot.error}',
                    );
                  }
                  final result = snapshot.data;
                  if (result == null) return const SizedBox.shrink();
                  return SingleChildScrollView(
                    child: SelectableText(
                      result.toJsonString(),
                      style: const TextStyle(fontFamily: 'monospace'),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
