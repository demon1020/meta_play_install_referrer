import 'dart:convert';

import 'meta_attribution_decryptor.dart';
import 'meta_source_normalizer.dart';

class MetaAttributionParser {
  final MetaAttributionDecryptor decryptor;
  const MetaAttributionParser({this.decryptor = const MetaAttributionDecryptor()});

  Future<ParsedAttribution> parse(
      {required String rawString, required String metaInstallReferrerKey}) async {
    final values = Uri.parse('https://referrer.invalid/?$rawString').queryParameters;
    final map = <String, String?>{
      'utmSource': normalizeMetaSource(values['utm_source']),
      'utmMedium': values['utm_medium'],
      'utmCampaign': values['utm_campaign'],
      'utmContent': values['utm_content'],
      'utmTerm': values['utm_term'],
      'appId': null,
      'timestamp': null,
      'isMetaReferrer': null,
      ..._emptyMetaFields(),
    };
    String? error;
    final content = values['utm_content'];
    if (content != null && content.isNotEmpty) {
      try {
        final payload = jsonDecode(content);
        if (payload is! Map) throw const FormatException('utm_content JSON must be an object');
        map['appId'] = payload['app']?.toString();
        map['timestamp'] = payload['t']?.toString();
        map['isMetaReferrer'] = 'true';
        final source = payload['source'];
        if (source is! Map) throw const FormatException('Meta payload is missing source');
        final decrypted = await decryptor.decrypt(
          keyHex: metaInstallReferrerKey,
          dataHex: source['data']?.toString() ?? '',
          nonceHex: source['nonce']?.toString() ?? '',
        );
        map.addAll(decrypted);
      } catch (exception) {
        error = exception.toString();
      }
    }
    return ParsedAttribution(map: normalizeAttributionMap(map), error: error);
  }

  Map<String, String?> _emptyMetaFields() => <String, String?>{
        'campaign_id': null,
        'campaign_name': null,
        'adgroup_id': null,
        'adgroup_name': null,
        'ad_id': null,
        'ad_name': null,
        'publisher_platform': null,
        'platform_position': null,
        'account_id': null,
        'ad_objective_name': null,
      };
}

class ParsedAttribution {
  final Map<String, String?> map;
  final String? error;
  const ParsedAttribution({required this.map, this.error});
}
