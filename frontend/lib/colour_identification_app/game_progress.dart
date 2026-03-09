import 'services/progress_service.dart';

/// Public facade for game progress.
/// API is identical to the original in-memory implementation but now
/// delegates to ProgressService for MongoDB persistence.
/// No game page needs to be modified.
class GameProgress {
  static const int totalLevels = ProgressService.totalLevels;

  static int getStars(String gameKey, int level) =>
      ProgressService.getStars(gameKey, level);

  static void setStars(String gameKey, int level, int stars) =>
      ProgressService.setStars(gameKey, level, stars);

  static bool isLevelUnlocked(String gameKey, int level) =>
      ProgressService.isLevelUnlocked(gameKey, level);
}
