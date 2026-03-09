import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/level_progress.dart';
import '../services/language_notifier.dart';
import '../services/app_translations.dart';

class LevelMapScreen extends StatefulWidget {
  final String gameKey;
  final String gameTitle;
  final String gameEmoji;
  final Color accentColor;
  final List<Color> gradientColors;
  final Widget Function(int level) gameScreenBuilder;

  const LevelMapScreen({
    super.key,
    required this.gameKey,
    required this.gameTitle,
    required this.gameEmoji,
    required this.accentColor,
    required this.gradientColors,
    required this.gameScreenBuilder,
  });

  @override
  State<LevelMapScreen> createState() => _LevelMapScreenState();
}

class _LevelMapScreenState extends State<LevelMapScreen>
    with TickerProviderStateMixin {
  final ScrollController _scrollController = ScrollController();

  // Current node scale pulse
  late final AnimationController _pulseController;
  late final Animation<double> _pulseAnimation;

  // Staggered node entrance
  late final AnimationController _entranceController;
  final List<Animation<double>> _nodeEntrance = [];

  // Background floating orbs
  late final AnimationController _floatController;
  late final Animation<double> _floatAnim;

  // Ripple rings around current node
  late final AnimationController _rippleController;
  late final Animation<double> _rippleScale1;
  late final Animation<double> _rippleScale2;
  late final Animation<double> _rippleOpacity1;
  late final Animation<double> _rippleOpacity2;

  int _maxCompleted = 0;
  int _totalStars = 0;
  final List<int> _levelStars = List.filled(10, 0); // stars[i] = stars for level i+1
  bool _loading = true;

  // Zigzag x positions — index 0 = Level 1 (bottom), index 9 = Level 10 (top)
  static const List<double> _xFactors = [
    0.50, // Level 1  – center
    0.72, // Level 2  – right
    0.50, // Level 3  – center
    0.28, // Level 4  – left
    0.50, // Level 5  – center
    0.72, // Level 6  – right
    0.50, // Level 7  – center
    0.28, // Level 8  – left
    0.50, // Level 9  – center
    0.50, // Level 10 – center (boss)
  ];

  static const double _yBase = 1700.0;
  static const double _yStep = 160.0;
  static const double _contentHeight = 1940.0;
  static const double _nodeSize = 78.0;

  @override
  void initState() {
    super.initState();

    // ── Pulse ──────────────────────────────────────────────────────────────────
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);
    _pulseAnimation = Tween<double>(begin: 0.93, end: 1.07).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    // ── Staggered entrance ──────────────────────────────────────────────────────
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    for (int i = 0; i < 10; i++) {
      final start = (i * 0.07).clamp(0.0, 0.72);
      final end = (start + 0.28).clamp(0.28, 1.0);
      _nodeEntrance.add(
        CurvedAnimation(
          parent: _entranceController,
          curve: Interval(start, end, curve: Curves.elasticOut),
        ),
      );
    }

    // ── Background float ───────────────────────────────────────────────────────
    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);
    _floatAnim = Tween<double>(begin: -7.0, end: 7.0).animate(
      CurvedAnimation(parent: _floatController, curve: Curves.easeInOut),
    );

    // ── Ripple ─────────────────────────────────────────────────────────────────
    _rippleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat();
    _rippleScale1 = Tween<double>(begin: 1.0, end: 1.9).animate(
      CurvedAnimation(
        parent: _rippleController,
        curve: const Interval(0.0, 0.75, curve: Curves.easeOut),
      ),
    );
    _rippleOpacity1 = Tween<double>(begin: 0.65, end: 0.0).animate(
      CurvedAnimation(
        parent: _rippleController,
        curve: const Interval(0.0, 0.75),
      ),
    );
    _rippleScale2 = Tween<double>(begin: 1.0, end: 1.9).animate(
      CurvedAnimation(
        parent: _rippleController,
        curve: const Interval(0.28, 1.0, curve: Curves.easeOut),
      ),
    );
    _rippleOpacity2 = Tween<double>(begin: 0.45, end: 0.0).animate(
      CurvedAnimation(
        parent: _rippleController,
        curve: const Interval(0.28, 1.0),
      ),
    );

    LanguageNotifier.instance.addListener(_onLanguageChanged);
    _loadProgress();
  }

  void _onLanguageChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _loadProgress() async {
    final completed = await LevelProgress.getMaxCompletedLevel(widget.gameKey);
    final total = await LevelProgress.getTotalStars(widget.gameKey);
    final stars = <int>[];
    for (int i = 1; i <= 10; i++) {
      stars.add(await LevelProgress.getLevelStars(widget.gameKey, i));
    }
    if (!mounted) return;
    setState(() {
      _maxCompleted = completed;
      _totalStars = total;
      for (int i = 0; i < 10; i++) { _levelStars[i] = stars[i]; }
      _loading = false;
    });
    _entranceController.forward();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollToLevel((_maxCompleted + 1).clamp(1, 10));
      }
    });
  }

  void _scrollToLevel(int level) {
    final nodeY = _yBase - (level - 1) * _yStep;
    final viewportH = _scrollController.position.viewportDimension;
    final target =
        (nodeY - viewportH / 2).clamp(0.0, _scrollController.position.maxScrollExtent);
    _scrollController.animateTo(
      target,
      duration: const Duration(milliseconds: 750),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  void dispose() {
    LanguageNotifier.instance.removeListener(_onLanguageChanged);
    _scrollController.dispose();
    _pulseController.dispose();
    _entranceController.dispose();
    _floatController.dispose();
    _rippleController.dispose();
    super.dispose();
  }

  Future<void> _onLevelTap(int level) async {
    HapticFeedback.mediumImpact();
    if (level > _maxCompleted + 1) return;

    final result = await Navigator.push<int>(
      context,
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => widget.gameScreenBuilder(level),
        transitionsBuilder: (_, animation, __, child) {
          final curved =
              CurvedAnimation(parent: animation, curve: Curves.easeOutExpo);
          return FadeTransition(
            opacity: curved,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.88, end: 1.0).animate(curved),
              child: child,
            ),
          );
        },
        transitionDuration: const Duration(milliseconds: 450),
      ),
    );

    if (result != null && result > 0) {
      await LevelProgress.completeLevel(widget.gameKey, level, result);
      await _loadProgress();
    }
  }

  List<Offset> _getNodePositions(double width) => List.generate(
        10,
        (i) => Offset(width * _xFactors[i], _yBase - i * _yStep),
      );

  // ── Build ────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: widget.gradientColors,
          ),
        ),
        child: Stack(
          children: [
            _buildFloatingOrbs(),
            SafeArea(
              child: Column(
                children: [
                  _buildHeader(),
                  if (_loading)
                    const Expanded(
                      child: Center(
                        child: CircularProgressIndicator(color: Colors.white),
                      ),
                    )
                  else
                    Expanded(
                      child: LayoutBuilder(
                        builder: (_, constraints) {
                          final positions =
                              _getNodePositions(constraints.maxWidth);
                          return SingleChildScrollView(
                            controller: _scrollController,
                            physics: const BouncingScrollPhysics(),
                            child: SizedBox(
                              width: constraints.maxWidth,
                              height: _contentHeight,
                              child: Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  ..._buildMapDecorations(constraints.maxWidth),
                                  CustomPaint(
                                    size: Size(
                                        constraints.maxWidth, _contentHeight),
                                    painter: _LevelPathPainter(
                                      positions: positions,
                                      maxCompleted: _maxCompleted,
                                      accentColor: widget.accentColor,
                                    ),
                                  ),
                                  for (int i = 0; i < 10; i++)
                                    _buildLevelNode(
                                      level: i + 1,
                                      position: positions[i],
                                      isCompleted: i + 1 <= _maxCompleted,
                                      isUnlocked: i + 1 <= _maxCompleted + 1,
                                      isCurrent: i + 1 == _maxCompleted + 1 &&
                                          _maxCompleted < 10,
                                      isBoss: i + 1 == 10,
                                      stars: _levelStars[i],
                                      entranceAnim: _nodeEntrance[i],
                                    ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Floating background orbs ─────────────────────────────────────────────────
  Widget _buildFloatingOrbs() {
    return AnimatedBuilder(
      animation: _floatAnim,
      builder: (_, __) => Stack(
        children: [
          Positioned(
            top: -50 + _floatAnim.value,
            right: -50,
            child: _orb(200, 0.09),
          ),
          Positioned(
            bottom: 120 - _floatAnim.value,
            left: -60,
            child: _orb(240, 0.07),
          ),
          Positioned(
            top: 280 + _floatAnim.value * 0.5,
            left: -25,
            child: _orb(120, 0.08),
          ),
        ],
      ),
    );
  }

  Widget _orb(double size, double opacity) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: widget.accentColor.withValues(alpha: opacity),
        ),
      );

  // ── Header ───────────────────────────────────────────────────────────────────
  Widget _buildHeader() {
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.13),
            border: Border(
              bottom: BorderSide(
                color: Colors.white.withValues(alpha: 0.18),
                width: 1,
              ),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Top row ──
              Row(
                children: [
                  // Back button
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.4),
                          width: 1.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.08),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.arrow_back_ios_new,
                        color: Colors.white,
                        size: 16,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Game emoji badge
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: widget.accentColor.withValues(alpha: 0.3),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.35),
                        width: 1.5,
                      ),
                    ),
                    child: Center(
                      child: Text(widget.gameEmoji,
                          style: const TextStyle(fontSize: 20)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.gameTitle,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.2,
                          ),
                        ),
                        Text(
                          '$_maxCompleted / 10 ${AppTranslations.t('levels_completed')}',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.7),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Stars badge
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: _totalStars > 0
                          ? const Color(0xFFFACC15).withValues(alpha: 0.22)
                          : Colors.white.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: _totalStars > 0
                            ? const Color(0xFFFACC15).withValues(alpha: 0.65)
                            : Colors.white.withValues(alpha: 0.3),
                        width: 1.5,
                      ),
                    ),
                    child: Row(
                      children: [
                        const Text('⭐', style: TextStyle(fontSize: 14)),
                        const SizedBox(width: 4),
                        Text(
                          '$_totalStars',
                          style: TextStyle(
                            color: _totalStars > 0
                                ? const Color(0xFFFACC15)
                                : Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              // ── Segmented level progress ──
              Row(
                children: List.generate(10, (i) {
                  final isComplete = i < _maxCompleted;
                  final isCurrent = i == _maxCompleted && _maxCompleted < 10;
                  Color segColor;
                  if (isComplete) {
                    segColor = const Color(0xFFFACC15);
                  } else if (isCurrent) {
                    segColor = widget.accentColor.withValues(alpha: 0.65);
                  } else {
                    segColor = Colors.white.withValues(alpha: 0.2);
                  }
                  return Expanded(
                    child: AnimatedContainer(
                      duration: Duration(milliseconds: 300 + i * 40),
                      height: 7,
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(4),
                        color: segColor,
                        boxShadow: isComplete
                            ? [
                                BoxShadow(
                                  color: const Color(0xFFFACC15)
                                      .withValues(alpha: 0.6),
                                  blurRadius: 5,
                                )
                              ]
                            : null,
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 6),
              // Level numbers under segments
              Row(
                children: List.generate(10, (i) {
                  return Expanded(
                    child: Text(
                      '${i + 1}',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: i < _maxCompleted
                            ? const Color(0xFFFACC15)
                            : Colors.white.withValues(alpha: 0.4),
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  );
                }),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Map theme decorations ────────────────────────────────────────────────────
  // Zone layout (y axis — 0 is top of content, 1940 is bottom):
  //   Boss     y ≈ 260        Level 10
  //   Sky      y 350–700      Levels 8–9
  //   Mountain y 700–1100     Levels 6–7
  //   Forest   y 1100–1580    Levels 3–5
  //   Ocean    y > 1600       Levels 1–2
  List<Widget> _buildMapDecorations(double width) {
    return [
      // ── Ocean / starting area ──
      Positioned(
          left: width * 0.04, top: 1650,
          child: const Text('🌊', style: TextStyle(fontSize: 30))),
      Positioned(
          right: width * 0.04, top: 1670,
          child: const Text('🌊', style: TextStyle(fontSize: 26))),
      Positioned(
          left: width * 0.16, top: 1720,
          child: const Text('🌿', style: TextStyle(fontSize: 20))),
      Positioned(
          right: width * 0.14, top: 1715,
          child: const Text('🌱', style: TextStyle(fontSize: 18))),
      Positioned(
          left: width * 0.06, top: 1800,
          child: const Text('🐚', style: TextStyle(fontSize: 18))),

      // ── Forest area ──
      Positioned(
          right: width * 0.02, top: 1460,
          child: const Text('🌲', style: TextStyle(fontSize: 36))),
      Positioned(
          left: width * 0.02, top: 1350,
          child: const Text('🌳', style: TextStyle(fontSize: 32))),
      Positioned(
          right: width * 0.03, top: 1240,
          child: const Text('🌲', style: TextStyle(fontSize: 28))),
      Positioned(
          left: width * 0.02, top: 1140,
          child: const Text('🦋', style: TextStyle(fontSize: 20))),
      Positioned(
          right: width * 0.05, top: 1090,
          child: const Text('🌸', style: TextStyle(fontSize: 22))),

      // ── Mountain area ──
      Positioned(
          right: width * 0.02, top: 900,
          child: const Text('⛰️', style: TextStyle(fontSize: 38))),
      Positioned(
          left: width * 0.03, top: 820,
          child: const Text('🏔️', style: TextStyle(fontSize: 30))),
      Positioned(
          left: width * 0.06, top: 1000,
          child: const Text('🌟', style: TextStyle(fontSize: 22))),
      Positioned(
          right: width * 0.08, top: 760,
          child: const Text('🦅', style: TextStyle(fontSize: 20))),

      // ── Sky area ──
      Positioned(
          right: width * 0.04, top: 520,
          child: const Text('☁️', style: TextStyle(fontSize: 36))),
      Positioned(
          left: width * 0.04, top: 440,
          child: const Text('☁️', style: TextStyle(fontSize: 28))),
      Positioned(
          left: width * 0.06, top: 640,
          child: const Text('⭐', style: TextStyle(fontSize: 22))),
      Positioned(
          right: width * 0.06, top: 380,
          child: const Text('✨', style: TextStyle(fontSize: 20))),
      Positioned(
          left: width * 0.10, top: 320,
          child: const Text('🌙', style: TextStyle(fontSize: 24))),

      // ── Boss / castle area ──
      Positioned(
          left: width * 0.03, top: 110,
          child: const Text('🏰', style: TextStyle(fontSize: 40))),
      Positioned(
          right: width * 0.04, top: 125,
          child: const Text('👑', style: TextStyle(fontSize: 26))),
      Positioned(
          left: width * 0.42, top: 70,
          child: const Text('🌟', style: TextStyle(fontSize: 20))),
      Positioned(
          right: width * 0.12, top: 230,
          child: const Text('⚡', style: TextStyle(fontSize: 18))),

      // ── Milestone flags along the path (levels 3, 5, 8) ──
      Positioned(
          left: width * 0.44, top: 1375,
          child: const Text('🚩', style: TextStyle(fontSize: 16))),
      Positioned(
          left: width * 0.44, top: 1055,
          child: const Text('🚩', style: TextStyle(fontSize: 16))),
      Positioned(
          left: width * 0.44, top: 735,
          child: const Text('🚩', style: TextStyle(fontSize: 16))),
    ];
  }

  // ── Level node ───────────────────────────────────────────────────────────────
  Widget _buildLevelNode({
    required int level,
    required Offset position,
    required bool isCompleted,
    required bool isUnlocked,
    required bool isCurrent,
    required bool isBoss,
    required int stars,
    required Animation<double> entranceAnim,
  }) {
    final double size = isBoss ? _nodeSize + 20 : _nodeSize;

    final nodeCore = _NodeWidget(
      level: level,
      isCompleted: isCompleted,
      isUnlocked: isUnlocked,
      isCurrent: isCurrent,
      isBoss: isBoss,
      accentColor: widget.accentColor,
      size: size,
    );

    // Wrap current node in ripple rings + pulse
    Widget nodeWidget;
    if (isCurrent) {
      nodeWidget = AnimatedBuilder(
        animation: _rippleController,
        builder: (_, __) => Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            // Outer ripple ring
            Transform.scale(
              scale: _rippleScale2.value,
              child: Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: widget.accentColor
                        .withValues(alpha: _rippleOpacity2.value),
                    width: 2,
                  ),
                ),
              ),
            ),
            // Inner ripple ring
            Transform.scale(
              scale: _rippleScale1.value,
              child: Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: widget.accentColor
                        .withValues(alpha: _rippleOpacity1.value),
                    width: 2.5,
                  ),
                ),
              ),
            ),
            ScaleTransition(scale: _pulseAnimation, child: nodeCore),
          ],
        ),
      );
    } else {
      nodeWidget = nodeCore;
    }

    // Label text
    String label;
    if (isBoss && isCompleted) {
      label = AppTranslations.t('mastered');
    } else if (isBoss) {
      label = AppTranslations.t('final_boss');
    } else if (isCompleted) {
      label = AppTranslations.t('cleared');
    } else if (isCurrent) {
      label = AppTranslations.t('tap_to_play');
    } else if (isUnlocked) {
      label = 'LV. $level';
    } else {
      label = AppTranslations.t('locked_label');
    }

    const double containerWidth = 150.0;

    return Positioned(
      left: position.dx - containerWidth / 2,
      top: position.dy - size / 2,
      child: ScaleTransition(
        scale: entranceAnim,
        child: SizedBox(
          width: containerWidth,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              GestureDetector(
                onTap: isUnlocked
                    ? () => _onLevelTap(level)
                    : _showLockedMessage,
                child: nodeWidget,
              ),
              const SizedBox(height: 6),
              // Earned stars under completed nodes
              if (isCompleted)
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(3, (i) => Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 1),
                    child: Text(
                      '★',
                      style: TextStyle(
                        color: i < stars
                            ? const Color(0xFFFACC15)
                            : Colors.white.withValues(alpha: 0.3),
                        fontSize: 15,
                      ),
                    ),
                  )),
                ),
              if (isCompleted) const SizedBox(height: 4),
              // Label pill
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: isCurrent
                      ? widget.accentColor.withValues(alpha: 0.28)
                      : Colors.black.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(12),
                  border: isCurrent
                      ? Border.all(
                          color: widget.accentColor.withValues(alpha: 0.55),
                          width: 1.2)
                      : null,
                ),
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: isUnlocked ? Colors.white : Colors.white54,
                    fontSize: 9,
                    fontWeight:
                        isCurrent ? FontWeight.w800 : FontWeight.w600,
                    letterSpacing: isCurrent ? 0.6 : 0.3,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showLockedMessage() {
    HapticFeedback.lightImpact();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppTranslations.t('locked_message')),
        backgroundColor: Colors.black87,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14)),
        duration: const Duration(seconds: 2),
      ),
    );
  }
}

// ── Node visual widget ────────────────────────────────────────────────────────
class _NodeWidget extends StatelessWidget {
  final int level;
  final bool isCompleted;
  final bool isUnlocked;
  final bool isCurrent;
  final bool isBoss;
  final Color accentColor;
  final double size;

  const _NodeWidget({
    required this.level,
    required this.isCompleted,
    required this.isUnlocked,
    required this.isCurrent,
    required this.isBoss,
    required this.accentColor,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    // 3-stop gradient for a 3-D spherical look
    final Color topColor;
    final Color midColor;
    final Color bottomColor;
    final Color borderColor;

    if (isCompleted) {
      topColor = const Color(0xFFFFE566);
      midColor = const Color(0xFFFACC15);
      bottomColor = const Color(0xFFD97706);
      borderColor = const Color(0xFFF59E0B);
    } else if (isUnlocked) {
      topColor = Color.lerp(accentColor, Colors.white, 0.38)!;
      midColor = accentColor;
      bottomColor = Color.lerp(accentColor, Colors.black, 0.28)!;
      borderColor =
          Colors.white.withValues(alpha: isCurrent ? 0.85 : 0.55);
    } else {
      topColor = const Color(0xFFE2E8F0);
      midColor = const Color(0xFFCBD5E1);
      bottomColor = const Color(0xFF94A3B8);
      borderColor = const Color(0xFF94A3B8);
    }

    Widget content;
    if (isCompleted) {
      content = Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.check_circle_rounded,
              color: Colors.white, size: isBoss ? 30 : 26),
          Text(
            '$level',
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 10,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      );
    } else if (isUnlocked) {
      if (isBoss) {
        content = Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('👑', style: TextStyle(fontSize: 24)),
            Text(
              AppTranslations.t('boss'),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.2,
              ),
            ),
          ],
        );
      } else {
        content = Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '$level',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 28,
                fontWeight: FontWeight.w900,
                height: 1.0,
              ),
            ),
            if (isCurrent)
              Text(
                AppTranslations.t('tap'),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 8,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.5,
                ),
              ),
          ],
        );
      }
    } else {
      content =
          const Icon(Icons.lock_rounded, color: Color(0xFF94A3B8), size: 28);
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [topColor, midColor, bottomColor],
          stops: const [0.0, 0.5, 1.0],
        ),
        border: Border.all(
          color: borderColor,
          width: isCurrent ? 3.5 : 2.5,
        ),
        boxShadow: [
          if (isUnlocked)
            BoxShadow(
              color: midColor.withValues(alpha: isCompleted ? 0.7 : 0.5),
              blurRadius: isCurrent ? 30 : 14,
              spreadRadius: isCurrent ? 4 : 1,
            ),
          if (isCurrent)
            BoxShadow(
              color: Colors.white.withValues(alpha: 0.4),
              blurRadius: 22,
              spreadRadius: 1,
            ),
          if (isBoss && isUnlocked)
            BoxShadow(
              color: midColor.withValues(alpha: 0.8),
              blurRadius: 36,
              spreadRadius: 6,
            ),
        ],
      ),
      child: Stack(
        children: [
          // Inner highlight — top-left arc for 3-D bubble effect
          if (isUnlocked || isCompleted)
            Positioned(
              top: size * 0.1,
              left: size * 0.22,
              child: Container(
                width: size * 0.52,
                height: size * 0.2,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(size * 0.1),
                  color: Colors.white.withValues(alpha: 0.28),
                ),
              ),
            ),
          Center(child: content),
        ],
      ),
    );
  }
}

