import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:meta_play_install_referrer/meta_play_install_referrer.dart';

void main() {
  test('export documentation sample through public parser', () async {
    final result = await MetaPlayInstallReferrer.parse(
      rawString: 'utm_source=google&utm_medium=cpc&gclid=demo-click&custom_id=a&custom_id=b',
      keys: ['utm_source', 'gclid'],
    );
    expect(result.filteredMap, {'utmSource': 'google', 'gclid': 'demo-click'});
    expect(result.fullMap?['customId'], '["a","b"]');
    final nested = await MetaPlayInstallReferrer.parse(
      rawString: 'extra=${Uri.encodeQueryComponent('{"creative_id":"demo"}')}',
    );
    expect(nested.fullMap?['extra'], '{"creativeId":"demo"}');
    Directory('docs/assets').createSync(recursive: true);
    File('docs/assets/sample.json').writeAsStringSync(
      const JsonEncoder.withIndent('  ').convert(result.toJson()),
    );
  });
}
