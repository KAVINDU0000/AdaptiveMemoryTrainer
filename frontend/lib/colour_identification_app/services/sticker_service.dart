import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// Persists the child's earned sticker collection across sessions.
/// Each sticker is a small map: { emoji, name, game, earnedAt }.
class StickerService {
  static const String _key = 'sticker_album';

  /// Adds a new sticker to the saved collection.
  static Future<void> addSticker({
    required String emoji,
    required String name,
    required String game,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final list = await getStickers();
    list.add({
      'emoji': emoji,
      'name': name,
      'game': game,
      'earnedAt': DateTime.now().toIso8601String(),
    });
    await prefs.setString(_key, jsonEncode(list));
  }

  /// Returns all collected stickers, newest first.
  static Future<List<Map<String, String>>> getStickers() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return [];
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((e) => Map<String, String>.from(e as Map))
        .toList()
        .reversed
        .toList();
  }

  /// Total number of stickers earned.
  static Future<int> count() async => (await getStickers()).length;
}
