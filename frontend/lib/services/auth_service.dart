// lib/services/auth_service.dart
import 'dart:async';
import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;

class AuthService {
  static const String baseUrl = "http://10.208.107.110:5000/api";
  static const String _tokenKey = "auth_token";
  static const String _userKey = "auth_user";

  // encryptedSharedPreferences requires minSdk 23 (set in build.gradle.kts).
  // Uses Android KeyStore AES encryption — secure on all API 23+ devices.
  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
    iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock_this_device),
  );

  static final _googleSignIn = GoogleSignIn(scopes: ['email', 'profile']);

  // ── Validation helpers ───────────────────────────────────────────────────

  static String? validateUsername(String value) {
    if (value.trim().isEmpty) return 'Username is required';
    if (value.trim().length < 3) return 'Username must be at least 3 characters';
    if (!RegExp(r'^[a-zA-Z0-9_]+$').hasMatch(value.trim())) {
      return 'Only letters, numbers and underscores allowed';
    }
    return null;
  }

  static String? validatePassword(String value) {
    if (value.isEmpty) return 'Password is required';
    if (value.length < 8) return 'Password must be at least 8 characters';
    if (!RegExp(r'[A-Z]').hasMatch(value)) return 'Include at least one uppercase letter';
    if (!RegExp(r'[0-9]').hasMatch(value)) return 'Include at least one number';
    return null;
  }

  static String? validateDisplayName(String value) {
    if (value.trim().isEmpty) return 'Display name is required';
    if (value.trim().length < 2) return 'Name must be at least 2 characters';
    return null;
  }

  // ── Signup ───────────────────────────────────────────────────────────────

  static Future<Map<String, dynamic>?> signup(
      String username, String password, String displayName) async {
    try {
      final url = Uri.parse("$baseUrl/signup");
      final res = await http
          .post(
            url,
            headers: {"Content-Type": "application/json"},
            body: jsonEncode({
              "username": username.trim(),
              "password": password,
              "display_name": displayName.trim(),
            }),
          )
          .timeout(const Duration(seconds: 15));
      if (res.statusCode == 201) {
        final data = jsonDecode(res.body);
        await _saveTokenAndUser(data["token"], data["user"]);
        return data["user"];
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  // ── Login ────────────────────────────────────────────────────────────────

  static Future<Map<String, dynamic>?> login(
      String username, String password) async {
    try {
      final url = Uri.parse("$baseUrl/login");
      final res = await http
          .post(
            url,
            headers: {"Content-Type": "application/json"},
            body: jsonEncode({
              "username": username.trim(),
              "password": password,
            }),
          )
          .timeout(const Duration(seconds: 15));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        await _saveTokenAndUser(data["token"], data["user"]);
        return data["user"];
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  // ── Google Sign-In ───────────────────────────────────────────────────────

  static Future<Map<String, dynamic>?> signInWithGoogle() async {
    try {
      final account = await _googleSignIn.signIn();
      if (account == null) return null; // user cancelled

      final auth = await account.authentication;
      final idToken = auth.idToken;
      if (idToken == null) return null;

      final url = Uri.parse("$baseUrl/google-auth");
      final res = await http
          .post(
            url,
            headers: {"Content-Type": "application/json"},
            body: jsonEncode({"id_token": idToken}),
          )
          .timeout(const Duration(seconds: 15));

      if (res.statusCode == 200 || res.statusCode == 201) {
        final data = jsonDecode(res.body);
        await _saveTokenAndUser(data["token"], data["user"]);
        return data["user"];
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  // ── Secure storage ───────────────────────────────────────────────────────

  static Future<void> _saveTokenAndUser(
      String token, Map<String, dynamic> user) async {
    await _storage.write(key: _tokenKey, value: token);
    await _storage.write(key: _userKey, value: jsonEncode(user));
  }

  static Future<String?> getToken() async {
    return _storage.read(key: _tokenKey);
  }

  static Future<Map<String, dynamic>?> getUser() async {
    final u = await _storage.read(key: _userKey);
    if (u == null) return null;
    return jsonDecode(u);
  }

  static Future<String?> getUsername() async {
    final user = await getUser();
    if (user == null) return null;
    return user["display_name"] ?? user["username"];
  }

  static Future<bool> isLoggedIn() async {
    final token = await getToken();
    return token != null && token.isNotEmpty;
  }

  // ── Profile ──────────────────────────────────────────────────────────────

  static Future<Map<String, dynamic>?> fetchProfile() async {
    final token = await getToken();
    if (token == null) return null;
    try {
      final url = Uri.parse("$baseUrl/user/profile");
      final res = await http.get(
        url,
        headers: {"Authorization": "Bearer $token"},
      ).timeout(const Duration(seconds: 15));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        return data["profile"];
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  static Future<bool> updateProfile(Map<String, dynamic> data) async {
    final token = await getToken();
    if (token == null) return false;
    try {
      final url = Uri.parse("$baseUrl/user/profile");
      final res = await http
          .put(
            url,
            headers: {
              "Content-Type": "application/json",
              "Authorization": "Bearer $token",
            },
            body: jsonEncode(data),
          )
          .timeout(const Duration(seconds: 15));
      if (res.statusCode == 200) {
        if (data.containsKey("display_name")) {
          final u = await getUser();
          if (u != null) {
            u["display_name"] = data["display_name"];
            await _saveTokenAndUser(token, u);
          }
        }
        return true;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  // ── Admin ────────────────────────────────────────────────────────────────

  static const String _adminTokenKey = "admin_token";

  /// Returns null on success, or an error message string on failure.
  static Future<String?> adminLogin(String username, String password) async {
    try {
      final url = Uri.parse("$baseUrl/admin/login");
      final res = await http
          .post(
            url,
            headers: {"Content-Type": "application/json"},
            body: jsonEncode({"username": username, "password": password}),
          )
          .timeout(const Duration(seconds: 15));

      // Try to parse JSON — server may return HTML on 404/500
      Map<String, dynamic>? body;
      try {
        body = jsonDecode(res.body) as Map<String, dynamic>;
      } catch (_) {
        // Non-JSON response (HTML error page, e.g. Flask 404)
        return "Server error ${res.statusCode} — restart the backend and try again.";
      }

      if (res.statusCode == 200) {
        await _storage.write(key: _adminTokenKey, value: body["token"] as String);
        return null; // success
      }
      return body["error"] as String? ?? "Login failed (${res.statusCode})";
    } on Exception catch (e) {
      if (e is TimeoutException) {
        return "Request timed out — check the server is running.";
      }
      return "Cannot reach server: $e";
    }
  }

  static Future<String?> getAdminToken() async {
    return _storage.read(key: _adminTokenKey);
  }

  static Future<void> adminLogout() async {
    await _storage.delete(key: _adminTokenKey);
  }

  // ── Logout ───────────────────────────────────────────────────────────────

  static Future<void> logout() async {
    await _storage.delete(key: _tokenKey);
    await _storage.delete(key: _userKey);
    try {
      await _googleSignIn.signOut();
    } catch (_) {}
  }
}
