import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';

import 'package:frontend/motor_coordination/core/constants/app_colors.dart';
import 'package:frontend/motor_coordination/core/constants/app_text_styles.dart';
import 'package:frontend/motor_coordination/data/repositories/prediction_repository.dart';
import 'package:frontend/motor_coordination/features/gameplay/providers/canvas_provider.dart';
import 'package:frontend/motor_coordination/features/gameplay/providers/game_state_provider.dart';
import 'package:frontend/motor_coordination/features/gameplay/widgets/animal_image.dart';
import 'package:frontend/motor_coordination/features/gameplay/widgets/drawing_canvas.dart';
import 'package:frontend/motor_coordination/features/gameplay/widgets/game_buttons.dart';
import 'package:frontend/motor_coordination/features/gameplay/widgets/result_dialog.dart';
import 'package:frontend/motor_coordination/features/gameplay/widgets/word_display.dart';
import 'package:frontend/motor_coordination/services/motor_progress_service.dart';
import '../../../dyslexia_app/services/app_translations.dart';

class GameplayScreen extends ConsumerStatefulWidget {
  const GameplayScreen({super.key});

  @override
  ConsumerState<GameplayScreen> createState() => _GameplayScreenState();
}

class _GameplayScreenState extends ConsumerState<GameplayScreen> {
  final List<GlobalKey> _canvasKeys = List.generate(2, (_) => GlobalKey());
  bool _isSubmitting = false;

  // ── Session tracking ─────────────────────────────────────────────────────
  int _sessionAttempts = 0;
  int _sessionCorrect  = 0;
  bool _sessionSaved   = false;

