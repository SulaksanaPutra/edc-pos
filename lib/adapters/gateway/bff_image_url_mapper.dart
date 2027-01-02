String? resolveBffImageUrl(String baseUrl, String? url) {
  final trimmed = url?.trim() ?? '';
  if (trimmed.isEmpty) {
    return null;
  }
  if (!trimmed.startsWith('/')) {
    return trimmed;
  }
  final base = baseUrl.endsWith('/') ? baseUrl.substring(0, baseUrl.length - 1) : baseUrl;
  return '$base$trimmed';
}
