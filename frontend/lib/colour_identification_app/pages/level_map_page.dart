import 'package:flutter/material.dart';

import '../game_progress.dart';
import '../../dyslexia_app/services/app_translations.dart';
import '../../dyslexia_app/services/language_notifier.dart';
import '../screen/color_match_game_page.dart';
import '../screen/color_sequence_game_page.dart';
import '../screen/color_sorting_game_page.dart';
import '../screen/color_mixing_game_page.dart';
import '../services/sticker_service.dart';

enum GameType { match, sequence, sorting, mixing }

class LevelMapPage extends StatefulWidget {
  final GameType gameType;
  const LevelMapPage({super.key, required this.gameType});

  @override
  State<LevelMapPage> createState() => _LevelMapPageState();
}

class _LevelMapPageState extends State<LevelMapPage> {
  List<Map<String, String>> _stickers = [];

  String get _gameName {
    switch (widget.gameType) {
      case GameType.match:    return 'Colour Match';
      case GameType.sequence: return 'Same Colour';
      case GameType.sorting:  return 'Colour Sorting';
      case GameType.mixing:   return 'Colour Mixing';
    }
  }

  @override
  void initState() {
    super.initState();
    LanguageNotifier.instance.addListener(_onLangChanged);
    _loadStickers();
  }

  void _onLangChanged() { if (mounted) setState(() {}); }

  @override
  void dispose() {
    LanguageNotifier.instance.removeListener(_onLangChanged);
    super.dispose();
  }

  Future<void> _loadStickers() async {
    final all = await StickerService.getStickers();
    if (mounted) {
      setState(() {
        _stickers = all.where((s) => s['game'] == _gameName).toList();
      });
    }
  }

  String get _gameKey {
    switch (widget.gameType) {
      case GameType.match:    return 'match';
      case GameType.sequence: return 'sequence';
      case GameType.sorting:  return 'sorting';
      case GameType.mixing:   return 'mixing';
    }
  }

  String get _gameTitle {
    switch (widget.gameType) {
      case GameType.match:    return AppTranslations.t('colour_match_title');
      case GameType.sequence: return AppTranslations.t('colour_same_title');
      case GameType.sorting:  return AppTranslations.t('colour_sorting_title');
      case GameType.mixing:   return AppTranslations.t('colour_mixing_title');
    }
  }

  String get _gameEmoji {
    switch (widget.gameType) {
      case GameType.match:    return '🎯';
      case GameType.sequence: return '🔍';
      case GameType.sorting:  return '🧺';
      case GameType.mixing:   return '🎨';
    }
  }

  List<Color> get _themeColors {
    switch (widget.gameType) {
      case GameType.match:    return [Colors.orange.shade400, Colors.red.shade400];
      case GameType.sequence: return [Colors.blue.shade400, Colors.purple.shade400];
      case GameType.sorting:  return [Colors.green.shade400, Colors.teal.shade400];
      case GameType.mixing:   return [Colors.deepOrange.shade400, Colors.amber.shade500];
    }
  }

  Future<void> _launchLevel(int level) async {
    final difficulty = level + 1;
    Widget page;
    switch (widget.gameType) {
      case GameType.match:
        page = ColorMatchGamePage(startLevel: level, startDifficulty: difficulty);
        break;
      case GameType.sequence:
        page = ColorSequenceGamePage(startLevel: level, startDifficulty: difficulty);
        break;
      case GameType.sorting:
        page = ColorSortingGamePage(startLevel: level, startDifficulty: difficulty);
        break;
      case GameType.mixing:
        page = ColorMixingGamePage(startLevel: level, startDifficulty: difficulty);
        break;
    }

    final stars = await Navigator.push<int>(
      context,
      MaterialPageRoute(builder: (_) => page),
    );

    if (stars != null) {
      GameProgress.setStars(_gameKey, level, stars);
      setState(() {});
      _loadStickers();

      final allDone = List.generate(GameProgress.totalLevels, (i) => i)
          .every((i) => GameProgress.getStars(_gameKey, i) >= 1);
      if (allDone && mounted) _showAllLevelsCompleted();
    }
  }

