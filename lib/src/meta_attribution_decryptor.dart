import 'dart:convert';

import 'package:cryptography/cryptography.dart';

class MetaDecryptionException implements Exception {
  final String message;
  const MetaDecryptionException(this.message);
  @override
  String toString() => message;
}

class MetaAttributionDecryptor {
  const MetaAttributionDecryptor();

  Future<Map<String, String?>> decrypt({
    required String keyHex,
    required String dataHex,
    required String nonceHex,
  }) async {
    final key = _hex(keyHex, 'key');
    final nonce = _hex(nonceHex, 'nonce');
    final encrypted = _hex(dataHex, 'encrypted payload');
    if (key.length != 32) {
      throw const MetaDecryptionException('Meta key must decode to exactly 32 bytes');
    }
    if (nonce.length != 12) {
      throw const MetaDecryptionException('Meta nonce must decode to exactly 12 bytes');
    }
    if (encrypted.length <= 16) {
      throw const MetaDecryptionException(
        'Encrypted payload must contain ciphertext and a 16-byte tag',
      );
    }
    final ciphertext = encrypted.sublist(0, encrypted.length - 16);
    final tag = encrypted.sublist(encrypted.length - 16);
    try {
      final plaintext = await AesGcm.with256bits().decrypt(
        SecretBox(ciphertext, nonce: nonce, mac: Mac(tag)),
        secretKey: SecretKey(key),
      );
      final decoded = jsonDecode(utf8.decode(plaintext));
      if (decoded is! Map<Object?, Object?>) {
        throw const MetaDecryptionException('Decrypted payload is not a JSON object');
      }
      return _mapFields(decoded);
    } on SecretBoxAuthenticationError {
      throw const MetaDecryptionException('Meta payload authentication failed');
    } on FormatException catch (error) {
      throw MetaDecryptionException('Decrypted Meta payload is invalid: ${error.message}');
    }
  }

  List<int> _hex(String value, String name) {
    if (value.length.isOdd || !RegExp(r'^[0-9a-fA-F]*$').hasMatch(value)) {
      throw MetaDecryptionException('$name must be valid hexadecimal');
    }
    final bytes = <int>[];
    for (var i = 0; i < value.length; i += 2) {
      bytes.add(int.parse(value.substring(i, i + 2), radix: 16));
    }
    return bytes;
  }

  Map<String, String?> _mapFields(Map<Object?, Object?> payload) {
    String? value(String key, [String? fallback]) {
      final selected = payload[key] ?? (fallback == null ? null : payload[fallback]);
      return selected?.toString();
    }

    return <String, String?>{
      for (final entry in payload.entries)
        entry.key.toString(): entry.value is Map || entry.value is List
            ? jsonEncode(entry.value)
            : entry.value?.toString(),
      'campaign_id': value('campaign_group_id'),
      'campaign_name': value('campaign_group_name'),
      'adgroup_id': value('campaign_id'),
      'adgroup_name': value('campaign_name'),
      'ad_id': value('ad_id', 'adgroup_id'),
      'ad_name': value('adgroup_name'),
      'publisher_platform': value('publisher_platform'),
      'platform_position': value('platform_position'),
      'account_id': value('account_id'),
      'ad_objective_name': value('ad_objective_name'),
    };
  }
}
