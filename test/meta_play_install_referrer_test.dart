import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meta_play_install_referrer/meta_play_install_referrer.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await MetaPlayInstallReferrer.clearAttribution();
  });

  group('source normalization and parsing', () {
    test('normalizes Facebook, Instagram, and preserves unknown sources', () async {
      final facebook = await MetaPlayInstallReferrer.parse(
        rawString: 'utm_source=APPS.FACEBOOK.COM&utm_campaign=fb4a',
        metaInstallReferrerKey: '',
      );
      final instagram = await MetaPlayInstallReferrer.parse(
        rawString: 'utm_source=instagram',
        metaInstallReferrerKey: '',
      );
      final unknown = await MetaPlayInstallReferrer.parse(
        rawString: 'utm_source=partner.example',
        metaInstallReferrerKey: '',
      );
      expect(facebook.map?['utmSource'], 'facebook');
      expect(instagram.map?['utmSource'], 'instagram');
      expect(unknown.map?['utmSource'], 'partner.example');
      expect(facebook.map?['utmCampaign'], 'fb4a');
    });

    test('parses URL-encoded Meta JSON once and preserves raw input', () async {
      final content = Uri.encodeQueryComponent(jsonEncode(<String, Object>{
        'app': '1728622824999623',
        't': 1794890941,
        'source': <String, String>{'data': 'bad', 'nonce': 'bad'},
      }));
      final raw = 'utm_source=apps.facebook.com&utm_content=$content';
      final result = await MetaPlayInstallReferrer.parse(
        rawString: raw,
        metaInstallReferrerKey: '',
      );
      expect(result.rawString, raw);
      expect(result.map?['utmSource'], 'facebook');
      expect(result.map?['appId'], '1728622824999623');
      expect(result.map?['timestamp'], '1794890941');
      expect(result.decryptionError, isNotNull);
    });

    test('handles missing content and malformed JSON', () async {
      final missing = await MetaPlayInstallReferrer.parse(
        rawString: 'utm_source=newsletter',
        metaInstallReferrerKey: '',
      );
      final malformed = await MetaPlayInstallReferrer.parse(
        rawString: 'utm_source=facebook&utm_content=%7Bbad',
        metaInstallReferrerKey: '',
      );
      expect(missing.decryptionError, isNull);
      expect(missing.map?['utmSource'], 'newsletter');
      expect(malformed.rawString, 'utm_source=facebook&utm_content=%7Bbad');
      expect(malformed.decryptionError, isNotNull);
    });
  });

  group('persistence and retrieval', () {
    test('saves, migrates, reads, and clears attribution', () async {
      await MetaPlayInstallReferrer.saveAttribution(const MetaAttributionResult(
        rawString: 'utm_source=apps.facebook.com',
        map: <String, String?>{'utm_source': 'apps.facebook.com'},
      ));
      final saved = await MetaPlayInstallReferrer.getSavedAttribution();
      expect(saved?.map?['utmSource'], 'facebook');
      await MetaPlayInstallReferrer.clearAttribution();
      expect(await MetaPlayInstallReferrer.getSavedAttribution(), isNull);
    });

    test('returns cached data and does not fetch', () async {
      await MetaPlayInstallReferrer.saveAttribution(const MetaAttributionResult(
        rawString: 'utm_source=facebook',
        map: <String, String?>{'utmSource': 'facebook'},
      ));
      var fetches = 0;
      MetaPlayInstallReferrer.configureForTesting(fetcher: () async {
        fetches++;
        return 'utm_source=instagram';
      });
      final result = await MetaPlayInstallReferrer.getAttribution(metaInstallReferrerKey: '');
      expect(result.map?['utmSource'], 'facebook');
      expect(fetches, 0);
    });
  });

  group('AES-256-GCM', () {
    test('decrypts and maps fields', () async {
      final key = List<int>.generate(32, (index) => index);
      final nonce = List<int>.generate(12, (index) => 100 + index);
      final secretBox = await AesGcm.with256bits().encrypt(
        utf8.encode(jsonEncode(<String, Object>{
          'campaign_group_id': 10,
          'campaign_group_name': 'Campaign',
          'campaign_id': 20,
          'campaign_name': 'Ad',
          'adgroup_id': 30,
          'adgroup_name': 'Ad Group',
          'publisher_platform': 'facebook',
        })),
        secretKey: SecretKey(key),
        nonce: nonce,
      );
      final encrypted = <int>[...secretBox.cipherText, ...secretBox.mac.bytes];
      final content = Uri.encodeQueryComponent(jsonEncode(<String, Object>{
        'app': 'app',
        't': 1,
        'source': <String, String>{
          'data': encrypted.map((value) => value.toRadixString(16).padLeft(2, '0')).join(),
          'nonce': nonce.map((value) => value.toRadixString(16).padLeft(2, '0')).join(),
        },
      }));
      final result = await MetaPlayInstallReferrer.parse(
        rawString: 'utm_source=facebook&utm_content=$content',
        metaInstallReferrerKey: key.map((value) => value.toRadixString(16).padLeft(2, '0')).join(),
      );
      expect(result.decryptionError, isNull);
      expect(result.map?['campaign_id'], '10');
      expect(result.map?['adgroup_id'], '20');
      expect(result.map?['ad_id'], '30');
      expect(result.map?['ad_name'], 'Ad Group');
    });
  });
}