  void _showAllLevelsCompleted() {
    final colors = _themeColors;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(32)),
        child: Container(
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [const Color(0xFF1A1A2E), const Color(0xFF16213E)],
            ),
            borderRadius: BorderRadius.circular(32),
            border: Border.all(color: colors[0].withValues(alpha: 0.50), width: 1.5),
            boxShadow: [
              BoxShadow(color: colors[0].withValues(alpha: 0.35), blurRadius: 32, spreadRadius: 2),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('🏆', style: TextStyle(fontSize: 80)),
              const SizedBox(height: 12),
              Text(
                AppTranslations.t('colour_all_levels_done'),
                style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              Text(
                '${AppTranslations.t('colour_finished_levels')} $_gameTitle!\n${AppTranslations.t('colour_superstar')}',
                style: TextStyle(fontSize: 16, color: Colors.white.withValues(alpha: 0.75), fontWeight: FontWeight.w500),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (_) => const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 3),
                  child: Icon(Icons.star_rounded, color: Colors.amber, size: 38),
                )),
              ),
              const SizedBox(height: 28),
              // Play Again – filled
              SizedBox(
                width: double.infinity,
                child: GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 52),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: colors),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [BoxShadow(color: colors[0].withValues(alpha: 0.40), blurRadius: 14, offset: const Offset(0, 5))],
                    ),
                    child: Center(
                      child: Text(AppTranslations.t('colour_play_again'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              // Home – outlined
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    Navigator.pop(context);
                  },
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(color: colors[0].withValues(alpha: 0.60), width: 1.5),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    minimumSize: const Size(double.infinity, 52),
                  ),
                  child: Text(AppTranslations.t('colour_home'), style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: colors[0])),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = _themeColors;

    return Scaffold(
      body: Stack(
        children: [
          // ── Gradient background ──────────────────────────────────────────
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    colors[0].withValues(alpha: 0.55),
                    colors[1].withValues(alpha: 0.55),
                  ],
                ),
              ),
            ),
          ),

          // ── Floating decorations (clouds, stars, bubbles) ────────────────
          const Positioned.fill(child: _FloatingDecorations()),

          // ── Main UI ──────────────────────────────────────────────────────
          SafeArea(
            child: Column(
              children: [
                // Header bar – dark semi-transparent
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.30),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.15), width: 1),
                    ),
                    child: Row(
                      children: [
                        // Back button – circular
                        GestureDetector(
                          onTap: () => Navigator.pop(context),
                          child: Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white.withValues(alpha: 0.15),
                              border: Border.all(color: Colors.white.withValues(alpha: 0.25), width: 1),
                            ),
                            child: const Icon(Icons.arrow_back_ios_rounded, color: Colors.white, size: 18),
                          ),
                        ),
                        const SizedBox(width: 12),
                        // Game emoji + title
                        Text(_gameEmoji, style: const TextStyle(fontSize: 26)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _gameTitle,
                            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        // "Choose level" badge
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: colors[0].withValues(alpha: 0.30),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: colors[0].withValues(alpha: 0.50), width: 1),
                          ),
                          child: Text(
                            AppTranslations.t('colour_pick_level'),
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: colors[0]),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),

                // Level path
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                    child: _LevelPath(
                      gameKey: _gameKey,
                      themeColors: colors,
                      onLevelTap: _launchLevel,
                      stickers: _stickers,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Floating decorations ─────────────────────────────────────────────────────

class _DecoItem {
  final double x, y;
  final String emoji;
  final double size;
  final int ms;
  const _DecoItem(this.x, this.y, this.emoji, this.size, this.ms);
}

class _FloatingDecorations extends StatefulWidget {
  const _FloatingDecorations();

  @override
  State<_FloatingDecorations> createState() => _FloatingDecorationsState();
}

class _FloatingDecorationsState extends State<_FloatingDecorations>
    with TickerProviderStateMixin {
  static const _items = [
    _DecoItem(0.06, 0.06, '☁️', 44, 2200),
    _DecoItem(0.80, 0.13, '⭐', 26, 1800),
    _DecoItem(0.10, 0.38, '✨', 22, 1600),
    _DecoItem(0.76, 0.35, '☁️', 52, 2400),
    _DecoItem(0.04, 0.62, '💫', 24, 1500),
    _DecoItem(0.86, 0.58, '⭐', 20, 2000),
    _DecoItem(0.42, 0.78, '☁️', 36, 1900),
    _DecoItem(0.68, 0.88, '✨', 18, 1700),
    _DecoItem(0.52, 0.22, '🌟', 20, 1400),
    _DecoItem(0.28, 0.55, '💨', 28, 2100),
  ];

  late final List<AnimationController> _ctrls;
  late final List<Animation<double>> _anims;

  @override
  void initState() {
    super.initState();
    _ctrls = List.generate(_items.length, (i) {
      return AnimationController(
        vsync: this,
        duration: Duration(milliseconds: _items[i].ms),
      )
        ..value = i / _items.length
        ..repeat(reverse: true);
    });
    _anims = _ctrls.map((c) =>
      Tween<double>(begin: -10, end: 10)
          .animate(CurvedAnimation(parent: c, curve: Curves.easeInOut)),
    ).toList();
  }

  @override
  void dispose() {
    for (final c in _ctrls) { c.dispose(); }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (_, constraints) {
      return Stack(
        children: List.generate(_items.length, (i) {
          final item = _items[i];
          return AnimatedBuilder(
            animation: _anims[i],
            builder: (_, __) => Positioned(
              left: item.x * constraints.maxWidth,
              top: item.y * constraints.maxHeight + _anims[i].value,
              child: Opacity(
                opacity: 0.50,
                child: Text(item.emoji, style: TextStyle(fontSize: item.size)),
              ),
            ),
          );
        }),
      );
    });
  }
}

