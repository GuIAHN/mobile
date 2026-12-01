import 'dart:convert';

/// A consistency check only. The server remains responsible for JWT validation.
class AccessTokenContext {
  const AccessTokenContext(this.userId, this.role);
  final String userId;
  final String role;

  static AccessTokenContext? read(String? token) {
    try {
      final parts = token!.split('.');
      if (parts.length != 3) return null;
      final payload = jsonDecode(
          utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))));
      if (payload is! Map ||
          payload['sub'] is! String ||
          payload['role'] is! String) {
        return null;
      }
      return AccessTokenContext(
          payload['sub'] as String, payload['role'] as String);
    } catch (_) {
      return null;
    }
  }
}