// ── Path painter ──────────────────────────────────────────────────────────────
class _LevelPathPainter extends CustomPainter {
  final List<Offset> positions;
  final int maxCompleted;
  final Color accentColor;

  const _LevelPathPainter({
    required this.positions,
    required this.maxCompleted,
    required this.accentColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    for (int i = 0; i < positions.length - 1; i++) {
      final p1 = positions[i];
      final p2 = positions[i + 1];
      final isSegmentDone = i < maxCompleted;
      final control = Offset(p2.dx, p1.dy);

      final path = Path()
        ..moveTo(p1.dx, p1.dy)
        ..quadraticBezierTo(control.dx, control.dy, p2.dx, p2.dy);

      if (isSegmentDone) {
        // Outer glow
        canvas.drawPath(
          path,
          Paint()
            ..strokeWidth = 18
            ..color = const Color(0xFFFACC15).withValues(alpha: 0.18)
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round,
        );
        // Mid glow
        canvas.drawPath(
          path,
          Paint()
            ..strokeWidth = 11
            ..color = const Color(0xFFFACC15).withValues(alpha: 0.35)
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round,
        );
        // Solid gold line
        canvas.drawPath(
          path,
          Paint()
            ..strokeWidth = 7
            ..color = const Color(0xFFFACC15).withValues(alpha: 0.95)
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round,
        );
      } else {
        _drawDashed(
          canvas,
          path,
          color: Colors.white.withValues(alpha: 0.28),
          strokeWidth: 6,
        );
      }
    }
  }

  void _drawDashed(
    Canvas canvas,
    Path path, {
    required Color color,
    required double strokeWidth,
  }) {
    final paint = Paint()
      ..strokeWidth = strokeWidth
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    const double dashLen = 14.0;
    const double gapLen = 10.0;

    for (final metric in path.computeMetrics()) {
      double dist = 0;
      bool drawing = true;
      while (dist < metric.length) {
        final segLen = drawing ? dashLen : gapLen;
        if (drawing) {
          canvas.drawPath(
            metric.extractPath(
                dist, (dist + segLen).clamp(0, metric.length)),
            paint,
          );
        }
        dist += segLen;
        drawing = !drawing;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _LevelPathPainter old) =>
      old.maxCompleted != maxCompleted;
}
