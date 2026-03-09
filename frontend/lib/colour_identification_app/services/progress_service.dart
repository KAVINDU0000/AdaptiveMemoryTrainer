import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import 'api_service.dart';

/// Manages game progress: device UUID identity, in-memory cache, and async MongoDB sync.
///
/// All read operations are synchronous (from cache).
/// All writes update the cache immediately then fire-and-forget a background push to MongoDB.
/// This means the UI never waits for network calls.
class ProgressService {
  static const int totalLevels = 5;
  static const List<String> _gameKeys = ['match', 'sequence', 'sorting', 'mixing'];

  // In-memory cache — the single source of truth during a session.
  static final Map<String, List<int>> _cache = {
    'match':    [0, 0, 0, 0, 0],
    'sequence': [0, 0, 0, 0, 0],
    'sorting':  [0, 0, 0, 0, 0],
    'mixing':   [0, 0, 0, 0, 0],
  };

  static String? _userId;

  // ── Initialisation ──────────────────────────────────────────────────────────

  /// Must be awaited in main() before runApp().
  /// Creates or loads the device UUID, then fetches remote progress into the cache.
  /// Completes in under 1 s when online, or after 8 s timeout when offline.
  static Future<void> init() async {
    await _ensureUserId();
    await _loadFromBackend();
  }

  static Future<void> _ensureUserId() async {
    final prefs = await SharedPreferences.getInstance();
    _userId = prefs.getString('user_id');
    if (_userId == null) {
      _userId = const Uuid().v4();
      await prefs.setString('user_id', _userId!);
    }
  }

  static Future<void> _loadFromBackend() async {
    if (_userId == null) return;
    final data = await ApiService.fetchProgress(_userId!);
    if (data == null) return;

    for (final key in _gameKeys) {
      final raw = data[key];
      if (raw is List && raw.length == totalLevels) {
        _cache[key] = List<int>.from(raw.map((v) => (v as num).toInt()));
      }
    }
  }

  // ── Public API ──────────────────────────────────────────────────────────────

  static String get userId => _userId ?? 'unknown';

  /// Returns the best star count (0–3) for [gameKey] at [level]. Synchronous.
  static int getStars(String gameKey, int level) =>
      _cache[gameKey]?[level] ?? 0;

  /// Saves [stars] if it is a new best for [level], then syncs to MongoDB in background.
  static void setStars(String gameKey, int level, int stars) {
    if (!_cache.containsKey(gameKey) || level >= totalLevels) return;
    if (stars > _cache[gameKey]![level]) {
      _cache[gameKey]![level] = stars;
      _syncToBackend();
    }
  }

  /// Level 0 is always unlocked.
  /// Levels 1–4 require ≥2 stars on the previous level (>50% accuracy).
  static bool isLevelUnlocked(String gameKey, int level) {
    if (level == 0) return true;
    return getStars(gameKey, level - 1) >= 2;
  }

  // ── Background sync ─────────────────────────────────────────────────────────

  static void _syncToBackend() {
    if (_userId == null) return;
    // Fire-and-forget: copy cache to avoid mutation during transfer.
    ApiService.pushProgress(
      _userId!,
      {for (final k in _gameKeys) k: List<int>.from(_cache[k]!)},
    );
  }
}
