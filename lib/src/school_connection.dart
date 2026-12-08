/// School-specific phone builds provide their HTTPS origin at build time.
/// There is deliberately no fallback to a shared production server.
class SchoolConnection {
  const SchoolConnection._();

  static const _configuredValue = String.fromEnvironment(
    'CAMPURA_API_BASE_URL',
  );

  static Uri? readBaseUri([String configuredValue = _configuredValue]) {
    final value = configuredValue.trim();
    if (value.isEmpty || value != configuredValue) return null;
    if (RegExp(r'\s').hasMatch(value) ||
        !RegExp(r'^https://', caseSensitive: false).hasMatch(value)) {
      return null;
    }
    final uri = Uri.tryParse(value);
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment ||
        (uri.path.isNotEmpty && uri.path != '/')) {
      return null;
    }
    if (uri.hasPort && (uri.port < 1 || uri.port > 65535)) return null;
    if (!uri.hasPort && value.split('/').skip(2).firstOrNull?.endsWith(':') == true) {
      return null;
    }
    return uri.replace(
      scheme: 'https',
      host: uri.host.toLowerCase(),
      port: uri.hasPort && uri.port == 443 ? null : uri.port,
      path: '',
      query: null,
      fragment: null,
    );
  }
}
