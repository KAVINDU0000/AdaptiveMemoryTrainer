import 'dart:convert';
import 'package:http/http.dart' as http;

/// Low-level HTTP wrapper for the progress backend.
/// All methods return null/false on any network or parse failure so callers
/// can treat failures as "no data available" without crashing.
class ApiService {
  // Android emulator routes to host machine via 10.0.2.2.
  // For a physical device, change to your LAN IP, e.g. 192.168.1.x:3000.
  static const String _baseUrl = 'http://10.255.213.127:3000/api';

  static const Duration _timeout = Duration(seconds: 8);

  /// Fetch progress for [userId]. Returns the decoded JSON map or null on failure.
  static Future<Map<String, dynamic>?> fetchProgress(String userId) async {
    try {
      final uri = Uri.parse('$_baseUrl/progress/$userId');
      final response = await http.get(uri).timeout(_timeout);
      if (response.statusCode == 200) {
        return jsonDecode(response.body) as Map<String, dynamic>;
      }
    } catch (_) {
      // Network unavailable, timeout, or parse error — fail silently.
    }
    return null;
  }

  /// Push [progress] for [userId]. Returns true on success, false on any failure.
  static Future<bool> pushProgress(
    String userId,
    Map<String, List<int>> progress,
  ) async {
    try {
      final uri = Uri.parse('$_baseUrl/progress/$userId');
      final body = jsonEncode({
        'match':    progress['match'],
        'sequence': progress['sequence'],
        'sorting':  progress['sorting'],
        'mixing':   progress['mixing'],
      });
      final response = await http
          .put(uri, headers: {'Content-Type': 'application/json'}, body: body)
          .timeout(_timeout);
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }
}
