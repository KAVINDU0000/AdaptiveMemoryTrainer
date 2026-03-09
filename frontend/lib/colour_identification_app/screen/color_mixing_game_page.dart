import 'dart:async';
import 'dart:math';
import 'dart:io' show Platform;

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import '../services/emotion_service.dart';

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
    currentDifficulty = widget.startDifficulty;
    _emotionAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _initCamera();
  }

  Future<void> _initCamera() async {
    if (kIsWeb || !(Platform.isAndroid || Platform.isIOS)) return;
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
    for (final e in _emotionHistory) count[e] = (count[e] ?? 0) + 1;
    return count.entries.reduce((a, b) => a.value >= b.value ? a : b).key;
  }

  Future<void> _detectEmotion() async {
    if (_cameraController == null ||
        !_cameraController!.value.isInitialized ||
        _emotionBusy ||
        gameState != GameState.playing) return;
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
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.deepOrange.shade200,
              Colors.orange.shade200,
              Colors.amber.shade200,
            ],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Title card
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(30),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.deepOrange.withValues(alpha: 0.3),
                          blurRadius: 20,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        const Text('🎨', style: TextStyle(fontSize: 64)),
                        const SizedBox(height: 12),
                        const Text(
                          'Colour Mixing!',
                          style: TextStyle(
                            fontSize: 38,
                            fontWeight: FontWeight.bold,
                            color: Colors.deepOrange,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Mix two paints to make a new colour!',
                          style: TextStyle(
                            fontSize: 18,
                            color: Colors.orange.shade700,
                            fontWeight: FontWeight.w500,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),

                  // How-to card
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.88),
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'How to play:',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.deepOrange,
                          ),
                        ),
                        const SizedBox(height: 12),
                        _tip('👀', 'Look at the target colour'),
                        const SizedBox(height: 8),
                        _tip('🖌️', 'Tap the 2 paints that mix to make it'),
                        const SizedBox(height: 8),
                        _tip('✅', 'Both must be right — it auto-checks!'),
                        const SizedBox(height: 8),
                        _tip('⭐', 'Score 80%+ to earn 3 stars'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 36),

                  // Start button
                  GestureDetector(
                    onTap: _startGame,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 50, vertical: 22),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.deepOrange.shade500,
                            Colors.orange.shade500,
                          ],
                        ),
                        borderRadius: BorderRadius.circular(40),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.deepOrange.withValues(alpha: 0.5),
                            blurRadius: 20,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: const [
                          Icon(Icons.play_arrow_rounded,
                              color: Colors.white, size: 40),
                          SizedBox(width: 12),
                          Text(
                            'START MIXING',
                            style: TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),
                  TextButton.icon(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back, size: 24, color: Colors.white),
                    label: const Text(
                      'Back',
                      style: TextStyle(fontSize: 20, color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _tip(String emoji, String text) {
    return Row(
      children: [
        Text(emoji, style: const TextStyle(fontSize: 22)),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontSize: 16, color: Colors.black87),
          ),
        ),
      ],
    );
  }

  // ── Game screen ───────────────────────────────────────────────────────────────
  Widget _gameScreen() {
    final progress = totalAttempts / 10.0;
    final needed = _challenge.ingredients.length;
    final isWhiteResult = _challenge.resultColor == const Color(0xFFF5F5F5);

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.amber.shade100,
              Colors.orange.shade50,
              Colors.deepOrange.shade50,
            ],
          ),
        ),
        child: SafeArea(
          child: Stack(
            children: [
              Column(
                children: [
                  // ── Top bar ───────────────────────────────────────────────
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Level + score column
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 6),
                              decoration: BoxDecoration(
                                color: Colors.deepOrange,
                                borderRadius: BorderRadius.circular(15),
                              ),
                              child: Text(
                                'LVL ${widget.startLevel + 1}',
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 18, vertical: 10),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(22),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.1),
                                    blurRadius: 8,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.auto_fix_high,
                                      color: Colors.deepOrange, size: 24),
                                  const SizedBox(width: 8),
                                  Text(
                                    '$correctMixes / $totalAttempts',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 20,
                                      color: Colors.deepOrange,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        // Emotion bubble
                        ScaleTransition(
                          scale: Tween(begin: 0.8, end: 1.2).animate(
                            CurvedAnimation(
                                parent: _emotionAnim,
                                curve: Curves.elasticOut),
                          ),
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.1),
                                    blurRadius: 8),
                              ],
                            ),
                            child: Text(
                              _emotionEmoji(currentEmotion),
                              style: const TextStyle(fontSize: 30),
                            ),
                          ),
                        ),
                        // Pause button
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.1),
                                  blurRadius: 8),
                            ],
                          ),
                          child: IconButton(
                            icon: const Icon(Icons.pause_rounded, size: 30),
                            color: Colors.deepOrange,
                            onPressed: _pauseGame,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // ── Progress bar ──────────────────────────────────────────
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Container(
                      height: 18,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(9),
                        boxShadow: [
                          BoxShadow(
                              color: Colors.black.withValues(alpha: 0.08),
                              blurRadius: 6),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(9),
                        child: LinearProgressIndicator(
                          value: progress,
                          backgroundColor: Colors.transparent,
                          valueColor: const AlwaysStoppedAnimation<Color>(
                              Color(0xFFFF7043)),
                          minHeight: 18,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // ── Target result ─────────────────────────────────────────
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 28, vertical: 18),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(28),
                      boxShadow: [
                        BoxShadow(
                          color: _challenge.resultColor.withValues(alpha: 0.35),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 70,
                          height: 70,
                          decoration: BoxDecoration(
                            color: _challenge.resultColor,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: isWhiteResult
                                  ? Colors.grey.shade300
                                  : Colors.white,
                              width: 4,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color:
                                    _challenge.resultColor.withValues(alpha: 0.45),
                                blurRadius: 14,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 18),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Mix to make:',
                              style: TextStyle(
                                fontSize: 15,
                                color: Colors.grey,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            Text(
                              _challenge.resultName,
                              style: TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.bold,
                                color: isWhiteResult
                                    ? Colors.grey.shade600
                                    : _challenge.resultColor,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // ── Instruction ───────────────────────────────────────────
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 22, vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.88),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('🖌️', style: TextStyle(fontSize: 24)),
                        const SizedBox(width: 10),
                        Text(
                          'Pick $needed paints to mix!',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Colors.deepOrange,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // ── Paint options ─────────────────────────────────────────
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: GridView.count(
                        crossAxisCount: 2,
                        mainAxisSpacing: 16,
                        crossAxisSpacing: 16,
                        physics: const NeverScrollableScrollPhysics(),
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

              // ── Success / Error overlay ───────────────────────────────────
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
                const Text(
                  'Game Paused',
                  style: TextStyle(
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
                      children: const [
                        Icon(Icons.play_arrow_rounded,
                            color: Colors.white, size: 40),
                        SizedBox(width: 12),
                        Text(
                          'RESUME',
                          style: TextStyle(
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
    final msg = acc > 0.8
        ? 'Master Mixer! 🎉'
        : acc > 0.5
            ? 'Nice Mix! 👏'
            : 'Keep Mixing! 💪';

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.yellow.shade200,
              Colors.orange.shade200,
              Colors.deepOrange.shade200,
            ],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(32),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.orange.withValues(alpha: 0.3),
                        blurRadius: 20,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Text(
                        msg,
                        style: TextStyle(
                          fontSize: 34,
                          fontWeight: FontWeight.bold,
                          color: Colors.deepOrange.shade700,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(
                          stars,
                          (_) => const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 4),
                            child: Icon(Icons.star,
                                color: Colors.amber, size: 50),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 24, vertical: 12),
                        decoration: BoxDecoration(
                          color: Colors.orange.shade50,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.auto_fix_high,
                                color: Colors.deepOrange, size: 32),
                            const SizedBox(width: 12),
                            Text(
                              '$correctMixes / $totalAttempts',
                              style: TextStyle(
                                fontSize: 32,
                                fontWeight: FontWeight.bold,
                                color: Colors.deepOrange.shade700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 50),
                GestureDetector(
                  onTap: _startGame,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 40, vertical: 20),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.deepOrange.shade400,
                          Colors.orange.shade400
                        ],
                      ),
                      borderRadius: BorderRadius.circular(35),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.deepOrange.withValues(alpha: 0.5),
                          blurRadius: 15,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: const Text(
                      '🔄 Mix Again',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                GestureDetector(
                  onTap: () => Navigator.pop(context, stars),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 40, vertical: 20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(35),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.1),
                          blurRadius: 15,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Text(
                      '🗺️ Back to Map',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.deepOrange.shade700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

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
