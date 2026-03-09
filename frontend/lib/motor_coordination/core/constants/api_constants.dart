class ApiConstants {
  ApiConstants._();

  static const String baseUrl = 'http://10.255.213.127:5000';
  static const String predictEndpoint = '/predict';

  static String get predictUrl => '$baseUrl$predictEndpoint';

  /// Confidence threshold (0-100) for accepting a letter as correct
  static const double acceptanceThreshold = 75.0;
}
