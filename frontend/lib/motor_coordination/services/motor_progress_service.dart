import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// Persists motor coordination game stats to SharedPreferences.
/// All read/write operations are async; callers should await them.
class MotorProgressService {
  static const _keyTotalSessions = 'motor_total_sessions';
  static const _keyTotalCorrect  = 'motor_total_correct';
  static const _keyTotalAttempts = 'motor_total_attempts';
  static const _keyRecentSessions = 'motor_recent_sessions';

  /// Save the result of one completed game session.
  static Future<void> saveSession({
    required int totalCorrect,
    required int totalAttempts,
  }) async {
    if (totalAttempts <= 0) return;
    final prefs = await SharedPreferences.getInstance();

    final sessions = prefs.getInt(_keyTotalSessions) ?? 0;
    final correct  = prefs.getInt(_keyTotalCorrect)  ?? 0;
    final attempts = prefs.getInt(_keyTotalAttempts) ?? 0;

    await prefs.setInt(_keyTotalSessions, sessions + 1);
    await prefs.setInt(_keyTotalCorrect,  correct  + totalCorrect);
    await prefs.setInt(_keyTotalAttempts, attempts + totalAttempts);

    // Maintain a rolling list of the last 10 sessions
    final recentJson = prefs.getString(_keyRecentSessions) ?? '[]';
    final recent = List<Map<String, dynamic>>.from(
      (jsonDecode(recentJson) as List).cast<Map<String, dynamic>>(),
    );
    recent.insert(0, {
      'correct':  totalCorrect,
      'attempts': totalAttempts,
      'date':     DateTime.now().toIso8601String(),
    });
    if (recent.length > 10) recent.removeLast();
    await prefs.setString(_keyRecentSessions, jsonEncode(recent));
  }

  /// Returns aggregated stats for display in the dashboard.
  static Future<Map<String, dynamic>> getStats() async {
    final prefs = await SharedPreferences.getInstance();

    final sessions = prefs.getInt(_keyTotalSessions) ?? 0;
    final correct  = prefs.getInt(_keyTotalCorrect)  ?? 0;
    final attempts = prefs.getInt(_keyTotalAttempts) ?? 0;

    final recentJson = prefs.getString(_keyRecentSessions) ?? '[]';
    final recent = List<Map<String, dynamic>>.from(
      (jsonDecode(recentJson) as List).cast<Map<String, dynamic>>(),
    );

    return {
      'sessions':  sessions,
      'correct':   correct,
      'attempts':  attempts,
      'accuracy':  attempts > 0 ? (correct / attempts * 100.0) : 0.0,
      'recent':    recent,
    };
  }
}
