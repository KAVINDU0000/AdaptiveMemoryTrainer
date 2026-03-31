import 'package:shared_preferences/shared_preferences.dart';
import '../dyslexia_app/services/app_translations.dart';

/// Persists disability assessment results and determines the patient's
/// primary area of weakness to personalize game ordering.
class AssessmentService {
  static const _doneKey = 'assessment_done_v1';
  static const _disabilityKey = 'primary_disability_v1';

  static Future<bool> isCompleted() async {
    final p = await SharedPreferences.getInstance();
    return p.getBool(_doneKey) ?? false;
  }

  static Future<String?> getDisability() async {
    final p = await SharedPreferences.getInstance();
    return p.getString(_disabilityKey);
  }

  static Future<Map<String, int>> getScores() async {
    final p = await SharedPreferences.getInstance();
    return {
      'colour': p.getInt('as_colour') ?? 0,
      'memory': p.getInt('as_memory') ?? 0,
      'reading': p.getInt('as_reading') ?? 0,
      'motor': p.getInt('as_motor') ?? 0,
    };
  }

  /// Each score is 0–3. The weakest area becomes the primary disability
  /// and will be shown first in the Games tab.
  static Future<String> complete({
    required int colour,
    required int memory,
    required int reading,
    required int motor,
  }) async {
    final scores = {
      'memory': memory,
      'reading': reading,
      'motor': motor,
      'colour': colour,
    };
    final minVal = scores.values.reduce((a, b) => a < b ? a : b);
    // When tied, prioritize: memory > reading > motor > colour
    final weakest =
        ['memory', 'reading', 'motor', 'colour'].firstWhere((k) => scores[k] == minVal);

    final p = await SharedPreferences.getInstance();
    await p.setBool(_doneKey, true);
    await p.setString(_disabilityKey, weakest);
    await p.setInt('as_colour', colour);
    await p.setInt('as_memory', memory);
    await p.setInt('as_reading', reading);
    await p.setInt('as_motor', motor);
    return weakest;
  }

  static Future<void> reset() async {
    final p = await SharedPreferences.getInstance();
    for (final k in [
      _doneKey,
      _disabilityKey,
      'as_colour',
      'as_memory',
      'as_reading',
      'as_motor',
    ]) {
      await p.remove(k);
    }
  }

  /// Human-readable label for a disability key.
  static String disabilityLabel(String key) {
    switch (key) {
      case 'memory':  return AppTranslations.t('disability_memory');
      case 'reading': return AppTranslations.t('disability_reading');
      case 'motor':   return AppTranslations.t('disability_motor');
      case 'colour':  return AppTranslations.t('disability_colour');
      default:        return AppTranslations.t('disability_general');
    }
  }

  static String disabilityDescription(String key) {
    switch (key) {
      case 'memory':  return AppTranslations.t('disability_memory_desc');
      case 'reading': return AppTranslations.t('disability_reading_desc');
      case 'motor':   return AppTranslations.t('disability_motor_desc');
      case 'colour':  return AppTranslations.t('disability_colour_desc');
      default:        return AppTranslations.t('disability_general_desc');
    }
  }
}
