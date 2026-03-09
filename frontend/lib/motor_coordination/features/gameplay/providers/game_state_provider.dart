import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:frontend/motor_coordination/data/datasources/game_data.dart';
import 'package:frontend/motor_coordination/data/models/game_word.dart';
import 'package:frontend/motor_coordination/data/models/prediction_result.dart';

part 'game_state_provider.g.dart';

/// Game phase enum to track current screen state
enum GamePhase {
  /// Showing the full word with animal image
  showingWord,

  /// Child is drawing on canvas
  drawing,

  /// Waiting for API response
  checking,

  /// Showing result dialog (correct/flipped/incorrect)
  result,

  /// All rounds completed
  completed,
}

/// State class holding all game state
class GameState {
  final int currentWordIndex;
  final int currentBlankIndex;
  final GamePhase phase;
  final PredictionResult? lastResult;
  final List<PredictionResult> currentRoundResults;
  final bool allBlanksCorrect;

  const GameState({
    this.currentWordIndex = 0,
    this.currentBlankIndex = 0,
    this.phase = GamePhase.showingWord,
    this.lastResult,
    this.currentRoundResults = const [],
    this.allBlanksCorrect = false,
  });

  GameWord get currentWord => GameData.words[currentWordIndex];

  String get currentExpectedLetter =>
      currentWord.word[currentWord.blankIndices[currentBlankIndex]];

  bool get isLastWord => currentWordIndex >= GameData.totalWords - 1;

  bool get isLastBlank => currentBlankIndex >= currentWord.blankCount - 1;

  /// Get display word with blanks filled up to current progress
  String get displayWord {
    final chars = currentWord.word.split('');
    for (int i = 0; i < currentWord.blankIndices.length; i++) {
      if (i >= currentBlankIndex) {
        // If we're in result phase and current blank was just checked, show it
        if (i == currentBlankIndex &&
            phase == GamePhase.result &&
            lastResult != null &&
            lastResult!.isCorrect) {
          continue; // Keep original letter
        }
        chars[currentWord.blankIndices[i]] = '_';
      }
    }
    return chars.join('');
  }

  GameState copyWith({
    int? currentWordIndex,
    int? currentBlankIndex,
    GamePhase? phase,
    PredictionResult? lastResult,
    List<PredictionResult>? currentRoundResults,
    bool? allBlanksCorrect,
  }) {
    return GameState(
      currentWordIndex: currentWordIndex ?? this.currentWordIndex,
      currentBlankIndex: currentBlankIndex ?? this.currentBlankIndex,
      phase: phase ?? this.phase,
      lastResult: lastResult ?? this.lastResult,
      currentRoundResults: currentRoundResults ?? this.currentRoundResults,
      allBlanksCorrect: allBlanksCorrect ?? this.allBlanksCorrect,
    );
  }
}

@riverpod
class GameStateNotifier extends _$GameStateNotifier {
  @override
  GameState build() {
    return const GameState();
  }

  /// Move from word preview to drawing phase
  void startDrawing() {
    state = state.copyWith(phase: GamePhase.drawing);
  }

  /// Set checking phase while waiting for API
  void setChecking() {
    state = state.copyWith(phase: GamePhase.checking);
  }

  /// Process the prediction results for the current round
  void processResults(List<PredictionResult> results) {
    final allCorrect = results.every((result) => result.isCorrect);
    final primaryResult = results.firstWhere(
      (result) => !result.isCorrect,
      orElse: () => results.first,
    );

    state = state.copyWith(
      phase: GamePhase.result,
      lastResult: primaryResult,
      currentRoundResults: results,
      allBlanksCorrect: allCorrect,
    );
  }

  /// Move to the next word
  void nextWord() {
    if (state.isLastWord) {
      state = state.copyWith(phase: GamePhase.completed);
    } else {
      state = state.copyWith(
        currentWordIndex: state.currentWordIndex + 1,
        currentBlankIndex: 0,
        phase: GamePhase.showingWord,
        lastResult: null,
        currentRoundResults: [],
        allBlanksCorrect: false,
      );
    }
  }

  /// Retry current word from the first blank
  void retry() {
    state = state.copyWith(
      currentBlankIndex: 0,
      phase: GamePhase.drawing,
      lastResult: null,
      currentRoundResults: [],
      allBlanksCorrect: false,
    );
  }

  /// Reset the entire game
  void resetGame() {
    state = const GameState();
  }
}
