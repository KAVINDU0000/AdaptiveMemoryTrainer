import 'dart:io';
import 'package:dio/dio.dart';
import 'package:http/http.dart' as http;

class ApiService {
  // Change this to your backend URL
  static const String baseUrl = 'http://10.255.213.127:8000';
  // For Android emulator, use: 'http://10.0.2.2:8000'
  
  final Dio _dio = Dio(
    BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 30),
    ),
  );

  // Reading Fluency Game
  Future<Map<String, dynamic>> checkFluency({
    required File audioFile,
    required String expectedText,
    String language = 'en',
  }) async {
    try {
      FormData formData = FormData.fromMap({
        'audio': await MultipartFile.fromFile(
          audioFile.path,
          filename: 'audio.wav',
        ),
        'expected_text': expectedText,
        'language': language,
      });

      final response = await _dio.post(
        '/api/fluency/check',
        data: formData,
      );

      return response.data;
    } catch (e) {
      throw Exception('Fluency check failed: $e');
    }
  }

  // Pronunciation Game
  Future<Map<String, dynamic>> checkPronunciation({
    required File audioFile,
    required String word,
    String language = 'en',
  }) async {
    try {
      FormData formData = FormData.fromMap({
        'audio': await MultipartFile.fromFile(
          audioFile.path,
          filename: 'audio.wav',
        ),
        'word': word,
        'language': language,
      });

      final response = await _dio.post(
        '/api/pronunciation/check',
        data: formData,
      );

      return response.data;
    } catch (e) {
      throw Exception('Pronunciation check failed: $e');
    }
  }

  // Vocabulary Game - Get Question
  Future<Map<String, dynamic>> getVocabularyQuestion({
    required int level,
    required String sessionId,
    String language = 'en',
  }) async {
    try {
      final response = await _dio.get(
        '/api/vocabulary/question',
        queryParameters: {
          'level': level,
          'session_id': sessionId,
          'language': language,
        },
      );

      return response.data;
    } catch (e) {
      throw Exception('Failed to get vocabulary question: $e');
    }
  }

  // Vocabulary Game - Clear session tracking when leaving a level
  Future<void> clearVocabularySession(String sessionId) async {
    try {
      await _dio.delete('/api/vocabulary/session/$sessionId');
    } catch (_) {
      // best-effort
    }
  }

  // Vocabulary Game - Check Answer
  Future<Map<String, dynamic>> checkVocabularyAnswer({
    required String questionId,
    required String answer,
  }) async {
    try {
      final response = await _dio.post(
        '/api/vocabulary/check',
        data: {
          'question_id': questionId,
          'answer': answer,
        },
      );

      return response.data;
    } catch (e) {
      throw Exception('Answer check failed: $e');
    }
  }

  // ── Score / Leaderboard / Dashboard ────────────────────────────────────────

  Future<void> saveScore({
    required String playerName,
    required String gameType,
    required int level,
    required double score,
  }) async {
    try {
      await _dio.post('/api/scores/save', data: {
        'player_name': playerName,
        'game_type': gameType,
        'level': level,
        'score': score,
      });
    } catch (_) {
      // fail silently – score saving is best-effort
    }
  }

  Future<List<Map<String, dynamic>>> getLeaderboard(String gameType,
      {int limit = 10}) async {
    try {
      final response = await _dio.get(
        '/api/leaderboard/$gameType',
        queryParameters: {'limit': limit},
      );
      return List<Map<String, dynamic>>.from(response.data);
    } catch (e) {
      return [];
    }
  }

  Future<Map<String, dynamic>> getDashboard(String playerName) async {
    try {
      final response = await _dio.get(
        '/api/dashboard',
        queryParameters: {'player_name': playerName},
      );
      return Map<String, dynamic>.from(response.data);
    } catch (e) {
      return {};
    }
  }

  // Health check
  Future<bool> checkConnection() async {
    try {
      final response = await http
          .get(Uri.parse('$baseUrl/health'))
          .timeout(const Duration(seconds: 3));
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }
}
