import 'dart:convert';
import 'dart:async';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:meta_play_install_referrer/meta_play_install_referrer.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:meta_play_install_referrer/src/meta_referrer_service.dart';

void main() {
  test('keyless Google data preserves repeats and filters independently', () async {
    final result = await MetaPlayInstallReferrer.parse(
      rawString: 'utm_source=google&gclid=123&custom_id=a&custom_id=b',
      keys: ['utm_source', 'gclid'],
    );
    expect(result.decryptionError, isNull);
    expect(result.rawData?['custom_id'], ['a', 'b']);
    expect(result.fullMap?['customId'], '["a","b"]');
    expect(result.filteredMap, {'utmSource': 'google', 'gclid': '123'});
    expect(
      MetaAttributionResult.fromJsonString(result.toJsonString()).filteredMap,
      result.filteredMap,
    );
  });
  test('force refresh replaces cached data', () async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    var calls = 0;
    final service = MetaReferrerService(fetcher: () async => 'gclid=${++calls}');
    await service.get();
    expect((await service.get()).fullMap?['gclid'], '1');
    expect((await service.get(forceRefresh: true)).fullMap?['gclid'], '2');
    expect(calls, 2);
  });
  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    await MetaPlayInstallReferrer.clearAttribution();
  });

  group('source normalization and parsing', () {
    test('normalizes Facebook, Instagram, and preserves unknown sources', () async {
      final facebook = await MetaPlayInstallReferrer.parse(
        rawString: 'utm_source=APPS.FACEBOOK.COM&utm_campaign=fb4a',
        metaInstallReferrerDecryptionKey: '',
      );
      final instagram = await MetaPlayInstallReferrer.parse(
        rawString: 'utm_source=instagram',
        metaInstallReferrerDecryptionKey: '',
      );
      final unknown = await MetaPlayInstallReferrer.parse(
        rawString: 'utm_source=partner.example',
        metaInstallReferrerDecryptionKey: '',
      );
      expect(facebook.map?['utmSource'], 'facebook');
      expect(instagram.map?['utmSource'], 'instagram');
      expect(unknown.map?['utmSource'], 'partner.example');
      expect(facebook.map?['utmCampaign'], 'fb4a');
    });

    test('marks Meta and Google Ads attribution as paid', () async {
      final facebook = await MetaPlayInstallReferrer.parse(
        rawString: 'utm_source=facebook&utm_medium=organic',
        metaInstallReferrerDecryptionKey: '',
      );
      final google = await MetaPlayInstallReferrer.parse(
        rawString: 'utm_source=google&utm_medium=cpc',
        metaInstallReferrerDecryptionKey: '',
      );
      final other = await MetaPlayInstallReferrer.parse(
        rawString: 'utm_source=newsletter&utm_medium=email',
        metaInstallReferrerDecryptionKey: '',
      );

      expect(facebook.map?['utmMedium'], 'paid');
      expect(google.map?['utmMedium'], 'paid');
      expect(other.map?['utmMedium'], 'email');
    });

    test('parses URL-encoded Meta JSON once and preserves raw input', () async {
      final content = Uri.encodeQueryComponent(
        jsonEncode(<String, Object>{
          'app': '1728622824999623',
          't': 1794890941,
          'source': <String, String>{'data': 'bad', 'nonce': 'bad'},
        }),
      );
      final raw = 'utm_source=apps.facebook.com&utm_content=$content';
      final result = await MetaPlayInstallReferrer.parse(
        rawString: raw,
        metaInstallReferrerDecryptionKey: '',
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
        metaInstallReferrerDecryptionKey: '',
      );
      final malformed = await MetaPlayInstallReferrer.parse(
        rawString: 'utm_source=facebook&utm_content=%7Bbad',
        metaInstallReferrerDecryptionKey: '',
      );
      expect(missing.decryptionError, isNull);
      expect(missing.map?['utmSource'], 'newsletter');
      expect(malformed.rawString, 'utm_source=facebook&utm_content=%7Bbad');
      expect(malformed.decryptionError, isNull);
    });
  });

  group('persistence and retrieval', () {
    test('defensively copies the attribution map', () {
      final source = <String, String?>{'utmSource': 'facebook'};
      final result = MetaAttributionResult(rawString: '', map: source);
      source['utmSource'] = 'instagram';
      expect(result.map?['utmSource'], 'facebook');
      expect(() => result.map!['utmSource'] = 'instagram', throwsUnsupportedError);
    });

    test('saves, migrates, reads, and clears attribution', () async {
      await MetaPlayInstallReferrer.saveAttribution(
        MetaAttributionResult(
          rawString: 'utm_source=apps.facebook.com',
          map: <String, String?>{'utm_source': 'apps.facebook.com'},
        ),
      );
      final saved = await MetaPlayInstallReferrer.getSavedAttribution();
      expect(saved?.map?['utmSource'], 'facebook');
      await MetaPlayInstallReferrer.clearAttribution();
      expect(await MetaPlayInstallReferrer.getSavedAttribution(), isNull);
    });

    test('returns cached data and does not fetch', () async {
      await MetaPlayInstallReferrer.saveAttribution(
        MetaAttributionResult(
          rawString: 'utm_source=facebook',
          map: <String, String?>{'utmSource': 'facebook'},
        ),
      );
      var fetches = 0;
      final service = MetaReferrerService(
        fetcher: () async {
          fetches++;
          return 'utm_source=instagram';
        },
      );
      final result = await service.get(key: '');
      expect(result.map?['utmSource'], 'facebook');
      expect(fetches, 0);
    });

    test('initializes once and does not fetch again on later launches', () async {
      var fetches = 0;
      final firstService = MetaReferrerService(
        fetcher: () async {
          fetches++;
          return 'utm_source=facebook';
        },
      );
      final first = await firstService.get(key: '');
      final secondService = MetaReferrerService(
        fetcher: () async {
          fetches++;
          return 'utm_source=instagram';
        },
      );
      final second = await secondService.get(key: '', forceRefresh: false);

      expect(first.map?['utmSource'], 'facebook');
      expect(second.map?['utmSource'], 'facebook');
      expect(fetches, 1);
    });

    test('initializes after an empty referrer and does not retry', () async {
      var fetches = 0;
      final firstService = MetaReferrerService(
        fetcher: () async {
          fetches++;
          return '';
        },
      );
      final first = await firstService.get(key: '');
      final secondService = MetaReferrerService(
        fetcher: () async {
          fetches++;
          return 'utm_source=facebook';
        },
      );
      final second = await secondService.get(key: '');

      expect(first.rawString, isEmpty);
      expect(second.rawString, isEmpty);
      expect(fetches, 1);
    });

    test('clearing attribution resets initialization', () async {
      var fetches = 0;
      final service = MetaReferrerService(
        fetcher: () async {
          fetches++;
          return 'utm_source=facebook';
        },
      );
      await service.get(key: '');
      await service.clear();

      final result = await service.get(key: '', forceRefresh: false);

      expect(result.rawString, 'utm_source=facebook');
      expect(fetches, 2);
    });

    test('manual save marks attribution as initialized', () async {
      await MetaPlayInstallReferrer.saveAttribution(
        MetaAttributionResult(
          rawString: 'utm_source=facebook',
          map: <String, String?>{'utmSource': 'facebook'},
        ),
      );
      var fetches = 0;
      final service = MetaReferrerService(
        fetcher: () async {
          fetches++;
          return 'utm_source=instagram';
        },
      );

      final result = await service.get(key: '', forceRefresh: false);

      expect(result.map?['utmSource'], 'facebook');
      expect(fetches, 0);
    });

    test('preserves cached data when refresh fails', () async {
      await MetaPlayInstallReferrer.saveAttribution(
        MetaAttributionResult(
          rawString: 'utm_source=facebook',
          map: <String, String?>{'utmSource': 'facebook'},
        ),
      );
      final service = MetaReferrerService(
        fetcher: () async => throw StateError('Play unavailable'),
      );
      final result = await service.get(key: '', forceRefresh: false);
      expect(result.map?['utmSource'], 'facebook');
    });

    test('deduplicates concurrent refreshes', () async {
      final completer = Completer<String>();
      var fetches = 0;
      final service = MetaReferrerService(
        fetcher: () {
          fetches++;
          return completer.future;
        },
      );
      final first = service.get(key: '', forceRefresh: false);
      final second = service.get(key: '', forceRefresh: false);
      completer.complete('utm_source=facebook');
      await Future.wait(<Future<MetaAttributionResult>>[first, second]);
      expect(fetches, 1);
    });
  });

  group('AES-256-GCM', () {
    test('decrypts and maps fields', () async {
      final key = List<int>.generate(32, (index) => index);
      final nonce = List<int>.generate(12, (index) => 100 + index);
      final secretBox = await AesGcm.with256bits().encrypt(
        utf8.encode(
          jsonEncode(<String, Object>{
            'campaign_group_id': 10,
            'campaign_group_name': 'Campaign',
            'campaign_id': 20,
            'campaign_name': 'Ad',
            'adgroup_id': 30,
            'adgroup_name': 'Ad Group',
            'publisher_platform': 'facebook',
          }),
        ),
        secretKey: SecretKey(key),
        nonce: nonce,
      );
      final encrypted = <int>[...secretBox.cipherText, ...secretBox.mac.bytes];
      final content = Uri.encodeQueryComponent(
        jsonEncode(<String, Object>{
          'app': 'app',
          't': 1,
          'source': <String, String>{
            'data': encrypted.map((value) => value.toRadixString(16).padLeft(2, '0')).join(),
            'nonce': nonce.map((value) => value.toRadixString(16).padLeft(2, '0')).join(),
          },
        }),
      );
      final result = await MetaPlayInstallReferrer.parse(
        rawString: 'utm_source=facebook&utm_content=$content',
        metaInstallReferrerDecryptionKey: key
            .map((value) => value.toRadixString(16).padLeft(2, '0'))
            .join(),
      );
      expect(result.decryptionError, isNull);
      expect(result.map?['campaignId'], '10');
      expect(result.map?['adgroupId'], '20');
      expect(result.map?['adId'], '30');
      expect(result.map?['adName'], 'Ad Group');
    });
  });
}