  @override
  Widget build(BuildContext context) {
    final gameState = ref.watch(gameStateNotifierProvider);

    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: gameState.phase == GamePhase.drawing ||
                    gameState.phase == GamePhase.checking
                ? [
                    AppColors.creamBackground,
                    AppColors.backgroundLight,
                  ]
                : [
                    AppColors.backgroundLight,
                    AppColors.backgroundMint,
                  ],
          ),
        ),
        child: Stack(
          children: [
            // Background blobs
            Positioned(
              top: -50.h,
              right: -30.w,
                child: _BlobShape(
                  size: 180.r,
                  color: AppColors.backgroundAccent.withAlpha((0.35 * 255).round()),
                ),
            ),
            Positioned(
              bottom: -40.h,
              left: -40.w,
                child: _BlobShape(
                  size: 160.r,
                  color: AppColors.backgroundAccent.withAlpha((0.25 * 255).round()),
                ),
            ),
            // Main content
            SafeArea(
              child: _buildContent(gameState),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent(GameState gameState) {
    switch (gameState.phase) {
      case GamePhase.showingWord:
        return _buildWordPreview(gameState);
      case GamePhase.drawing:
      case GamePhase.checking:
        return _buildDrawingPhase(gameState);
      case GamePhase.result:
        // Show result dialog on next frame
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _showResultDialog(gameState);
        });
        return _buildDrawingPhase(gameState);
      case GamePhase.completed:
        return _buildCompleted();
    }
  }

  /// Phase 1: Show the full word with animal image
  Widget _buildWordPreview(GameState gameState) {
    final word = gameState.currentWord;

    return Column(
      children: [
        const Spacer(flex: 2),
        AnimalImage(
          imagePlaceholder: word.imagePlaceholder,
          size: 160,
        ),
        SizedBox(height: 40.h),
        WordDisplay(
          word: word.word,
          showBlanks: false,
        ),
        const Spacer(flex: 3),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 80.w),
          child: GameButton(
            label: AppTranslations.t('motor_next'),
            width: double.infinity,
            onPressed: () {
              ref.read(gameStateNotifierProvider.notifier).startDrawing();
            },
          ),
        ),
        SizedBox(height: 40.h),
      ],
    );
  }

  /// Phase 2: Drawing canvas with word showing blanks
  Widget _buildDrawingPhase(GameState gameState) {
    final word = gameState.currentWord;

    return Column(
      children: [
        SizedBox(height: 16.h),
        AnimalImage(
          imagePlaceholder: word.imagePlaceholder,
          size: 100,
        ),
        SizedBox(height: 20.h),
        WordDisplay(
          word: word.word,
          showBlanks: true,
          blankIndices: word.blankIndices,
          filledUpToBlankIndex: -1,
        ),
        SizedBox(height: 24.h),
        _buildCanvasSection(word.blankCount),
        const Spacer(),
        // Loading indicator when checking
        if (_isSubmitting)
          Padding(
            padding: EdgeInsets.only(bottom: 12.h),
            child: SizedBox(
              width: 32.r,
              height: 32.r,
              child: const CircularProgressIndicator(
                strokeWidth: 3,
                color: AppColors.buttonYellow,
              ),
            ),
          ),
        // Buttons
        GameButtonRow(
          onTryAgain: _isSubmitting
              ? null
              : () {
                  _clearActiveCanvases(word.blankCount);
                },
          onNext: _isSubmitting ? null : _submitDrawing,
        ),
        SizedBox(height: 32.h),
      ],
    );
  }

  /// Phase: Game completed — save stats once then show summary screen
  Widget _buildCompleted() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_sessionSaved && _sessionAttempts > 0) {
        _sessionSaved = true;
        MotorProgressService.saveSession(
          totalCorrect:  _sessionCorrect,
          totalAttempts: _sessionAttempts,
        );
      }
    });

    final accuracy = _sessionAttempts > 0
        ? (_sessionCorrect / _sessionAttempts * 100).toStringAsFixed(0)
        : '0';

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(String.fromCharCodes([0x1F43C]), style: TextStyle(fontSize: 80.sp)),
          SizedBox(height: 24.h),
          Text(String.fromCharCodes([0x2B50]), style: TextStyle(fontSize: 60.sp)),
          SizedBox(height: 24.h),
          Text(
            AppTranslations.t('motor_amazing_job'),
            style: AppTextStyles.heading,
          ),
          SizedBox(height: 12.h),
          Text(
            AppTranslations.t('motor_completed_all'),
            style: AppTextStyles.subHeading,
          ),
          SizedBox(height: 8.h),
          Text(
            'Accuracy: $accuracy%  ($_sessionCorrect / $_sessionAttempts letters)',
            style: AppTextStyles.subHeading.copyWith(fontSize: 14.sp),
          ),
          SizedBox(height: 48.h),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 60.w),
            child: GameButton(
              label: AppTranslations.t('motor_play_again'),
              width: double.infinity,
              onPressed: () {
                _sessionAttempts = 0;
                _sessionCorrect  = 0;
                _sessionSaved    = false;
                ref.read(gameStateNotifierProvider.notifier).resetGame();
              },
            ),
          ),
          SizedBox(height: 16.h),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 60.w),
            child: GameButton(
              label: AppTranslations.t('motor_home'),
              width: double.infinity,
              color: AppColors.backgroundMint,
              onPressed: () {
                _sessionAttempts = 0;
                _sessionCorrect  = 0;
                _sessionSaved    = false;
                ref.read(gameStateNotifierProvider.notifier).resetGame();
                context.go('/');
              },
            ),
          ),
        ],
      ),
    );
  }

  /// Submit the canvas drawing to the backend
  Future<void> _submitDrawing() async {
    final canvasNotifier = ref.read(canvasNotifierProvider.notifier);
    final canvasState = ref.read(canvasNotifierProvider);
    final gameState = ref.read(gameStateNotifierProvider);
    final canvasIds = _activeCanvasIds(gameState.currentWord.blankCount);

    final hasEmptyCanvas = canvasIds.any(canvasState.isCanvasEmpty);
    if (hasEmptyCanvas) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            canvasIds.length == 1
                ? AppTranslations.t('motor_draw_first')
                : AppTranslations.t('motor_draw_both'),
            style: TextStyle(fontSize: 16.sp),
          ),
          backgroundColor: AppColors.warningOrange,
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    ref.read(gameStateNotifierProvider.notifier).setChecking();

    try {
      final repository = ref.read(predictionRepositoryProvider);
      final results = await Future.wait(
        List.generate(canvasIds.length, (index) async {
          final canvasId = canvasIds[index];
          final renderBox = _canvasKeys[canvasId]
              .currentContext
              ?.findRenderObject() as RenderBox?;
          final canvasSize = renderBox?.size ??
              (canvasIds.length == 1 ? Size(280.w, 250.h) : Size(132.w, 180.h));
          final imageBytes = await canvasNotifier.exportToImage(
            canvasId: canvasId,
            canvasSize: canvasSize,
          );
          final expectedLetter = gameState
              .currentWord.word[gameState.currentWord.blankIndices[index]];

          return repository.predict(
            imageBytes: imageBytes,
            expectedLetter: expectedLetter,
          );
        }),
      );

      // ── Track letter stats for this submission ──────────────────────────
      _sessionAttempts += results.length;
      _sessionCorrect  += results.where((r) => r.isCorrect).length;

      ref.read(gameStateNotifierProvider.notifier).processResults(results);
      _clearActiveCanvases(canvasIds.length);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppTranslations.t('motor_connection_error'),
              style: TextStyle(fontSize: 14.sp),
            ),
            backgroundColor: AppColors.errorRed,
          ),
        );
        // Go back to drawing phase
        ref.read(gameStateNotifierProvider.notifier).retry();
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  bool _dialogShowing = false;

  /// Show the result dialog
  void _showResultDialog(GameState gameState) {
    if (_dialogShowing) return;
    final currentPhase = ref.read(gameStateNotifierProvider).phase;
    if (currentPhase != GamePhase.result) return;
    if (gameState.currentRoundResults.isEmpty) return;

    _dialogShowing = true;

    ResultDialog.show(
      context: context,
      results: gameState.currentRoundResults,
      allBlanksCorrect: gameState.allBlanksCorrect,
      isLastWord: gameState.isLastWord,
      onTryAgain: () {
        _dialogShowing = false;
        _clearActiveCanvases(gameState.currentWord.blankCount);
        ref.read(gameStateNotifierProvider.notifier).retry();
      },
      onNext: () {
        _dialogShowing = false;
        _clearActiveCanvases(gameState.currentWord.blankCount);
        ref.read(gameStateNotifierProvider.notifier).nextWord();
      },
    );
  }

  Widget _buildCanvasSection(int canvasCount) {
    if (canvasCount == 1) {
      return DrawingCanvas(
        canvasKey: _canvasKeys.first,
        canvasId: 0,
        width: 280.w,
        height: 250.h,
      );
    }

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 20.w),
      child: Row(
        children: List.generate(canvasCount, (index) {
          return Expanded(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 6.w),
              child: Column(
                children: [
                  Text(
                    '${AppTranslations.t('motor_blank')} ${index + 1}',
                    style: AppTextStyles.subHeading.copyWith(
                      fontSize: 16.sp,
                      color: AppColors.textBlack,
                    ),
                  ),
                  SizedBox(height: 10.h),
                  DrawingCanvas(
                    canvasKey: _canvasKeys[index],
                    canvasId: index,
                    width: double.infinity,
                    height: 180.h,
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }

  List<int> _activeCanvasIds(int canvasCount) =>
      List.generate(canvasCount, (index) => index);

  void _clearActiveCanvases(int canvasCount) {
    final canvasNotifier = ref.read(canvasNotifierProvider.notifier);
    for (final canvasId in _activeCanvasIds(canvasCount)) {
      canvasNotifier.clear(canvasId);
    }
  }
}

/// Decorative blob shape
class _BlobShape extends StatelessWidget {
  final double size;
  final Color color;

  const _BlobShape({required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(size * 0.6),
          topRight: Radius.circular(size * 0.4),
          bottomLeft: Radius.circular(size * 0.4),
          bottomRight: Radius.circular(size * 0.7),
        ),
      ),
    );
  }
}
