import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:animated_text_kit/animated_text_kit.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:frontend/screens/dashboard_screen.dart';
import '../services/auth_service.dart';
import '../dyslexia_app/services/language_notifier.dart';
import '../dyslexia_app/services/app_translations.dart';
import 'login_screen.dart';
import 'cosmic_sequence_screen.dart';
import 'profile_screen.dart';
import 'grid_memory_matrix_screen.dart';
import 'heart_rate_screen.dart';
import 'morph_sequence_screen.dart';
import 'digit_memory_matrix_intro_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  int _tipIndex = 0;

  late final AnimationController _floatController;
  late final Animation<double> _floatAnimation;
  late final AnimationController _mascotController;
  late final Animation<double> _mascotAnimation;
  late final AnimationController _glowController;
  late final Animation<double> _glowAnimation;

  List<String> get _tips => [
    AppTranslations.t('mem_tip_brain_0'),
    AppTranslations.t('mem_tip_brain_1'),
    AppTranslations.t('mem_tip_brain_2'),
    AppTranslations.t('mem_tip_brain_3'),
    AppTranslations.t('mem_tip_brain_4'),
    AppTranslations.t('mem_tip_brain_5'),
  ];

  List<_GameData> get _games => [
    _GameData(
      title: AppTranslations.t('mem_cosmic_title'),
      description: AppTranslations.t('mem_cosmic_desc'),
      emoji: '✨',
      bgEmoji: '🌟',
      tag: AppTranslations.t('mem_cosmic_tag'),
      color: const Color(0xFF7C3AED),
      secondaryColor: const Color(0xFF5B21B6),
      gameIndex: 0,
    ),
    _GameData(
      title: AppTranslations.t('mem_grid_title_card'),
      description: AppTranslations.t('mem_grid_desc_card'),
      emoji: '🎯',
      bgEmoji: '🔲',
      tag: AppTranslations.t('mem_grid_tag_card'),
      color: const Color(0xFF16A34A),
      secondaryColor: const Color(0xFF15803D),
      gameIndex: 1,
    ),
    _GameData(
      title: AppTranslations.t('mem_morph_title_card'),
      description: AppTranslations.t('mem_morph_desc_card'),
      emoji: '🔄',
      bgEmoji: '🌀',
      tag: AppTranslations.t('mem_morph_tag_card'),
      color: const Color(0xFF0284C7),
      secondaryColor: const Color(0xFF0369A1),
      gameIndex: 2,
    ),
    _GameData(
      title: AppTranslations.t('mem_digit_title_card'),
      description: AppTranslations.t('mem_digit_desc_card'),
      emoji: '🔢',
      bgEmoji: '📊',
      tag: AppTranslations.t('mem_digit_tag_card'),
      color: const Color(0xFFEA580C),
      secondaryColor: const Color(0xFFC2410C),
      gameIndex: 3,
    ),
    _GameData(
      title: AppTranslations.t('mem_heart_title_card'),
      description: AppTranslations.t('mem_heart_desc_card'),
      emoji: '❤️',
      bgEmoji: '💓',
      tag: AppTranslations.t('mem_heart_tag_card'),
      color: const Color(0xFFDC2626),
      secondaryColor: const Color(0xFFB91C1C),
      gameIndex: 4,
    ),
    _GameData(
      title: AppTranslations.t('mem_dashboard_title_card'),
      description: AppTranslations.t('mem_dashboard_desc_card'),
      emoji: '🏆',
      bgEmoji: '📈',
      tag: AppTranslations.t('mem_dashboard_tag_card'),
      color: const Color(0xFF0D9488),
      secondaryColor: const Color(0xFF0F766E),
      gameIndex: 5,
    ),
  ];

  @override
  void initState() {
    super.initState();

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
    LanguageNotifier.instance.addListener(_onLangChanged);
  }

  void _onLangChanged() {
    if (mounted) setState(() {});
  }

  void _scheduleTipRotation() {
    Future.delayed(const Duration(seconds: 4), () {
      if (!mounted) return;
      setState(() => _tipIndex = (_tipIndex + 1) % _tips.length);
      _scheduleTipRotation();
    });
  }

  @override
  void dispose() {
    LanguageNotifier.instance.removeListener(_onLangChanged);
    _floatController.dispose();
    _mascotController.dispose();
    _glowController.dispose();
    super.dispose();
  }

  void _logout() async {
    await AuthService.logout();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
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
              Color(0xFF1E1B4B),
              Color(0xFF4C1D95),
              Color(0xFF6D28D9),
              Color(0xFF0F766E),
            ],
            stops: [0.0, 0.35, 0.70, 1.0],
          ),
        ),
        child: Stack(
          children: [
            _buildFloatingOrbs(),
            SafeArea(child: _buildScrollContent()),
          ],
        ),
      ),
    );
  }

  Widget _buildScrollContent() {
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
                const SizedBox(height: 24),
                _buildSectionLabel(AppTranslations.t('mem_home_section'), AppTranslations.t('mem_home_activities')),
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
                          game: _games[index],
                          onTap: () => _navigateTo(index),
                        ),
                      ),
                    ),
                  ),
                ),
                childCount: _games.length,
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
        const Text('🧠', style: TextStyle(fontSize: 22)),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppTranslations.t('mem_home_title'),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                AppTranslations.t('mem_home_subtitle'),
                style: const TextStyle(color: Colors.white70, fontSize: 11),
              ),
            ],
          ),
        ),
        const SizedBox(width: 6),
        GestureDetector(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const ProfileScreen()),
          ),
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.4),
                width: 1.5,
              ),
            ),
            child: const Icon(Icons.person_rounded, color: Colors.white, size: 18),
          ),
        ),
        const SizedBox(width: 6),
        GestureDetector(
          onTap: _logout,
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: Colors.redAccent.withValues(alpha: 0.3),
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.redAccent.withValues(alpha: 0.5),
                width: 1.5,
              ),
            ),
            child: const Icon(Icons.logout_rounded, color: Colors.white, size: 18),
          ),
        ),
        const SizedBox(width: 6),
        GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.4),
                width: 1.5,
              ),
            ),
            child: const Icon(Icons.home_rounded, color: Colors.white, size: 18),
          ),
        ),
      ],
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
          Expanded(
            flex: 5,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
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
                      const Text('🧠', style: TextStyle(fontSize: 11)),
                      const SizedBox(width: 5),
                      Text(
                        AppTranslations.t('mem_home_badge_label'),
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
                      AppTranslations.t('mem_home_hero_title'),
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
                  AppTranslations.t('mem_home_hero_subtitle'),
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
          AnimatedBuilder(
            animation: _mascotAnimation,
            builder: (_, child) => Transform.translate(
              offset: Offset(0, _mascotAnimation.value),
              child: child,
            ),
            child: _buildBrainMascot(),
          ),
        ],
      ),
    );
  }

  Widget _buildBrainMascot() {
    return SizedBox(
      width: 112,
      height: 112,
      child: Stack(
        alignment: Alignment.center,
        children: [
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
          const Text('🧠', style: TextStyle(fontSize: 46)),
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
        _StatChip(
          emoji: '🎮',
          value: '6',
          label: AppTranslations.t('mem_stat_mini_games'),
          glowColor: const Color(0xFF7C3AED),
        ),
        const SizedBox(width: 10),
        _StatChip(
          emoji: '🧩',
          value: AppTranslations.t('mem_stat_train_val'),
          label: AppTranslations.t('mem_stat_daily_goal'),
          glowColor: const Color(0xFF0D9488),
        ),
        const SizedBox(width: 10),
        _StatChip(
          emoji: '🏆',
          value: AppTranslations.t('mem_stat_best_val'),
          label: AppTranslations.t('mem_stat_streak'),
          glowColor: const Color(0xFFEAB308),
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
    final safeIndex = _tipIndex % _tips.length;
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
        key: ValueKey(safeIndex),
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
                    AppTranslations.t('mem_did_you_know'),
                    style: const TextStyle(
                      color: Color(0xFFFFE066),
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.4,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    _tips[safeIndex],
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
            Column(
              children: List.generate(_tips.length, (i) {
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
      ('🧠', AppTranslations.t('mem_feat_memory')),
      ('🎯', AppTranslations.t('mem_feat_pattern')),
      ('📊', AppTranslations.t('mem_feat_progress')),
      ('🏆', AppTranslations.t('mem_feat_achievements')),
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

  // ── Navigation ─────────────────────────────────────────────────────────────

  void _navigateTo(int index) {
    final screens = <Widget>[
      const CosmicSequenceScreen(),
      const GridMemoryMatrixScreen(),
      const MorphSequenceScreen(),
      const DigitMemoryMatrixIntroScreen(),
      const HeartRateScreen(),
      const DashboardScreen(),
    ];

    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => screens[index],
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
    );
  }
}

// ── Game Data ────────────────────────────────────────────────────────────────────

class _GameData {
  final String title, description, emoji, bgEmoji, tag;
  final Color color, secondaryColor;
  final int gameIndex;

  const _GameData({
    required this.title,
    required this.description,
    required this.emoji,
    required this.bgEmoji,
    required this.tag,
    required this.color,
    required this.secondaryColor,
    required this.gameIndex,
  });
}

// ── Stat Chip ────────────────────────────────────────────────────────────────────

class _StatChip extends StatelessWidget {
  final String emoji, value, label;
  final Color glowColor;

  const _StatChip({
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
          mainAxisSize: MainAxisSize.min,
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

// ── Game Card ────────────────────────────────────────────────────────────────────

class _GameCard extends StatefulWidget {
  final _GameData game;
  final VoidCallback onTap;

  const _GameCard({required this.game, required this.onTap});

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
    final g = widget.game;
    return GestureDetector(
      onTapDown: _onTapDown,
      onTapUp: _onTapUp,
      onTapCancel: _onTapCancel,
      child: AnimatedBuilder(
        animation: _scaleAnim,
        builder: (_, child) =>
            Transform.scale(scale: _scaleAnim.value, child: child),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [g.color, g.secondaryColor],
            ),
            borderRadius: BorderRadius.circular(26),
            boxShadow: [
              BoxShadow(
                color: g.color.withValues(alpha: 0.5),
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
              // Background decorative emoji
              Positioned(
                right: -8,
                bottom: -8,
                child: Text(
                  g.bgEmoji,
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
                            g.emoji,
                            style: const TextStyle(fontSize: 28),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      // Title + tag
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
                                g.tag,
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
                              g.title,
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
                  Text(
                    g.description,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.85),
                      fontSize: 13,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
