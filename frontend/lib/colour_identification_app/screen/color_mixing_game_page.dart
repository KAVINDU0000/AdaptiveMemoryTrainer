import 'dart:async';
import 'dart:math';
import 'dart:io' show Platform;
import 'dart:ui';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import '../services/emotion_service.dart';
import '../../dyslexia_app/services/app_translations.dart';
import '../../dyslexia_app/services/language_notifier.dart';

enum GameState { intro, playing, paused, finished }

// ── Data models ───────────────────────────────────────────────────────────────

class _PaintOption {
  final String name;
  final Color color;
  const _PaintOption(this.name, this.color);
}

class _MixChallenge {
  final String resultName;
  final Color resultColor;
  final List<String> ingredients; // names the player must pick
  const _MixChallenge(this.resultName, this.resultColor, this.ingredients);
}

// ── Paint palette (all possible tappable blobs) ───────────────────────────────

const List<_PaintOption> _allPaints = [
  _PaintOption('RED', Color(0xFFEF5350)),
  _PaintOption('BLUE', Color(0xFF1E88E5)),
  _PaintOption('YELLOW', Color(0xFFFDD835)),
  _PaintOption('WHITE', Color(0xFFF5F5F5)),
  _PaintOption('BLACK', Color(0xFF424242)),
  _PaintOption('GREEN', Color(0xFF43A047)),
  _PaintOption('ORANGE', Color(0xFFFB8C00)),
  _PaintOption('PURPLE', Color(0xFF8E24AA)),
  _PaintOption('PINK', Color(0xFFEC407A)),
];

// ── Challenge pools by difficulty ────────────────────────────────────────────

const List<_MixChallenge> _easyMixes = [
  _MixChallenge('PURPLE', Color(0xFF8E24AA), ['RED', 'BLUE']),
  _MixChallenge('ORANGE', Color(0xFFFB8C00), ['RED', 'YELLOW']),
  _MixChallenge('GREEN', Color(0xFF43A047), ['BLUE', 'YELLOW']),
  _MixChallenge('PINK', Color(0xFFEC407A), ['RED', 'WHITE']),
];

const List<_MixChallenge> _mediumMixes = [
  _MixChallenge('GREY', Color(0xFF9E9E9E), ['WHITE', 'BLACK']),
  _MixChallenge('SKY BLUE', Color(0xFF80DEEA), ['BLUE', 'WHITE']),
  _MixChallenge('LIME', Color(0xFFCDDC39), ['GREEN', 'YELLOW']),
  _MixChallenge('MAROON', Color(0xFF8B0000), ['RED', 'BLACK']),
  _MixChallenge('TEAL', Color(0xFF009688), ['BLUE', 'GREEN']),
];

const List<_MixChallenge> _hardMixes = [
  _MixChallenge('NAVY', Color(0xFF1A237E), ['BLUE', 'BLACK']),
  _MixChallenge('CORAL', Color(0xFFFF7043), ['RED', 'ORANGE']),
  _MixChallenge('MAGENTA', Color(0xFFE040FB), ['RED', 'PURPLE']),
  _MixChallenge('OLIVE', Color(0xFF827717), ['GREEN', 'BLACK']),
];

List<_MixChallenge> _poolFor(int difficulty) {
  if (difficulty <= 2) return _easyMixes;
  if (difficulty <= 4) return [..._easyMixes, ..._mediumMixes];
  return [..._easyMixes, ..._mediumMixes, ..._hardMixes];
}

int _optionCount(int difficulty) {
  // 4 options at low difficulty, 6 at high — always even for clean 2-col grid
  return difficulty <= 2 ? 4 : 6;
}

// ── Page widget ───────────────────────────────────────────────────────────────

class ColorMixingGamePage extends StatefulWidget {
  final int startLevel;
  final int startDifficulty;

  const ColorMixingGamePage({
    super.key,
    this.startLevel = 0,
    this.startDifficulty = 1,
  });

  @override
  State<ColorMixingGamePage> createState() => _ColorMixingGamePageState();
}

