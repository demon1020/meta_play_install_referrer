String? normalizeMetaSource(String? value) {
  if (value == null) return null;
  final trimmed = value.trim();
  switch (trimmed.toLowerCase()) {
    case 'apps.facebook.com':
    case 'facebook':
      return 'facebook';
    case 'apps.instagram.com':
    case 'instagram':
      return 'instagram';
    default:
      return trimmed;
  }
}

Map<String, String?> normalizeAttributionMap(Map<String, String?> source) {
  final result = <String, String?>{...source};
  final snakeSource = result['utm_source'];
  final camelSource = result['utmSource'];
  result['utmSource'] = normalizeMetaSource(camelSource ?? snakeSource);
  result.remove('utm_source');
  for (final pair in const <String, String>{
    'utm_medium': 'utmMedium',
    'utm_campaign': 'utmCampaign',
    'utm_content': 'utmContent',
    'utm_term': 'utmTerm',
  }.entries) {
    result[pair.value] ??= result.remove(pair.key);
  }
  return result;
}
