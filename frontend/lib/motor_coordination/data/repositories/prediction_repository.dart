import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:frontend/motor_coordination/core/constants/api_constants.dart';
import 'package:frontend/motor_coordination/data/models/prediction_result.dart';

part 'prediction_repository.g.dart';

@riverpod
PredictionRepository predictionRepository(Ref ref) {
  return PredictionRepository();
}

class PredictionRepository {
  /// Sends a letter drawing to the backend for prediction.
  ///
  /// [imageBytes] - PNG-encoded image of the drawn letter (224x224)
  /// [expectedLetter] - The letter the child was asked to write
  ///
  /// Returns a [PredictionResult] with the backend's analysis.
  Future<PredictionResult> predict({
    required Uint8List imageBytes,
    required String expectedLetter,
  }) async {
    final uri = Uri.parse(ApiConstants.predictUrl);

    final request = http.MultipartRequest('POST', uri)
      ..fields['expected_letter'] = expectedLetter
      ..files.add(
        http.MultipartFile.fromBytes(
          'image',
          imageBytes,
          filename: 'drawing.png',
          // Must set content-type explicitly — fromBytes defaults to
          // application/octet-stream which the backend rejects.
          contentType: MediaType('image', 'png'),
        ),
      );

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);

    if (response.statusCode == 200) {
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      return PredictionResult.fromJson(json);
    } else {
      throw Exception(
        'Prediction failed with status ${response.statusCode}: ${response.body}',
      );
    }
  }
}
