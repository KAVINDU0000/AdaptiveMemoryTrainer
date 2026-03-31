import 'dart:async';
import 'dart:math';
import 'dart:io' show Platform;
import 'dart:ui';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import '../services/emotion_service.dart';
import '../services/sticker_service.dart';
import '../../dyslexia_app/services/app_translations.dart';
import '../../dyslexia_app/services/language_notifier.dart';

/// GAME STATES
enum GameState { intro, playing, paused, finished }

class ColorMatchGamePage extends StatefulWidget {
  /// 0-indexed level from the level map (0–4). Used for the badge only.
  final int startLevel;

  /// Initial difficulty (1–5) set by the level map.
  final int startDifficulty;

  const ColorMatchGamePage({
    super.key,
    this.startLevel = 0,
    this.startDifficulty = 1,
  });

  @override
  State<ColorMatchGamePage> createState() => _ColorMatchGamePageState();
}

class _ColorMatchGamePageState extends State<ColorMatchGamePage>
    with SingleTickerProviderStateMixin {
  // ---------------- STATE ----------------
  GameState gameState = GameState.intro;

  final Random _random = Random();
  final EmotionService _emotionService = EmotionService();

  // ---------------- GAME DATA ----------------
  late int currentDifficulty;
  int correctAnswers = 0;
  int totalAnswers = 0;
  int mistakesInRow = 0;

  // --- MASCOT (Beary) ---
  String _mascotMood = 'wave';
  String _mascotMessage = 'Hi! I\'m Beary! 🐻';
  Timer? _mascotTimer;

  static const List<String> _correctMsgs = [
    'Wow! You found it! 🌟',
    'Amazing! 🎉',
    'You\'re so clever! 🌈',
    'Beary proud of you! 🐻',
    'Super star! ⭐',
  ];

  // --- SPARKLES ---
  bool _showSparkles = false;

  // --- REWARDS ---
  int _correctSinceReward = 0;
  int _rewardIndex = 0;

  static const List<Map<String, String>> _rewardItems = [
    {'emoji': '🌟', 'name': 'Gold Star Sticker!'},
    {'emoji': '🦋', 'name': 'Rainbow Butterfly!'},
    {'emoji': '🎈', 'name': 'Happy Balloon!'},
    {'emoji': '🍭', 'name': 'Colour Lollipop!'},
    {'emoji': '🌈', 'name': 'Magic Rainbow!'},
    {'emoji': '🐻', 'name': 'Beary Badge!'},
  ];

  late String targetColorName;
  late Color targetColor;
  List<_ColourOption> options = [];

  // ---------------- EMOTION ----------------
  String currentEmotion = 'neutral';

  // 🧠 EMOTION MEMORY (DYSLEXIA SAFE)
  final List<String> _emotionHistory = [];

  void _storeEmotion(String emotion) {
    _emotionHistory.add(emotion);
    if (_emotionHistory.length > 3) {
      _emotionHistory.removeAt(0);
    }
  }

  String _getDominantEmotion() {
    if (_emotionHistory.isEmpty) return 'neutral';

    final Map<String, int> count = {};
    for (final e in _emotionHistory) {
      count[e] = (count[e] ?? 0) + 1;
    }

    return count.entries
        .reduce((a, b) => a.value >= b.value ? a : b)
        .key;
  }

  // ---------------- CAMERA ----------------
  CameraController? _cameraController;
  Timer? _emotionTimer;
  bool _emotionBusy = false;

  // ---------------- GAME TIMER ----------------
  Timer? _gameTimer;

  // ---------------- ANIMATION ----------------
  late AnimationController _emotionAnim;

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

  // ---------------- CAMERA INIT ----------------
  Future<void> _initCamera() async {
    if (kIsWeb || !(Platform.isAndroid || Platform.isIOS)) return;

    await _emotionService.loadModel();

    final cameras = await availableCameras();
    final frontCamera = cameras.firstWhere(
      (c) => c.lensDirection == CameraLensDirection.front,
      orElse: () => cameras.first,
    );

    _cameraController = CameraController(
      frontCamera,
      ResolutionPreset.low,
      enableAudio: false,
    );

    await _cameraController!.initialize();
    if (mounted) setState(() {});
  }

  // ---------------- GAME FLOW ----------------
  void _startGame() {
    correctAnswers = 0;
    totalAnswers = 0;
    mistakesInRow = 0;
    currentDifficulty = widget.startDifficulty;
    _emotionHistory.clear();

    _correctSinceReward = 0;
    _mascotTimer?.cancel();
    _mascotMood = 'wave';
    _mascotMessage = 'Let\'s find colours! 🐻';
    _mascotTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) setState(() { _mascotMessage = ''; });
    });

    _startNewRound();
    gameState = GameState.playing;

    // Safety timer — ends game if child stops interacting
    _gameTimer = Timer(const Duration(seconds: 90), _endGame);

    // Emotion detection every 30 seconds (dyslexia-friendly)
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
    _setMascot('celebrate', 'You did amazing! 🎉');
    gameState = GameState.finished;
    setState(() {});
  }

  // ---------------- EMOTION ----------------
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

  //  DYSLEXIA-SAFE DIFFICULTY LOGIC
  void _updateDifficulty() {
    final accuracy =
        totalAnswers == 0 ? 0.0 : correctAnswers / totalAnswers;

    final sadCount = _emotionHistory
        .where((e) => e == 'sad' || e == 'angry')
        .length;

    final happyCount =
        _emotionHistory.where((e) => e == 'happy').length;

    //  Reduce difficulty (frustration)
    if ((sadCount >= 2 && accuracy < 0.6) || mistakesInRow >= 3) {
      if (currentDifficulty > 1) {
        currentDifficulty--;
      }
      return;
    }

    //  Increase difficulty (comfort)
    if (happyCount >= 2 && accuracy > 0.8) {
      if (currentDifficulty < 5) {
        currentDifficulty++;
      }
    }
  }

  // ---------------- GAME LOGIC ----------------
  void _startNewRound() {
    final count = 2 + currentDifficulty;
    final shuffled = List<_ColourOption>.from(allColours)..shuffle(_random);
    options = shuffled.take(count).toList();

    final target = options[_random.nextInt(options.length)];
    targetColorName = target.name;
    targetColor = target.color;
  }

  void _handleAnswer(_ColourOption selected) {
    totalAnswers++;

    if (selected.name == targetColorName) {
      correctAnswers++;
      mistakesInRow = 0;
      _triggerSparkles();
      _correctSinceReward++;
      _setMascot('happy', _correctMsgs[_random.nextInt(_correctMsgs.length)]);
      if (_correctSinceReward >= 3) {
        _correctSinceReward = 0;
        Future.delayed(const Duration(milliseconds: 400), _showRewardDialog);
      }
    } else {
      mistakesInRow++;
      _setMascot('sad', 'Let\'s try again! 🙂');
    }

    _updateDifficulty();
    if (totalAnswers >= 10) {
      _endGame();
      return;
    }
    _startNewRound();
    setState(() {});
  }

  // ---------------- UI ----------------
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

  Widget _introScreen() {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF2D0A0A), Color(0xFF1A0010), Color(0xFF0F0020)],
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
                          colors: [Color(0xFFEF4444), Color(0xFF9B1C1C)],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFEF4444).withValues(alpha: 0.45),
                            blurRadius: 30,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: const Center(
                        child: Text('🎨', style: TextStyle(fontSize: 52)),
                      ),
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
                                AppTranslations.t('colour_match_title'),
                                style: const TextStyle(
                                  fontSize: 36,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                  letterSpacing: 0.5,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                AppTranslations.t('colour_match_tap'),
                                style: TextStyle(
                                  fontSize: 16,
                                  color: Colors.white.withValues(alpha: 0.70),
                                  fontWeight: FontWeight.w500,
                                ),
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
                            const Color(0xFFEF4444).withValues(alpha: 0.18),
                            Colors.white.withValues(alpha: 0.06),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: const Color(0xFFEF4444).withValues(alpha: 0.45), width: 1.5),
                      ),
                      child: Row(
                        children: [
                          const Text('🐻👋', style: TextStyle(fontSize: 28)),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              AppTranslations.t('colour_beary_intro'),
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: Colors.white.withValues(alpha: 0.90),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    // How to play - glassmorphism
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
                              Text(
                                AppTranslations.t('colour_how_to_play'),
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white.withValues(alpha: 0.90),
                                ),
                              ),
                              const SizedBox(height: 14),
                              _introStep(1, const Color(0xFFEF4444), AppTranslations.t('colour_match_step1')),
                              const SizedBox(height: 10),
                              _introStep(2, const Color(0xFFEF4444), AppTranslations.t('colour_match_step2')),
                              const SizedBox(height: 10),
                              _introStep(3, const Color(0xFFEF4444), AppTranslations.t('colour_step_new_colour')),
                              const SizedBox(height: 10),
                              _introStep(4, const Color(0xFFEF4444), AppTranslations.t('colour_step_stars')),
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
                            gradient: const LinearGradient(
                              colors: [Color(0xFFEF4444), Color(0xFF9B1C1C)],
                            ),
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFFEF4444).withValues(alpha: 0.50),
                                blurRadius: 20,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 36),
                              const SizedBox(width: 10),
                              Text(
                                AppTranslations.t('colour_start_game'),
                                style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                  letterSpacing: 1,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Outlined back button
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(context),
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: Colors.white.withValues(alpha: 0.35), width: 1.5),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                          minimumSize: const Size(double.infinity, 52),
                        ),
                        child: Text(
                          'Back',
                          style: TextStyle(fontSize: 16, color: Colors.white.withValues(alpha: 0.75)),
                        ),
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

  Widget _introStep(int number, Color accent, String text) {
    return Row(
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(shape: BoxShape.circle, color: accent),
          child: Center(
            child: Text(
              '$number',
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.white),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: TextStyle(fontSize: 14, color: Colors.white.withValues(alpha: 0.85)),
          ),
        ),
      ],
    );
  }

  Widget _gameScreen() {
    final progress = totalAnswers / 10.0;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF2D0A0A), Color(0xFF1A0010), Color(0xFF0F0020)],
          ),
        ),
        child: SafeArea(
          child: Column(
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
                      // Level badge
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEF4444),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          'LVL ${widget.startLevel + 1}',
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
                        ),
                      ),
                      const SizedBox(width: 10),
                      // Score
                      const Icon(Icons.star_rounded, color: Colors.amber, size: 20),
                      const SizedBox(width: 4),
                      Text(
                        '$correctAnswers / $totalAnswers',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white),
                      ),
                      const Spacer(),
                      // Emotion
                      ScaleTransition(
                        scale: Tween(begin: 0.8, end: 1.2).animate(
                          CurvedAnimation(parent: _emotionAnim, curve: Curves.elasticOut),
                        ),
                        child: Text(_emotionEmoji(currentEmotion), style: const TextStyle(fontSize: 24)),
                      ),
                      const SizedBox(width: 8),
                      // Pause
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
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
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
                          gradient: const LinearGradient(
                            colors: [Color(0xFFEF4444), Color(0xFFFB923C)],
                          ),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              // Mascot
              _mascotWidget(),
              // Sparkles
              if (_showSparkles) ...[
                const SizedBox(height: 4),
                const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('✨', style: TextStyle(fontSize: 24)),
                    Text('⭐', style: TextStyle(fontSize: 24)),
                    Text('🌟', style: TextStyle(fontSize: 24)),
                    Text('⭐', style: TextStyle(fontSize: 24)),
                    Text('✨', style: TextStyle(fontSize: 24)),
                  ],
                ),
              ],
              const SizedBox(height: 12),
              // Target display with glow
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 20),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: targetColor.withValues(alpha: 0.50), width: 1.5),
                  boxShadow: [
                    BoxShadow(
                      color: targetColor.withValues(alpha: 0.30),
                      blurRadius: 24,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Text(
                      'Find this colour:',
                      style: TextStyle(fontSize: 15, color: Colors.white.withValues(alpha: 0.60)),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      targetColorName,
                      style: TextStyle(
                        fontSize: 42,
                        fontWeight: FontWeight.bold,
                        color: targetColor,
                        shadows: [
                          Shadow(color: targetColor.withValues(alpha: 0.50), blurRadius: 12),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              // Color options grid
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: GridView.count(
                    crossAxisCount: 2,
                    mainAxisSpacing: 16,
                    crossAxisSpacing: 16,
                    physics: const BouncingScrollPhysics(),
                    children: options.map((opt) {
                      return _ColorButton(
                        option: opt,
                        onTap: () => _handleAnswer(opt),
                      );
                    }).toList(),
                  ),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  Widget _pauseScreen() => Scaffold(
        body: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.indigo.shade200,
                Colors.blue.shade200,
              ],
            ),
          ),
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  '⏸️',
                  style: TextStyle(fontSize: 80),
                ),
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
                    padding: const EdgeInsets.symmetric(horizontal: 50, vertical: 24),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Colors.green.shade400, Colors.teal.shade400],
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
                        const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 40),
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

  Widget _endScreen() {
    final starCount = _rewardStarCount();
    final accuracy = totalAnswers == 0 ? 0.0 : correctAnswers / totalAnswers;
    final encouragement = accuracy > 0.8
        ? AppTranslations.t('colour_amazing')
        : accuracy > 0.5
            ? AppTranslations.t('colour_great_job')
            : AppTranslations.t('colour_keep_trying');
    final pct = (accuracy * 100).toStringAsFixed(0);

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF2D0A0A), Color(0xFF1A0010), Color(0xFF0F0020)],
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
                Text(
                  encouragement,
                  style: const TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                // Star row
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(3, (i) => Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Icon(
                      i < starCount ? Icons.star_rounded : Icons.star_outline_rounded,
                      color: i < starCount ? Colors.amber : Colors.white24,
                      size: 52,
                    ),
                  )),
                ),
                const SizedBox(height: 24),
                // Stats grid
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _statCell('$pct%', AppTranslations.t('colour_accuracy'), const Color(0xFFEF4444)),
                      ),
                      Container(width: 1, height: 48, color: Colors.white12),
                      Expanded(
                        child: _statCell('$correctAnswers', AppTranslations.t('colour_correct'), Colors.greenAccent),
                      ),
                      Container(width: 1, height: 48, color: Colors.white12),
                      Expanded(
                        child: _statCell('$totalAnswers', AppTranslations.t('colour_total'), Colors.white54),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 36),
                // Play Again button
                SizedBox(
                  width: double.infinity,
                  child: GestureDetector(
                    onTap: _startGame,
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 56),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFEF4444), Color(0xFF9B1C1C)],
                        ),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFEF4444).withValues(alpha: 0.40),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Center(
                        child: Text(
                          '🔄  ${AppTranslations.t('colour_play_again')}',
                          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                // Back button
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context, starCount),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: Colors.white.withValues(alpha: 0.35), width: 1.5),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      minimumSize: const Size(double.infinity, 56),
                    ),
                    child: Text(
                      '🗺️  ${AppTranslations.t('colour_back_to_map')}',
                      style: TextStyle(fontSize: 18, color: Colors.white.withValues(alpha: 0.80)),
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

  Widget _statCell(String value, String label, Color color) {
    return Column(
      children: [
        Text(value, style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: color)),
        const SizedBox(height: 2),
        Text(label, style: TextStyle(fontSize: 12, color: Colors.white.withValues(alpha: 0.55))),
      ],
    );
  }

  // ---------------- HELPERS ----------------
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

  int _rewardStarCount() {
    final accuracy =
        totalAnswers == 0 ? 0.0 : correctAnswers / totalAnswers;
    return accuracy > 0.8 ? 3 : accuracy > 0.5 ? 2 : 1;
  }

  // ---------------- MASCOT / SPARKLES / REWARDS ----------------

  void _setMascot(String mood, String message) {
    _mascotTimer?.cancel();
    setState(() {
      _mascotMood = mood;
      _mascotMessage = message;
    });
    if (mood != 'celebrate') {
      _mascotTimer = Timer(const Duration(seconds: 3), () {
        if (mounted) setState(() { _mascotMessage = ''; });
      });
    }
  }

  void _triggerSparkles() {
    setState(() { _showSparkles = true; });
    Timer(const Duration(milliseconds: 800), () {
      if (mounted) setState(() { _showSparkles = false; });
    });
  }

  void _showRewardDialog() {
    if (!mounted || gameState != GameState.playing) return;
    final reward = _rewardItems[_rewardIndex % _rewardItems.length];
    _rewardIndex++;
    // Save to sticker album
    StickerService.addSticker(
      emoji: reward['emoji']!,
      name: reward['name']!,
      game: 'Colour Match',
    );
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
        child: Container(
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFFFE0F7), Color(0xFFE0F0FF)],
            ),
            borderRadius: BorderRadius.circular(30),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('🎁', style: TextStyle(fontSize: 60)),
              const SizedBox(height: 12),
              const Text(
                'Surprise Reward!',
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.deepPurple),
              ),
              const SizedBox(height: 16),
              Text(reward['emoji']!, style: const TextStyle(fontSize: 70)),
              const SizedBox(height: 8),
              Text(
                reward['name']!,
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.orange.shade700),
              ),
              const SizedBox(height: 24),
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 16),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Colors.orange, Colors.pink]),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: const Text(
                    'Yay! 🎉',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _mascotWidget() {
    final face = _mascotMood == 'happy'     ? '😄' :
                 _mascotMood == 'sad'       ? '😢' :
                 _mascotMood == 'celebrate' ? '🥳' :
                 _mascotMood == 'wave'      ? '👋' : '😊';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [BoxShadow(
                color: Colors.black.withValues(alpha: 0.1),
                blurRadius: 8,
                offset: const Offset(0, 3),
              )],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('🐻$face', style: const TextStyle(fontSize: 28)),
                if (_mascotMessage.isNotEmpty) ...[
                  const SizedBox(width: 10),
                  Container(
                    constraints: const BoxConstraints(maxWidth: 180),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.yellow.shade100,
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(color: Colors.orange.shade200, width: 1.5),
                    ),
                    child: Text(
                      _mascotMessage,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Colors.deepPurple,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _onLangChanged() { if (mounted) setState(() {}); }

  @override
  void dispose() {
    LanguageNotifier.instance.removeListener(_onLangChanged);
    _emotionAnim.dispose();
    _gameTimer?.cancel();
    _emotionTimer?.cancel();
    _mascotTimer?.cancel();
    _cameraController?.dispose();
    super.dispose();
  }
}

// Color button widget with animation
class _ColorButton extends StatefulWidget {
  final _ColourOption option;
  final VoidCallback onTap;

  const _ColorButton({
    required this.option,
    required this.onTap,
  });

  @override
  State<_ColorButton> createState() => _ColorButtonState();
}

class _ColorButtonState extends State<_ColorButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 100),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.9).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _scaleAnimation,
      child: GestureDetector(
        onTapDown: (_) => _controller.forward(),
        onTapUp: (_) {
          _controller.reverse();
          widget.onTap();
        },
        onTapCancel: () => _controller.reverse(),
        child: Container(
          decoration: BoxDecoration(
            color: widget.option.color,
            borderRadius: BorderRadius.circular(30),
            boxShadow: [
              BoxShadow(
                color: widget.option.color.withValues(alpha: 0.6),
                blurRadius: 15,
                offset: const Offset(0, 8),
              ),
            ],
            border: Border.all(
              color: Colors.white,
              width: 5,
            ),
          ),
          child: Center(
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.9),
                shape: BoxShape.circle,
              ),
              child: Text(
                widget.option.name,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: widget.option.color,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------- COLOURS ----------------
const List<_ColourOption> allColours = [
  _ColourOption('RED', Colors.red),
  _ColourOption('BLUE', Colors.blue),
  _ColourOption('GREEN', Colors.green),
  _ColourOption('YELLOW', Colors.yellow),
  _ColourOption('ORANGE', Colors.orange),
  _ColourOption('PURPLE', Colors.purple),
];

class _ColourOption {
  final String name;
  final Color color;
  const _ColourOption(this.name, this.color);
}