// ── Level path ────────────────────────────────────────────────────────────────

class _LevelPath extends StatelessWidget {
  final String gameKey;
  final List<Color> themeColors;
  final void Function(int level) onLevelTap;
  final List<Map<String, String>> stickers;

  const _LevelPath({
    required this.gameKey,
    required this.themeColors,
    required this.onLevelTap,
    required this.stickers,
  });

  // Cubic bezier point at parameter t
  static double _bzPt(double p0, double p1, double p2, double p3, double t) {
    final mt = 1.0 - t;
    return mt * mt * mt * p0 +
        3 * mt * mt * t * p1 +
        3 * mt * t * t * p2 +
        t * t * t * p3;
  }

  // Round-robin: segment i gets stickers at indices i, i+4, i+8, …
  List<Map<String, String>> _stickersForSegment(int segIndex) {
    const numSegs = GameProgress.totalLevels - 1; // = 4
    return [
      for (int j = segIndex; j < stickers.length; j += numSegs) stickers[j],
    ];
  }

  @override
  Widget build(BuildContext context) {
    const total = GameProgress.totalLevels;
    const segH = 110.0;
    final items = <Widget>[];

    for (int i = 0; i < total; i++) {
      final stars = GameProgress.getStars(gameKey, i);
      final unlocked = GameProgress.isLevelUnlocked(gameKey, i);
      final alignRight = i % 2 == 0;

      items.add(
        Align(
          alignment: alignRight ? Alignment.centerRight : Alignment.centerLeft,
          child: _LevelNode(
            level: i + 1,
            stars: stars,
            unlocked: unlocked,
            themeColors: themeColors,
            onTap: unlocked ? () => onLevelTap(i) : null,
          ),
        ),
      );

      if (i < total - 1) {
        final nextUnlocked = GameProgress.isLevelUnlocked(gameKey, i + 1);
        final segStickers = _stickersForSegment(i);
        final pathColor = nextUnlocked
            ? themeColors[0]
            : Colors.white.withValues(alpha: 0.25);

        items.add(
          SizedBox(
            height: segH,
            child: LayoutBuilder(builder: (ctx, constraints) {
              final w = constraints.maxWidth;
              final startX = alignRight ? w - 44.0 : 44.0;
              final endX   = alignRight ? 44.0 : w - 44.0;
              // Bezier control points (same as _CurvedPathPainter)
              final cp1x = startX; const cp1y = segH * 0.4;
              final cp2x = endX;   const cp2y = segH * 0.6;

              final n = segStickers.length;
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  // Path
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _CurvedPathPainter(fromRight: alignRight, color: pathColor),
                    ),
                  ),
                  // Stickers placed exactly on the bezier curve
                  ...List.generate(n, (idx) {
                    // Spread t evenly between 0.15 and 0.85
                    final t = 0.15 + ((idx + 1) / (n + 1)) * 0.70;
                    final sx = _bzPt(startX, cp1x, cp2x, endX,  t) - 20;
                    final sy = _bzPt(0,       cp1y, cp2y, segH, t) - 20;
                    return Positioned(
                      left: sx,
                      top: sy,
                      child: _StickerBubble(sticker: segStickers[idx]),
                    );
                  }),
                ],
              );
            }),
          ),
        );
      }
    }

    items.add(const SizedBox(height: 24));
    items.add(_legend());

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: items,
    );
  }

  Widget _legend() {
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.85),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.star, color: Colors.amber, size: 22),
            const SizedBox(width: 6),
            Text(
              AppTranslations.t('colour_unlock_hint'),
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.deepPurple),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Sticker bubble ────────────────────────────────────────────────────────────

