import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;

class AppConfig {
  AppConfig._();

  // Read from Vercel / CI / build-time environment variables (--dart-define=API_URL=...)
  static const String _dartDefineApiUrl = String.fromEnvironment('API_URL', defaultValue: '');
  static const String _dartDefineNextApiUrl = String.fromEnvironment('NEXT_PUBLIC_API_URL', defaultValue: '');

  static final Map<String, String> _envFileVars = {};

  /// Parses key=value lines from a .env file string (supports comments & quotes).
  @visibleForTesting
  static Map<String, String> parseEnvString(String raw) {
    final map = <String, String>{};
    for (final line in raw.split(RegExp(r'\r?\n'))) {
      final trimmed = line.trim();
      if (trimmed.isEmpty || trimmed.startsWith('#')) continue;
      final eqIdx = trimmed.indexOf('=');
      if (eqIdx <= 0) continue;
      final key = trimmed.substring(0, eqIdx).trim();
      var val = trimmed.substring(eqIdx + 1).trim();
      if ((val.startsWith('"') && val.endsWith('"')) ||
          (val.startsWith("'") && val.endsWith("'"))) {
        val = val.substring(1, val.length - 1);
      }
      if (key.isNotEmpty) {
        map[key] = val;
      }
    }
    return map;
  }

  /// Loads .env.local asset cleanly at startup (safe no-op if unavailable in tests/CI).
  static Future<void> loadEnv() async {
    _envFileVars.clear();
    try {
      final content = await rootBundle.loadString('.env.local');
      _envFileVars.addAll(parseEnvString(content));
    } catch (_) {
      // Safe fallback when .env.local asset is absent in test/CI environments
    }
  }

  static String get _compileTimeEnvUrl {
    final raw = _dartDefineApiUrl.isNotEmpty ? _dartDefineApiUrl : _dartDefineNextApiUrl;
    return raw.trim().replaceAll(RegExp(r'/+$'), '');
  }

  static String get _localEnvFileUrl {
    final raw = _envFileVars['API_URL'] ?? _envFileVars['NEXT_PUBLIC_API_URL'] ?? '';
    return raw.trim().replaceAll(RegExp(r'/+$'), '');
  }

  static String get apiBaseUrl {
    if (kIsWeb) {
      final host = Uri.base.host.toLowerCase();
      final isLocalHost = host == 'localhost' || host == '127.0.0.1';

      if (isLocalHost) {
        // Local run: --dart-define override -> .env.local -> localhost:8000 fallback
        if (_compileTimeEnvUrl.isNotEmpty) return _compileTimeEnvUrl;
        if (_localEnvFileUrl.isNotEmpty) return _localEnvFileUrl;
        return 'http://$host:8000/api';
      }

      // Production Web (Vercel): strictly uses Vercel Environment Variable (API_URL or NEXT_PUBLIC_API_URL)
      if (_compileTimeEnvUrl.isNotEmpty &&
          !_compileTimeEnvUrl.contains('localhost') &&
          !_compileTimeEnvUrl.contains('127.0.0.1')) {
        return _compileTimeEnvUrl;
      }
      return '/api';
    }

    // Non-web (Android / Desktop): build-time env var -> .env.local
    if (_compileTimeEnvUrl.isNotEmpty) return _compileTimeEnvUrl;
    if (_localEnvFileUrl.isNotEmpty) return _localEnvFileUrl;
    return 'http://localhost:8000/api';
  }

  static bool get isLocalEnvironment {
    final url = apiBaseUrl.toLowerCase();
    return url.contains('localhost') || url.contains('127.0.0.1');
  }

  static String cloudinaryThumb(String? url, {int width = 120, int height = 120}) {
    if (url == null || url.isEmpty) return '';
    if (url.contains('res.cloudinary.com') && url.contains('/upload/')) {
      return url.replaceFirst('/upload/', '/upload/w_$width,h_$height,c_fill,q_auto,f_auto/');
    }
    return url;
  }

  static String formatInr(num? amount) {
    final val = (amount ?? 0).toDouble();
    final isNeg = val < 0;
    final absVal = val.abs();
    final intVal = absVal.round();
    final s = intVal.toString();
    if (s.length <= 3) return '${isNeg ? '-' : ''}₹$s';
    final lastThree = s.substring(s.length - 3);
    final rest = s.substring(0, s.length - 3);
    final formattedRest = rest.replaceAllMapped(RegExp(r'(\d)(?=(\d\d)+$)'), (m) => '${m[1]},');
    return '${isNeg ? '-' : ''}₹$formattedRest,$lastThree';
  }

  static String formatDate(String? iso) {
    if (iso == null || iso.isEmpty) return '—';
    try {
      final dt = DateTime.parse(iso).toLocal();
      const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      return '${dt.day.toString().padLeft(2, '0')} ${months[dt.month - 1]} ${dt.year}';
    } catch (_) {
      return iso.length > 10 ? iso.substring(0, 10) : iso;
    }
  }

  static String formatDateTime(String? iso) {
    if (iso == null || iso.isEmpty) return '—';
    try {
      final dt = DateTime.parse(iso).toLocal();
      const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      final h24 = dt.hour;
      final ampm = h24 >= 12 ? 'PM' : 'AM';
      final h12 = (h24 % 12 == 0) ? 12 : (h24 % 12);
      final min = dt.minute.toString().padLeft(2, '0');
      return '${dt.day.toString().padLeft(2, '0')} ${months[dt.month - 1]} ${dt.year}, $h12:$min $ampm';
    } catch (_) {
      return formatDate(iso);
    }
  }
}
