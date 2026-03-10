class ApiConstants {
  ApiConstants._();

  static const String baseUrl = 'http://10.15.137.248:5001';
  static const String predictEndpoint = '/predict';

  static String get predictUrl => '$baseUrl$predictEndpoint';

  /// Confidence threshold (0-100) for accepting a letter as correct
  static const double acceptanceThreshold = 75.0;
}