class _ColorMixingGamePageState extends State<ColorMixingGamePage>
    with SingleTickerProviderStateMixin {
  // ── State ────────────────────────────────────────────────────────────────────
  GameState gameState = GameState.intro;
  final Random _random = Random();
  final EmotionService _emotionService = EmotionService();

  late int currentDifficulty;
  int correctMixes = 0;
  int totalAttempts = 0;
  int mistakesInRow = 0;

  // ── Round ─────────────────────────────────────────────────────────────────────
  late _MixChallenge _challenge;
  final Set<String> _selected = {};
  List<_PaintOption> _options = [];
  bool _showSuccess = false;
  bool _showError = false;

  // ── Emotion ───────────────────────────────────────────────────────────────────
  String currentEmotion = 'neutral';
  final List<String> _emotionHistory = [];

  // ── Camera ────────────────────────────────────────────────────────────────────
  CameraController? _cameraController;
  Timer? _emotionTimer;
  bool _emotionBusy = false;

  // ── Timers ────────────────────────────────────────────────────────────────────
  Timer? _gameTimer;

  // ── Animation ─────────────────────────────────────────────────────────────────
  late AnimationController _emotionAnim;

  // ── Lifecycle ─────────────────────────────────────────────────────────────────
  @override
  void initState() {
    super.initState();
    LanguageNotifier.instance.addListener(_onLangChanged);
    currentDifficulty = widget.startDifficulty;
    _emotionAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _initCamera();
  }

  void _onLangChanged() { if (mounted) setState(() {}); }

  Future<void> _initCamera() async {
    if (kIsWeb || !(Platform.isAndroid || Platform.isIOS)) { return; }
    await _emotionService.loadModel();
    final cameras = await availableCameras();
    final front = cameras.firstWhere(
      (c) => c.lensDirection == CameraLensDirection.front,
      orElse: () => cameras.first,
    );
    _cameraController =
        CameraController(front, ResolutionPreset.low, enableAudio: false);
    await _cameraController!.initialize();
    if (mounted) setState(() {});
  }

  // ── Game flow ─────────────────────────────────────────────────────────────────
  void _startGame() {
    correctMixes = 0;
    totalAttempts = 0;
    mistakesInRow = 0;
    currentDifficulty = widget.startDifficulty;
    _emotionHistory.clear();
    _selected.clear();
    _showSuccess = false;
    _showError = false;
    _nextRound();
    gameState = GameState.playing;
    // Safety timer — ends game if child stops interacting
    _gameTimer = Timer(const Duration(seconds: 90), _endGame);
    _emotionTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => _detectEmotion(),
    );
    setState(() {});
  }

  void _pauseGame() {
    _gameTimer?.cancel();
    _emotionTimer?.cancel();
    gameState = GameState.paused;
    setState(() {});
  }

  void _resumeGame() {
    gameState = GameState.playing;
    _gameTimer = Timer(const Duration(seconds: 90), _endGame);
    _emotionTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => _detectEmotion(),
    );
    setState(() {});
  }

  void _endGame() {
    _gameTimer?.cancel();
    _emotionTimer?.cancel();
    gameState = GameState.finished;
    setState(() {});
  }

  // ── Emotion ───────────────────────────────────────────────────────────────────
  void _storeEmotion(String e) {
    _emotionHistory.add(e);
    if (_emotionHistory.length > 3) _emotionHistory.removeAt(0);
  }

  String _getDominantEmotion() {
    if (_emotionHistory.isEmpty) return 'neutral';
    final count = <String, int>{};
      for (final e in _emotionHistory) { count[e] = (count[e] ?? 0) + 1; }
    return count.entries.reduce((a, b) => a.value >= b.value ? a : b).key;
  }

  Future<void> _detectEmotion() async {
    if (_cameraController == null ||
        !_cameraController!.value.isInitialized ||
        _emotionBusy ||
        gameState != GameState.playing) { return; }
    _emotionBusy = true;
    final file = await _cameraController!.takePicture();
    final bytes = await file.readAsBytes();
    final emotion = await _emotionService.predictFromBytes(bytes);
    _storeEmotion(emotion);
    currentEmotion = _getDominantEmotion();
    _emotionAnim.forward(from: 0);
    _updateDifficulty();
    setState(() {});
    _emotionBusy = false;
  }

  void _updateDifficulty() {
    final acc = totalAttempts == 0 ? 0.0 : correctMixes / totalAttempts;
    final sad = _emotionHistory.where((e) => e == 'sad' || e == 'angry').length;
    final happy = _emotionHistory.where((e) => e == 'happy').length;

    if ((sad >= 2 && acc < 0.6) || mistakesInRow >= 3) {
      if (currentDifficulty > 1) currentDifficulty--;
    } else if (happy >= 2 && acc > 0.8) {
      if (currentDifficulty < 5) currentDifficulty++;
    }
  }

  // ── Game logic ────────────────────────────────────────────────────────────────
  void _nextRound() {
    final pool = _poolFor(currentDifficulty);
    _challenge = pool[_random.nextInt(pool.length)];

    final count = _optionCount(currentDifficulty);
    final correct = Set<String>.from(_challenge.ingredients);

    // Exclude result colour from distractors to avoid confusion
    final distractors = _allPaints
        .where((p) => !correct.contains(p.name) && p.name != _challenge.resultName)
        .toList()
      ..shuffle(_random);

    _options = [
      ..._allPaints.where((p) => correct.contains(p.name)),
      ...distractors.take(count - correct.length),
    ]..shuffle(_random);
  }

  void _onPaintTapped(_PaintOption paint) {
    if (_showSuccess || _showError) return;
    setState(() {
      if (_selected.contains(paint.name)) {
        _selected.remove(paint.name);
      } else if (_selected.length < _challenge.ingredients.length) {
        _selected.add(paint.name);
        if (_selected.length == _challenge.ingredients.length) {
          _checkAnswer();
        }
      }
    });
  }

  void _checkAnswer() {
    totalAttempts++;
    final isCorrect = _selected.length == _challenge.ingredients.length &&
        _challenge.ingredients.every(_selected.contains);

    if (isCorrect) {
      correctMixes++;
      mistakesInRow = 0;
      _showSuccess = true;
      Future.delayed(const Duration(milliseconds: 1200), () {
        if (!mounted) return;
        if (totalAttempts >= 10) {
          _endGame();
          return;
        }
        setState(() {
          _showSuccess = false;
          _selected.clear();
          _nextRound();
        });
      });
    } else {
      mistakesInRow++;
      _showError = true;
      Future.delayed(const Duration(milliseconds: 700), () {
        if (!mounted) return;
        if (totalAttempts >= 10) {
          _endGame();
          return;
        }
        setState(() {
          _showError = false;
          _selected.clear();
        });
      });
    }
  }

  int _starCount() {
    final acc = totalAttempts == 0 ? 0.0 : correctMixes / totalAttempts;
    return acc > 0.8 ? 3 : acc > 0.5 ? 2 : 1;
  }

  // ── Build ─────────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    switch (gameState) {
      case GameState.intro:
        return _introScreen();
      case GameState.playing:
        return _gameScreen();
      case GameState.paused:
        return _pauseScreen();
      case GameState.finished:
        return _endScreen();
    }
  }

  // ── Intro ─────────────────────────────────────────────────────────────────────
  Widget _introScreen() {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF2D1A0A), Color(0xFF1A0F05), Color(0xFF0F0800)],
          ),
        ),
        child: SafeArea(
          child: Stack(
            children: [
              SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(24, 72, 24, 32),
                child: Column(
                  children: [
                    // Emoji in gradient circle
                    Container(
                      width: 110,
                      height: 110,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const LinearGradient(
                          colors: [Color(0xFFF97316), Color(0xFFC2410C)],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFF97316).withValues(alpha: 0.45),
                            blurRadius: 30,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: const Center(child: Text('🎨', style: TextStyle(fontSize: 52))),
                    ),
                    const SizedBox(height: 20),
                    // Glassmorphism title card
                    ClipRRect(
                      borderRadius: BorderRadius.circular(28),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 22),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.10),
                            borderRadius: BorderRadius.circular(28),
                            border: Border.all(color: Colors.white.withValues(alpha: 0.18), width: 1.5),
                          ),
                          child: Column(
                            children: [
                              Text(
                                AppTranslations.t('colour_mixing_title'),
                                style: const TextStyle(fontSize: 36, fontWeight: FontWeight.bold, color: Colors.white, letterSpacing: 0.5),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                AppTranslations.t('colour_mixing_tap'),
                                style: TextStyle(fontSize: 16, color: Colors.white.withValues(alpha: 0.70), fontWeight: FontWeight.w500),
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    // Mascot speech bubble
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            const Color(0xFFF97316).withValues(alpha: 0.18),
                            Colors.white.withValues(alpha: 0.06),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: const Color(0xFFF97316).withValues(alpha: 0.45), width: 1.5),
                      ),
                      child: Row(
                        children: [
                          const Text('🐻👋', style: TextStyle(fontSize: 28)),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              AppTranslations.t('colour_beary_mix'),
                              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.white.withValues(alpha: 0.90)),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    // How to play – glassmorphism
                    ClipRRect(
                      borderRadius: BorderRadius.circular(22),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(color: Colors.white.withValues(alpha: 0.14), width: 1),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(AppTranslations.t('colour_how_to_play'), style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white.withValues(alpha: 0.90))),
                              const SizedBox(height: 14),
                              _introStep(1, const Color(0xFFF97316), AppTranslations.t('colour_mix_step1')),
                              const SizedBox(height: 10),
                              _introStep(2, const Color(0xFFF97316), AppTranslations.t('colour_mix_step2')),
                              const SizedBox(height: 10),
                              _introStep(3, const Color(0xFFF97316), AppTranslations.t('colour_mix_step3')),
                              const SizedBox(height: 10),
                              _introStep(4, const Color(0xFFF97316), AppTranslations.t('colour_step_stars')),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),
                    // Full-width START button
                    SizedBox(
                      width: double.infinity,
                      child: GestureDetector(
                        onTap: _startGame,
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 64),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(colors: [Color(0xFFF97316), Color(0xFFC2410C)]),
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [BoxShadow(color: const Color(0xFFF97316).withValues(alpha: 0.50), blurRadius: 20, offset: const Offset(0, 8))],
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 36),
                              const SizedBox(width: 10),
                              Text(AppTranslations.t('colour_start_mixing'), style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white, letterSpacing: 1)),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(context),
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: Colors.white.withValues(alpha: 0.35), width: 1.5),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                          minimumSize: const Size(double.infinity, 52),
                        ),
                        child: Text('Back', style: TextStyle(fontSize: 16, color: Colors.white.withValues(alpha: 0.75))),
                      ),
                    ),
                  ],
                ),
              ),
              // Circular back button top-left
              Positioned(
                top: 8,
                left: 12,
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(24),
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white.withValues(alpha: 0.30), width: 1.5),
                        color: Colors.white.withValues(alpha: 0.10),
                      ),
                      child: const Icon(Icons.arrow_back_ios_rounded, color: Colors.white, size: 20),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _introStep(int number, Color accent, String text) => Row(
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(shape: BoxShape.circle, color: accent),
            child: Center(child: Text('$number', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.white))),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(text, style: TextStyle(fontSize: 14, color: Colors.white.withValues(alpha: 0.85)))),
        ],
      );


  // ── Game screen ───────────────────────────────────────────────────────────────
  Widget _gameScreen() {
    final progress = totalAttempts / 10.0;
    final needed = _challenge.ingredients.length;
    final isWhiteResult = _challenge.resultColor == const Color(0xFFF5F5F5);

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF2D1A0A), Color(0xFF1A0F05), Color(0xFF0F0800)],
          ),
        ),
        child: SafeArea(
          child: Stack(
            children: [
              Column(
                children: [
                  // Compact dark top bar
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF97316),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              'LVL ${widget.startLevel + 1}',
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
                            ),
                          ),
                          const SizedBox(width: 10),
                          const Icon(Icons.auto_fix_high, color: Color(0xFFF97316), size: 20),
                          const SizedBox(width: 4),
                          Text(
                            '$correctMixes / $totalAttempts',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white),
                          ),
                          const Spacer(),
                          ScaleTransition(
                            scale: Tween(begin: 0.8, end: 1.2).animate(
                              CurvedAnimation(parent: _emotionAnim, curve: Curves.elasticOut),
                            ),
                            child: Text(_emotionEmoji(currentEmotion), style: const TextStyle(fontSize: 24)),
                          ),
                          const SizedBox(width: 8),
                          GestureDetector(
                            onTap: _pauseGame,
                            child: Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.15),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.pause_rounded, color: Colors.white, size: 20),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  // Thin gradient progress bar
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Container(
                      height: 8,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: progress.clamp(0.0, 1.0),
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(colors: [Color(0xFFF97316), Color(0xFFFB923C)]),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Target result with glow
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: _challenge.resultColor.withValues(alpha: isWhiteResult ? 0.40 : 0.55),
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: _challenge.resultColor.withValues(alpha: isWhiteResult ? 0.10 : 0.28),
                          blurRadius: 20,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            color: _challenge.resultColor,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: isWhiteResult ? Colors.white38 : Colors.white.withValues(alpha: 0.30),
                              width: 3,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: _challenge.resultColor.withValues(alpha: isWhiteResult ? 0.20 : 0.50),
                                blurRadius: 16,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 16),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Mix to make:', style: TextStyle(fontSize: 14, color: Colors.white.withValues(alpha: 0.55))),
                            Text(
                              _challenge.resultName,
                              style: TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.bold,
                                color: isWhiteResult ? Colors.white70 : _challenge.resultColor,
                                shadows: isWhiteResult ? null : [Shadow(color: _challenge.resultColor.withValues(alpha: 0.50), blurRadius: 8)],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  // Instruction
                  Text(
                    '🖌️  Pick $needed paints to mix!',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white.withValues(alpha: 0.85)),
                  ),
                  const SizedBox(height: 12),
                  // Paint options
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: GridView.count(
                        crossAxisCount: 2,
                        mainAxisSpacing: 14,
                        crossAxisSpacing: 14,
                        physics: const BouncingScrollPhysics(),
                        children: _options.map((paint) {
                          return _PaintBlob(
                            option: paint,
                            isSelected: _selected.contains(paint.name),
                            onTap: () => _onPaintTapped(paint),
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),

              // Success / Error overlay
              if (_showSuccess || _showError) _feedbackOverlay(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _feedbackOverlay() {
    return Positioned.fill(
      child: IgnorePointer(
        child: Center(
          child: Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 48, vertical: 32),
            decoration: BoxDecoration(
              color: _showSuccess
                  ? Colors.green.withValues(alpha: 0.93)
                  : Colors.red.withValues(alpha: 0.90),
              borderRadius: BorderRadius.circular(40),
              boxShadow: [
                BoxShadow(
                  color: (_showSuccess ? Colors.green : Colors.red)
                      .withValues(alpha: 0.4),
                  blurRadius: 40,
                  spreadRadius: 8,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _showSuccess ? '✨' : '❌',
                  style: const TextStyle(fontSize: 60),
                ),
                const SizedBox(height: 8),
                Text(
                  _showSuccess ? 'CORRECT!' : 'Try Again!',
                  style: const TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Pause screen ──────────────────────────────────────────────────────────────
  Widget _pauseScreen() => Scaffold(
        body: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Colors.orange.shade300, Colors.deepOrange.shade300],
            ),
          ),
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text('⏸️', style: TextStyle(fontSize: 80)),
                const SizedBox(height: 20),
                Text(
                  AppTranslations.t('colour_game_paused'),
                  style: const TextStyle(
                    fontSize: 40,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 60),
                GestureDetector(
                  onTap: _resumeGame,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 50, vertical: 24),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.green.shade400,
                          Colors.teal.shade400
                        ],
                      ),
                      borderRadius: BorderRadius.circular(40),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.green.withValues(alpha: 0.5),
                          blurRadius: 20,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.play_arrow_rounded,
                            color: Colors.white, size: 40),
                        const SizedBox(width: 12),
                        Text(
                          AppTranslations.t('colour_resume'),
                          style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );

  // ── End screen ────────────────────────────────────────────────────────────────
  Widget _endScreen() {
    final stars = _starCount();
    final acc = totalAttempts == 0 ? 0.0 : correctMixes / totalAttempts;
    final msg = acc > 0.8 ? AppTranslations.t('colour_master_mixer') : acc > 0.5 ? AppTranslations.t('colour_nice_mix') : AppTranslations.t('colour_keep_mixing');
    final pct = (acc * 100).toStringAsFixed(0);

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF2D1A0A), Color(0xFF1A0F05), Color(0xFF0F0800)],
          ),
        ),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text('🐻🥳', style: TextStyle(fontSize: 56)),
                const SizedBox(height: 12),
                Text(msg,
                    style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.white),
                    textAlign: TextAlign.center),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(3, (i) => Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Icon(
                      i < stars ? Icons.star_rounded : Icons.star_outline_rounded,
                      color: i < stars ? Colors.amber : Colors.white24,
                      size: 52,
                    ),
                  )),
                ),
                const SizedBox(height: 24),
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
                  ),
                  child: Row(
                    children: [
                      Expanded(child: _statCell('$pct%', AppTranslations.t('colour_accuracy'), const Color(0xFFF97316))),
                      Container(width: 1, height: 48, color: Colors.white12),
                      Expanded(child: _statCell('$correctMixes', AppTranslations.t('colour_correct'), Colors.greenAccent)),
                      Container(width: 1, height: 48, color: Colors.white12),
                      Expanded(child: _statCell('$totalAttempts', AppTranslations.t('colour_total'), Colors.white54)),
                    ],
                  ),
                ),
                const SizedBox(height: 36),
                SizedBox(
                  width: double.infinity,
                  child: GestureDetector(
                    onTap: _startGame,
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 56),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(colors: [Color(0xFFF97316), Color(0xFFC2410C)]),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [BoxShadow(color: const Color(0xFFF97316).withValues(alpha: 0.40), blurRadius: 16, offset: const Offset(0, 6))],
                      ),
                      child: Center(
                        child: Text('🔄  ${AppTranslations.t('colour_mix_again')}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context, stars),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: Colors.white.withValues(alpha: 0.35), width: 1.5),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      minimumSize: const Size(double.infinity, 56),
                    ),
                    child: Text('🗺️  ${AppTranslations.t('colour_back_to_map')}', style: TextStyle(fontSize: 18, color: Colors.white.withValues(alpha: 0.80))),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _statCell(String value, String label, Color color) => Column(
        children: [
          Text(value, style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: color)),
          const SizedBox(height: 2),
          Text(label, style: TextStyle(fontSize: 12, color: Colors.white.withValues(alpha: 0.55))),
        ],
      );

  // ── Helpers ───────────────────────────────────────────────────────────────────
  String _emotionEmoji(String e) {
    switch (e) {
      case 'happy':
        return '😊';
      case 'sad':
        return '😢';
      case 'angry':
        return '😠';
      case 'surprise':
        return '😲';
      default:
        return '😐';
    }
  }

  @override
  void dispose() {
    LanguageNotifier.instance.removeListener(_onLangChanged);
    _emotionAnim.dispose();
    _gameTimer?.cancel();
    _emotionTimer?.cancel();
    _cameraController?.dispose();
    super.dispose();
  }
}