class _StickerBubble extends StatelessWidget {
  final Map<String, String> sticker;
  const _StickerBubble({required this.sticker});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: sticker['name'] ?? '',
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFFFFE0F7), Color(0xFFE0F0FF)],
          ),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 2.5),
          boxShadow: [
            BoxShadow(
              color: Colors.pink.withValues(alpha: 0.45),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Center(
          child: Text(sticker['emoji'] ?? '🌟', style: const TextStyle(fontSize: 22)),
        ),
      ),
    );
  }
}

// ── Level node ────────────────────────────────────────────────────────────────

class _LevelNode extends StatefulWidget {
  final int level;
  final int stars;
  final bool unlocked;
  final List<Color> themeColors;
  final VoidCallback? onTap;

  const _LevelNode({
    required this.level,
    required this.stars,
    required this.unlocked,
    required this.themeColors,
    required this.onTap,
  });

  @override
  State<_LevelNode> createState() => _LevelNodeState();
}

class _LevelNodeState extends State<_LevelNode>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    if (widget.unlocked && widget.stars == 0) {
      _pulse.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isActive = widget.unlocked && widget.stars == 0;

    return GestureDetector(
      onTap: widget.onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Stars
          Row(
            mainAxisSize: MainAxisSize.min,
            children: List.generate(3, (i) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Icon(
                i < widget.stars ? Icons.star_rounded : Icons.star_outline_rounded,
                color: i < widget.stars ? Colors.amber : Colors.white54,
                size: 26,
              ),
            )),
          ),
          const SizedBox(height: 6),

          // Level circle – min 70×70
          AnimatedBuilder(
            animation: _pulse,
            builder: (_, child) {
              final scale = isActive ? 1.0 + _pulse.value * 0.10 : 1.0;
              return Transform.scale(scale: scale, child: child);
            },
            child: Container(
              width: 82,
              height: 82,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: widget.unlocked
                    ? LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: widget.themeColors,
                      )
                    : null,
                color: widget.unlocked ? null : Colors.grey.shade600,
                boxShadow: [
                  BoxShadow(
                    color: widget.unlocked
                        ? widget.themeColors[0].withValues(alpha: 0.65)
                        : Colors.black.withValues(alpha: 0.25),
                    blurRadius: isActive ? 24 : 14,
                    spreadRadius: isActive ? 3 : 0,
                    offset: const Offset(0, 6),
                  ),
                ],
                border: Border.all(
                  color: widget.unlocked ? Colors.white : Colors.white.withValues(alpha: 0.30),
                  width: 4,
                ),
              ),
              child: Center(
                child: widget.unlocked
                    ? Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text('${widget.level}', style: const TextStyle(fontSize: 30, fontWeight: FontWeight.bold, color: Colors.white)),
                          Text('LVL', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white.withValues(alpha: 0.85))),
                        ],
                      )
                    : const Icon(Icons.lock_rounded, color: Colors.white54, size: 32),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Curved dashed path ────────────────────────────────────────────────────────

class _CurvedPathPainter extends CustomPainter {
  final bool fromRight;
  final Color color;
  const _CurvedPathPainter({required this.fromRight, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 8
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final startX = fromRight ? size.width - 44.0 : 44.0;
    final endX   = fromRight ? 44.0 : size.width - 44.0;

    final path = Path()
      ..moveTo(startX, 0)
      ..cubicTo(
        startX, size.height * 0.4,
        endX,   size.height * 0.6,
        endX,   size.height,
      );

    final metrics = path.computeMetrics().first;
    final totalLen = metrics.length;
    double dist = 0;
    bool draw = true;
    const dash = 18.0;
    const gap = 10.0;

    while (dist < totalLen) {
      final seg = draw ? dash : gap;
      final end = (dist + seg).clamp(0.0, totalLen);
      if (draw) {
        final t0 = metrics.getTangentForOffset(dist)!;
        final t1 = metrics.getTangentForOffset(end)!;
        canvas.drawLine(t0.position, t1.position, paint);
      }
      dist += seg;
      draw = !draw;
    }
  }

  @override
  bool shouldRepaint(_CurvedPathPainter old) =>
      old.fromRight != fromRight || old.color != color;
}
