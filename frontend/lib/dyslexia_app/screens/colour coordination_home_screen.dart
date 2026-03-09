import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:animated_text_kit/animated_text_kit.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'fluency_game_screen.dart';
import 'pronunciation_game_screen.dart';
import 'vocabulary_game_screen.dart';
import 'level_map_screen.dart';
import 'dashboard_screen.dart';
import '../services/api_service.dart';
import '../services/language_notifier.dart';
import '../services/app_translations.dart';
import '../models/level_progress.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  final ApiService _apiService = ApiService();
  bool _isConnected = false;
  bool _isChecking = true;
  int _streakDays = 1;
  int _totalStars = 0;
  int _tipIndex = 0;

  late final AnimationController _floatController;
  late final Animation<double> _floatAnimation;
  late final AnimationController _mascotController;
  late final Animation<double> _mascotAnimation;
  late final AnimationController _glowController;
  late final Animation<double> _glowAnimation;

  // ── Translated tips (rebuilds on language change) ──
  List<String> get _currentTips => [
        AppTranslations.t('tip_0'),
        AppTranslations.t('tip_1'),
        AppTranslations.t('tip_2'),
        AppTranslations.t('tip_3'),
        AppTranslations.t('tip_4'),
        AppTranslations.t('tip_5'),
      ];

  // ── Translated game configs ──
  List<Map<String, dynamic>> get _currentGames => [
        {
          'title': AppTranslations.t('game_fluency_title'),
          'description': AppTranslations.t('game_fluency_desc'),
          'icon': Icons.menu_book_rounded,
          'color': const Color(0xFF3B82F6),
          'secondaryColor': const Color(0xFF1D4ED8),
          'emoji': '📖',
          'bgEmoji': '📚',
          'tag': AppTranslations.t('game_fluency_tag'),
        },
        {
          'title': AppTranslations.t('game_pronunciation_title'),
          'description': AppTranslations.t('game_pronunciation_desc'),
          'icon': Icons.mic_rounded,
          'color': const Color(0xFF22C55E),
          'secondaryColor': const Color(0xFF15803D),
          'emoji': '🎤',
          'bgEmoji': '🗣️',
          'tag': AppTranslations.t('game_pronunciation_tag'),
        },
        {
          'title': AppTranslations.t('game_vocab_title'),
          'description': AppTranslations.t('game_vocab_desc'),
          'icon': Icons.psychology_rounded,
          'color': const Color(0xFFF97316),
          'secondaryColor': const Color(0xFFC2410C),
          'emoji': '🧠',
          'bgEmoji': '📝',
          'tag': AppTranslations.t('game_vocab_tag'),
        },
      ];

  @override
  void initState() {
    super.initState();
    LanguageNotifier.instance.addListener(_onLanguageChanged);
    _checkConnection();
    _loadStats();

    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200),
    )..repeat(reverse: true);
    _floatAnimation = Tween<double>(begin: -6.0, end: 6.0).animate(
      CurvedAnimation(parent: _floatController, curve: Curves.easeInOut),
    );

    _mascotController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    )..repeat(reverse: true);
    _mascotAnimation = Tween<double>(begin: -8.0, end: 8.0).animate(
      CurvedAnimation(parent: _mascotController, curve: Curves.easeInOut),
    );

    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);
    _glowAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _glowController, curve: Curves.easeInOut),
    );

    _scheduleTipRotation();
  }

  void _onLanguageChanged() {
    if (mounted) setState(() {});
  }

  void _scheduleTipRotation() {
    Future.delayed(const Duration(seconds: 4), () {
      if (!mounted) return;
      setState(() => _tipIndex = (_tipIndex + 1) % _currentTips.length);
      _scheduleTipRotation();
    });
  }

  Future<void> _loadStats() async {
    final prefs = await SharedPreferences.getInstance();
    final stars = await LevelProgress.getAllGamesTotalStars();
    if (mounted) {
      setState(() {
        _streakDays = prefs.getInt('streak_days') ?? 1;
        _totalStars = stars;
      });
    }
  }

  @override
  void dispose() {
    LanguageNotifier.instance.removeListener(_onLanguageChanged);
    _floatController.dispose();
    _mascotController.dispose();
    _glowController.dispose();
    super.dispose();
  }

  Future<void> _checkConnection() async {
    setState(() => _isChecking = true);
    final connected = await _apiService.checkConnection();
    if (!mounted) return;
    setState(() {
      _isConnected = connected;
      _isChecking = false;
    });
  }

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF6366F1),
              Color(0xFF8B5CF6),
              Color(0xFFD97AB8),
              Color(0xFFEC9878),
            ],
            stops: [0.0, 0.35, 0.70, 1.0],
          ),
        ),
        child: Stack(
          children: [
            _buildFloatingOrbs(),
            SafeArea(
              child: _isChecking ? _buildLoader() : _buildScrollContent(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildScrollContent() {
    final games = _currentGames;
    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 14),
                _buildTopBar(),
                const SizedBox(height: 22),
                _buildMascotHero(),
                const SizedBox(height: 18),
                _buildStatsRow(),
                const SizedBox(height: 18),
                const SizedBox(height: 24),
                _buildSectionLabel(
                  AppTranslations.t('learning_games'),
                  AppTranslations.t('activities'),
                ),
                const SizedBox(height: 14),
              ],
            ),
          ),
        ),

        // Staggered game cards
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          sliver: AnimationLimiter(
            child: SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) => AnimationConfiguration.staggeredList(
                  position: index,
                  duration: const Duration(milliseconds: 550),
                  delay: Duration(milliseconds: index * 110),
                  child: SlideAnimation(
                    verticalOffset: 50,
                    child: FadeInAnimation(
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: _GameCard(
                          game: games[index],
                          isEnabled: _isConnected,
                          onTap: () => _navigateTo(index),
                        ),
                      ),
                    ),
                  ),
                ),
                childCount: games.length,
              ),
            ),
          ),
        ),

        // Bottom section
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              children: [
                const SizedBox(height: 4),
                _buildTipBanner(),
                const SizedBox(height: 16),
                _buildFeatureBadges(),
                const SizedBox(height: 28),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ── Top Bar ────────────────────────────────────────────────────────────────

  Widget _buildTopBar() {
    return Row(
      children: [
        // Small inline icon — no box, saves space
        const Text('🧩', style: TextStyle(fontSize: 22)),
        const SizedBox(width: 8),
        // Title + subtitle — auto-scales to fit available space
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  AppTranslations.t('app_title'),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  AppTranslations.t('app_subtitle'),
                  style: const TextStyle(color: Colors.white70, fontSize: 11),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 6),
        // Compact language flag toggle
        ValueListenableBuilder<String>(
          valueListenable: LanguageNotifier.instance,
          builder: (_, lang, __) => _buildLanguageToggle(lang),
        ),
        const SizedBox(width: 6),
        GestureDetector(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const DashboardScreen()),
          ),
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withValues(alpha: 0.4), width: 1.5),
            ),
            child: const Icon(Icons.dashboard_rounded, color: Colors.white, size: 18),
          ),
        ),
        const SizedBox(width: 6),
        GestureDetector(
          onTap: _checkConnection,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 400),
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: _isConnected ? const Color(0xFF22C55E) : Colors.orange,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withValues(alpha: 0.5), width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: (_isConnected ? const Color(0xFF22C55E) : Colors.orange)
                      .withValues(alpha: 0.5),
                  blurRadius: 10,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: Icon(
              _isConnected ? Icons.wifi_rounded : Icons.wifi_off_rounded,
              color: Colors.white,
              size: 17,
            ),
          ),
        ),
      ],
    );
  }

  /// Compact flag-only segmented toggle
  Widget _buildLanguageToggle(String lang) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.3), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _flagOption(lang, 'en', '🇬🇧'),
          _flagOption(lang, 'si', '🇱🇰'),
        ],
      ),
    );
  }

  Widget _flagOption(String currentLang, String target, String flag) {
    final isActive = currentLang == target;
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        LanguageNotifier.instance.setLanguage(target);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        width: 28,
        height: 26,
        decoration: BoxDecoration(
          color: isActive ? Colors.white.withValues(alpha: 0.90) : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          boxShadow: isActive
              ? [BoxShadow(color: Colors.black.withValues(alpha: 0.10), blurRadius: 3)]
              : [],
        ),
        child: Center(
          child: Text(flag, style: const TextStyle(fontSize: 15)),
        ),
      ),
    );
  }

  // ── Mascot Hero ────────────────────────────────────────────────────────────

  Widget _buildMascotHero() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(22, 22, 16, 22),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(32),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.3),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Text side
          Expanded(
            flex: 5,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFD700).withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: const Color(0xFFFFD700).withValues(alpha: 0.5),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('⭐', style: TextStyle(fontSize: 11)),
                      const SizedBox(width: 5),
                      Text(
                        AppTranslations.t('hello_champ'),
                        style: const TextStyle(
                          color: Color(0xFFFFE066),
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                AnimatedTextKit(
                  key: ValueKey(LanguageNotifier.instance.value),
                  animatedTexts: [
                    TypewriterAnimatedText(
                      AppTranslations.t('ready_to_learn'),
                      textStyle: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        height: 1.25,
                      ),
                      speed: const Duration(milliseconds: 65),
                    ),
                  ],
                  totalRepeatCount: 1,
                ),
                const SizedBox(height: 8),
                Text(
                  AppTranslations.t('every_word'),
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.78),
                    fontSize: 13,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          // Animated mascot
          AnimatedBuilder(
            animation: _mascotAnimation,
            builder: (_, child) => Transform.translate(
              offset: Offset(0, _mascotAnimation.value),
              child: child,
            ),
            child: _buildOwlMascot(),
          ),
        ],
      ),
    );
  }

  Widget _buildOwlMascot() {
    return SizedBox(
      width: 112,
      height: 112,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Outer glow ring
          AnimatedBuilder(
            animation: _glowAnimation,
            builder: (_, __) => Container(
              width: 112,
              height: 112,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.white.withValues(
                      alpha: 0.08 + _glowAnimation.value * 0.12,
                    ),
                    blurRadius: 22 + _glowAnimation.value * 12,
                    spreadRadius: 4,
                  ),
                ],
              ),
            ),
          ),
          // Circle background
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  Colors.white.withValues(alpha: 0.28),
                  Colors.white.withValues(alpha: 0.1),
                ],
              ),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.4),
                width: 2,
              ),
            ),
          ),
          // Inner ring
          Container(
            width: 78,
            height: 78,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.15),
                width: 1,
              ),
            ),
          ),
          // Owl character
          const Text('🦉', style: TextStyle(fontSize: 46)),
          // Decorative sparkles
          const Positioned(
            top: 10,
            right: 12,
            child: Text('✨', style: TextStyle(fontSize: 13)),
          ),
          const Positioned(
            bottom: 12,
            left: 10,
            child: Text('⭐', style: TextStyle(fontSize: 11)),
          ),
        ],
      ),
    );
  }

  // ── Stats Row ──────────────────────────────────────────────────────────────

  Widget _buildStatsRow() {
    return Row(
      children: [
        _StatCard(
          emoji: '🔥',
          value: '$_streakDays',
          label: AppTranslations.t('day_streak'),
          glowColor: const Color(0xFFEF4444),
        ),
        const SizedBox(width: 10),
        _StatCard(
          emoji: '⭐',
          value: '$_totalStars',
          label: AppTranslations.t('stars_earned'),
          glowColor: const Color(0xFFEAB308),
        ),
        const SizedBox(width: 10),
        _StatCard(
          emoji: '🏆',
          value: AppTranslations.t('champ'),
          label: AppTranslations.t('your_rank'),
          glowColor: const Color(0xFF8B5CF6),
        ),
      ],
    );
  }

  // ── Section Label ──────────────────────────────────────────────────────────

  Widget _buildSectionLabel(String title, String badge) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 22,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(2),
            boxShadow: [
              BoxShadow(
                color: Colors.white.withValues(alpha: 0.6),
                blurRadius: 6,
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.3,
          ),
        ),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.3),
              width: 1,
            ),
          ),
          child: Text(
            badge,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.3,
            ),
          ),
        ),
      ],
    );
  }

  // ── Tip Banner ─────────────────────────────────────────────────────────────

  Widget _buildTipBanner() {
    final tips = _currentTips;
    final safeIndex = _tipIndex % tips.length;
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 500),
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.25),
            end: Offset.zero,
          ).animate(animation),
          child: child,
        ),
      ),
      child: Container(
        key: ValueKey('$safeIndex-${LanguageNotifier.instance.value}'),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.25),
            width: 1,
          ),
        ),
        child: Row(
          children: [
            const Text('💡', style: TextStyle(fontSize: 20)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppTranslations.t('tip_today'),
                    style: const TextStyle(
                      color: Color(0xFFFFE066),
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.4,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    tips[safeIndex],
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.9),
                      fontSize: 13,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            // Dot indicators
            Column(
              children: List.generate(tips.length, (i) {
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  margin: const EdgeInsets.symmetric(vertical: 2),
                  width: 4,
                  height: i == safeIndex ? 12 : 4,
                  decoration: BoxDecoration(
                    color: i == safeIndex
                        ? Colors.white
                        : Colors.white.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(2),
                  ),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }

  // ── Feature Badges ─────────────────────────────────────────────────────────

  Widget _buildFeatureBadges() {
    final badges = [
      ('🔤', AppTranslations.t('badge_font')),
      ('🎨', AppTranslations.t('badge_contrast')),
      ('🔊', AppTranslations.t('badge_audio')),
      ('🤖', AppTranslations.t('badge_ai')),
    ];
    return Row(
      children: badges
          .expand(
            (b) => [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 12,
                    horizontal: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.2),
                      width: 1,
                    ),
                  ),
                  child: Column(
                    children: [
                      Text(b.$1, style: const TextStyle(fontSize: 18)),
                      const SizedBox(height: 5),
                      Text(
                        b.$2,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.8),
                          fontSize: 9,
                          fontWeight: FontWeight.w600,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (b != badges.last) const SizedBox(width: 8),
            ],
          )
          .toList(),
    );
  }

  // ── Floating Orbs ──────────────────────────────────────────────────────────

  Widget _buildFloatingOrbs() {
    return AnimatedBuilder(
      animation: _floatAnimation,
      builder: (_, __) => Stack(
        children: [
          Positioned(
            top: -40 + _floatAnimation.value,
            right: -40,
            child: _orb(200, 0.07),
          ),
          Positioned(
            bottom: 80 - _floatAnimation.value,
            left: -60,
            child: _orb(240, 0.05),
          ),
          Positioned(
            top: 220 + _floatAnimation.value * 0.5,
            left: -30,
            child: _orb(130, 0.06),
          ),
          Positioned(
            top: 500 - _floatAnimation.value * 0.3,
            right: -50,
            child: _orb(180, 0.04),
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
          color: Colors.white.withValues(alpha: opacity),
        ),
      );

  Widget _buildLoader() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(color: Colors.white, strokeWidth: 3),
          const SizedBox(height: 16),
          Text(
            AppTranslations.t('connecting'),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  // ── Navigation ─────────────────────────────────────────────────────────────

  void _navigateTo(int index) {
    const configs = [
      {
        'gameKey': 'fluency',
        'gameEmoji': '📖',
        'accentColor': Color(0xFF3B82F6),
        'gradientColors': [
          Color(0xFFF5F3FF),
          Color(0xFFEDE9FE),
          Color(0xFFDDD6FE),
          Color(0xFFBFDBFE),
        ],
      },
      {
        'gameKey': 'pronunciation',
        'gameEmoji': '🎤',
        'accentColor': Color(0xFF22C55E),
        'gradientColors': [
          Color(0xFFEFFAF2),
          Color(0xFFD1FAE5),
          Color(0xFFA7F3D0),
          Color(0xFF6EE7B7),
        ],
      },
      {
        'gameKey': 'vocabulary',
        'gameEmoji': '🧠',
        'accentColor': Color(0xFFF97316),
        'gradientColors': [
          Color(0xFFFFF7ED),
          Color(0xFFFFEDD5),
          Color(0xFFFED7AA),
          Color(0xFFFDBA74),
        ],
      },
    ];

    final c = configs[index];
    // Game titles are translated at navigate time
    final gameTitles = [
      AppTranslations.t('game_fluency_title'),
      AppTranslations.t('game_pronunciation_title'),
      AppTranslations.t('game_vocab_title'),
    ];

    final screen = LevelMapScreen(
      gameKey: c['gameKey'] as String,
      gameTitle: gameTitles[index],
      gameEmoji: c['gameEmoji'] as String,
      accentColor: c['accentColor'] as Color,
      gradientColors: c['gradientColors'] as List<Color>,
      gameScreenBuilder: (level) {
        if (index == 0) return FluencyGameScreen(level: level);
        if (index == 1) return PronunciationGameScreen(level: level);
        return VocabularyGameScreen(level: level);
      },
    );

    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => screen,
        transitionsBuilder: (_, animation, __, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutExpo,
          );
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween(
                begin: const Offset(0.0, 0.06),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            ),
          );
        },
        transitionDuration: const Duration(milliseconds: 500),
      ),
    ).then((_) => _loadStats());
  }
}

// ── Stat Card ──────────────────────────────────────────────────────────────────

class _StatCard extends StatelessWidget {
  final String emoji;
  final String value;
  final String label;
  final Color glowColor;

  const _StatCard({
    required this.emoji,
    required this.value,
    required this.label,
    required this.glowColor,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.25),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: glowColor.withValues(alpha: 0.22),
              blurRadius: 14,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 22)),
            const SizedBox(height: 5),
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.72),
                fontSize: 10,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Animated Game Card ─────────────────────────────────────────────────────────

class _GameCard extends StatefulWidget {
  final Map<String, dynamic> game;
  final bool isEnabled;
  final VoidCallback onTap;

  const _GameCard({
    required this.game,
    required this.isEnabled,
    required this.onTap,
  });

  @override
  State<_GameCard> createState() => _GameCardState();
}

class _GameCardState extends State<_GameCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pressCtrl;
  late final Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();
    _pressCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 120),
      reverseDuration: const Duration(milliseconds: 200),
    );
    _scaleAnim = Tween<double>(begin: 1.0, end: 0.95).animate(
      CurvedAnimation(parent: _pressCtrl, curve: Curves.easeOut),
    );
  }

  @override
  void dispose() {
    _pressCtrl.dispose();
    super.dispose();
  }

  void _onTapDown(TapDownDetails _) {
    if (!widget.isEnabled) return;
    HapticFeedback.lightImpact();
    _pressCtrl.forward();
  }

  void _onTapUp(TapUpDetails _) {
    _pressCtrl.reverse().then((_) {
      if (mounted) widget.onTap();
    });
  }

  void _onTapCancel() => _pressCtrl.reverse();

  @override
  Widget build(BuildContext context) {
    final color = widget.game['color'] as Color;
    final secondaryColor = widget.game['secondaryColor'] as Color;
    final emoji = widget.game['emoji'] as String;
    final bgEmoji = widget.game['bgEmoji'] as String;
    final tag = widget.game['tag'] as String;

    return GestureDetector(
      onTapDown: _onTapDown,
      onTapUp: _onTapUp,
      onTapCancel: _onTapCancel,
      child: AnimatedBuilder(
        animation: _scaleAnim,
        builder: (_, child) =>
            Transform.scale(scale: _scaleAnim.value, child: child),
        child: AnimatedOpacity(
          opacity: widget.isEnabled ? 1.0 : 0.55,
          duration: const Duration(milliseconds: 300),
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [color, secondaryColor],
              ),
              borderRadius: BorderRadius.circular(26),
              boxShadow: [
                BoxShadow(
                  color: color.withValues(alpha: 0.5),
                  blurRadius: 22,
                  spreadRadius: 1,
                  offset: const Offset(0, 8),
                ),
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 6,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Stack(
              children: [
                // Background decorative emoji (large, faded)
                Positioned(
                  right: -8,
                  bottom: -8,
                  child: Text(
                    bgEmoji,
                    style: TextStyle(
                      fontSize: 84,
                      color: Colors.white.withValues(alpha: 0.07),
                    ),
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        // Emoji icon
                        Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.3),
                              width: 1.5,
                            ),
                          ),
                          child: Center(
                            child: Text(
                              emoji,
                              style: const TextStyle(fontSize: 28),
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        // Title + tag chip
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.22),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  tag,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 1.5,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                widget.game['title'] as String,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 19,
                                  fontWeight: FontWeight.bold,
                                  height: 1.1,
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Arrow button
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.35),
                              width: 1.5,
                            ),
                          ),
                          child: const Icon(
                            Icons.arrow_forward_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Container(
                      height: 1,
                      color: Colors.white.withValues(alpha: 0.18),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            widget.game['description'] as String,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.85),
                              fontSize: 13,
                              height: 1.4,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.25),
                              width: 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.layers_rounded,
                                color: Colors.white,
                                size: 13,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                AppTranslations.t('10_levels'),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