// ── Paint blob widget ─────────────────────────────────────────────────────────

class _PaintBlob extends StatefulWidget {
  final _PaintOption option;
  final bool isSelected;
  final VoidCallback onTap;

  const _PaintBlob({
    required this.option,
    required this.isSelected,
    required this.onTap,
  });

  @override
  State<_PaintBlob> createState() => _PaintBlobState();
}

class _PaintBlobState extends State<_PaintBlob>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      duration: const Duration(milliseconds: 120),
      vsync: this,
    );
    _scale = Tween<double>(begin: 1.0, end: 0.88).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isWhite = widget.option.color == const Color(0xFFF5F5F5);

    return ScaleTransition(
      scale: _scale,
      child: GestureDetector(
        onTapDown: (_) => _ctrl.forward(),
        onTapUp: (_) {
          _ctrl.reverse();
          widget.onTap();
        },
        onTapCancel: () => _ctrl.reverse(),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          decoration: BoxDecoration(
            color: widget.option.color,
            borderRadius: BorderRadius.circular(26),
            border: Border.all(
              color: widget.isSelected
                  ? Colors.white
                  : Colors.white.withValues(alpha: 0.5),
              width: widget.isSelected ? 5 : 3,
            ),
            boxShadow: [
              BoxShadow(
                color: widget.isSelected
                    ? Colors.white.withValues(alpha: 0.85)
                    : widget.option.color.withValues(alpha: 0.45),
                blurRadius: widget.isSelected ? 22 : 10,
                spreadRadius: widget.isSelected ? 5 : 0,
                offset: const Offset(0, 4),
              ),
              if (isWhite)
                BoxShadow(
                  color: Colors.grey.withValues(alpha: 0.25),
                  blurRadius: 8,
                ),
            ],
          ),
          child: Stack(
            children: [
              // Colour name label
              Positioned.fill(
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: isWhite
                          ? Colors.grey.shade200
                          : Colors.black.withValues(alpha: 0.28),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      widget.option.name,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: isWhite ? Colors.grey.shade700 : Colors.white,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ),
              // Selected checkmark badge
              if (widget.isSelected)
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.check_rounded,
                        size: 18, color: Colors.green),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
