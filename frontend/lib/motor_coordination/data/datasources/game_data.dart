import 'package:frontend/motor_coordination/data/models/game_word.dart';

/// Hardcoded game data: 4 game rounds.
/// - 2 three-letter words with 1 blank each
/// - 2 six-letter words with 2 blanks each
class GameData {
  GameData._();

  static const List<GameWord> words = [
    // 3-letter words: 1 blank
    GameWord(
      word: 'CAT',
      blankIndices: [1], // C_T → write A
      imagePlaceholder: '🐱',
      displayName: 'Cat',
    ),
    GameWord(
      word: 'DOG',
      blankIndices: [1], // D_G → write O
      imagePlaceholder: '🐶',
      displayName: 'Dog',
    ),
    // 6-letter words: 2 blanks
    GameWord(
      word: 'PARROT',
      blankIndices: [2, 3], // PA__OT → write R, R
      imagePlaceholder: '🦜',
      displayName: 'Parrot',
    ),
    GameWord(
      word: 'RABBIT',
      blankIndices: [2, 3], // RA__IT → write B, B
      imagePlaceholder: '🐰',
      displayName: 'Rabbit',
    ),
  ];

  static int get totalWords => words.length;
}
