import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ApiConfig {
  /// Build-time default for physical phones (BLE needs a real device), e.g.
  /// flutter run --dart-define=API_BASE_URL=http://192.168.1.20:8000/api/v1
  static const String _buildDefault = String.fromEnvironment("API_BASE_URL");

  /// Address typed in Menu & Settings > Server Address; wins over the build default so a demo
  /// laptop on another network can be used without rebuilding the app.
  static String? _savedUrl;
  static const String _savedUrlKey = "server_url";

  static String get baseUrl {
    if (_savedUrl != null) return _savedUrl!;
    if (_buildDefault.isNotEmpty) return _buildDefault;
    if (kIsWeb) {
      return "http://localhost:8000/api/v1";
    }
    // Android emulator alias for host machine localhost
    if (defaultTargetPlatform == TargetPlatform.android) {
      return "http://10.0.2.2:8000/api/v1";
    }
    return "http://localhost:8000/api/v1";
  }

  /// Preserve HTTPS and IPv6 brackets when editing the current server.
  static String get serverLabel {
    final uri = Uri.parse(baseUrl);
    final host = uri.host.contains(':') ? '[${uri.host}]' : uri.host;
    return "${uri.scheme}://$host:${uri.port}";
  }

  /// Unauthenticated health check, outside the versioned API.
  static String get healthUrl => Uri.parse(baseUrl).replace(path: "/health").toString();

  static const Duration timeoutDuration = Duration(seconds: 8);

  /// "192.168.1.20", "192.168.1.20:8000" or "http://host:8000" -> "http://host:8000/api/v1".
  /// Returns null when the input is not a usable address.
  static String? normalizeServerAddress(String input) {
    var text = input.trim();
    if (text.isEmpty) return null;
    if (!text.contains("://")) text = "http://$text";

    final uri = Uri.tryParse(text);
    if (uri == null ||
        !const {'http', 'https'}.contains(uri.scheme) ||
        uri.host.isEmpty ||
        uri.authority.contains('@') ||
        uri.host.contains('%') ||
        uri.hasQuery ||
        uri.hasFragment ||
        !const {'', '/', '/api/v1', '/api/v1/'}.contains(uri.path)) {
      return null;
    }
    // Uri drops explicit default ports (https:443, http:80).
    final authority = text.split('://').last.split('/').first;
    if (authority.endsWith(':')) return null;
    final hasPort = RegExp(r':\d+$').hasMatch(authority);
    final port = hasPort ? uri.port : 8000;
    if (port < 1 || port > 65535) return null;
    return Uri(scheme: uri.scheme, host: uri.host, port: port, path: '/api/v1').toString();
  }

  static Future<void> loadSavedServer() async {
    final prefs = await SharedPreferences.getInstance();
    _savedUrl = prefs.getString(_savedUrlKey);
  }

  static Future<void> saveServer(String url) async {
    _savedUrl = url;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_savedUrlKey, url);
  }
}
