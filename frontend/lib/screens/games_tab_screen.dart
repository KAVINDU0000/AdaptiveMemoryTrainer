import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../dyslexia_app/services/language_notifier.dart';
import '../dyslexia_app/services/app_translations.dart';
import 'home_screen.dart';
import '../dyslexia_app/screens/colour coordination_home_screen.dart' as dyslexia_home;
import '../colour_identification_app/main.dart' as colour_id;
import '../motor_coordination/app.dart' as motor_coordination;
import '../services/assessment_service.dart';
import 'assessment_game1_screen.dart';

// ─── Design tokens ────────────────────────────────────────────────────────────
const _kPrimary = Color(0xFF5C35D4);
const _kTextDark = Color(0xFF1A1A2E);
const _kTextMid = Color(0xFF5A5A7A);

// ─── Game descriptor ──────────────────────────────────────────────────────────
class _Game {
  final String id;
  final String title;
  final String description;
  final IconData icon;
  final List<Color> gradient;
  final String tag;
  final VoidCallback onTap;

  _Game({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.gradient,
    required this.tag,
    required this.onTap,
  });
}

// ─── Games Tab ────────────────────────────────────────────────────────────────
class GamesTabScreen extends StatefulWidget {
  final String? disability;

  const GamesTabScreen({super.key, this.disability});

  @override
  State<GamesTabScreen> createState() => _GamesTabScreenState();
}

class _GamesTabScreenState extends State<GamesTabScreen> {
  List<_Game> _orderedGames = [];

  @override
  void initState() {
    super.initState();
    LanguageNotifier.instance.addListener(_onLangChanged);
  }

  void _onLangChanged() { if (mounted) setState(() {}); }

  @override
  void dispose() {
    LanguageNotifier.instance.removeListener(_onLangChanged);
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _orderedGames = _buildOrderedGames();
  }

  @override
  void didUpdateWidget(GamesTabScreen old) {
    super.didUpdateWidget(old);
    if (old.disability != widget.disability) {
      setState(() => _orderedGames = _buildOrderedGames());
    }
  }

  List<_Game> _buildOrderedGames() {
    final games = _allGames(context);
    if (widget.disability == null) return games;

    // Order: weakest area first, then remaining in default order
    final orderMap = <String, List<String>>{
      'memory':  ['memory', 'reading', 'motor', 'colour'],
      'reading': ['reading', 'memory', 'motor', 'colour'],
      'motor':   ['motor', 'memory', 'reading', 'colour'],
      'colour':  ['colour', 'memory', 'reading', 'motor'],
    };

    final order = orderMap[widget.disability] ?? ['memory', 'reading', 'motor', 'colour'];
    final gamesById = {for (final g in games) g.id: g};
    return order.map((id) => gamesById[id]!).toList();
  }

  List<_Game> _allGames(BuildContext ctx) {
    return [
      _Game(
        id: 'memory',
        title: AppTranslations.t('game_memory_title'),
        description: AppTranslations.t('game_memory_desc'),
        icon: Icons.psychology_rounded,
        gradient: const [Color(0xFFD63384), Color(0xFFEC407A)],
        tag: AppTranslations.t('game_memory_tag'),
        onTap: () => Navigator.push(
          ctx,
          MaterialPageRoute(builder: (_) => const HomeScreen()),
        ),
      ),
      _Game(
        id: 'reading',
        title: AppTranslations.t('game_reading_title'),
        description: AppTranslations.t('game_reading_desc'),
        icon: Icons.menu_book_rounded,
        gradient: const [Color(0xFF00897B), Color(0xFF26A69A)],
        tag: AppTranslations.t('game_reading_tag'),
        onTap: () => Navigator.push(
          ctx,
          MaterialPageRoute(builder: (_) => const dyslexia_home.HomeScreen()),
        ),
      ),
      _Game(
        id: 'motor',
        title: AppTranslations.t('game_motor_title'),
        description: AppTranslations.t('game_motor_desc'),
        icon: Icons.edit_rounded,
        gradient: const [Color(0xFFE65100), Color(0xFFFB8C00)],
        tag: AppTranslations.t('game_motor_tag'),
        onTap: () => Navigator.push(
          ctx,
          MaterialPageRoute(
            builder: (_) =>
                const ProviderScope(child: motor_coordination.App()),
          ),
        ),
      ),
      _Game(
        id: 'colour',
        title: AppTranslations.t('game_colour_title'),
        description: AppTranslations.t('game_colour_desc'),
        icon: Icons.palette_rounded,
        gradient: const [Color(0xFF5E35B1), Color(0xFF7E57C2)],
        tag: AppTranslations.t('game_colour_tag'),
        onTap: () => Navigator.push(
          ctx,
          MaterialPageRoute(builder: (_) => const colour_id.HomePage()),
        ),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    _orderedGames = _buildOrderedGames();

    return Column(
      children: [
        _buildHeader(),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 20),
                if (widget.disability != null) _buildDisabilityBadge(),
                const SizedBox(height: 20),
                _buildGamesTitle(),
                const SizedBox(height: 16),
                ..._buildGameCards(),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ── Header ────────────────────────────────────────────────────────────────────

  Widget _buildHeader() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF3B1FA0), Color(0xFF7C5CE6)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(36)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: const BoxDecoration(
                      color: Color(0xFFB39DDB),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    AppTranslations.t('your_games_header'),
                    style: TextStyle(
                      color: Color(0xFFD1C4E9),
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.8,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                AppTranslations.t('training_games'),
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                widget.disability != null
                    ? AppTranslations.t('personalized_subtitle')
                    : AppTranslations.t('assessment_subtitle'),
                style: const TextStyle(
                  color: Color(0xFFCBB8FF),
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Disability badge ──────────────────────────────────────────────────────────

  Widget _buildDisabilityBadge() {
    final d = widget.disability!;
    final label = AssessmentService.disabilityLabel(d);
    final desc = AssessmentService.disabilityDescription(d);

    final badgeColors = <String, List<Color>>{
      'memory':  [const Color(0xFFD63384), const Color(0xFFEC407A)],
      'reading': [const Color(0xFF00897B), const Color(0xFF26A69A)],
      'motor':   [const Color(0xFFE65100), const Color(0xFFFB8C00)],
      'colour':  [const Color(0xFF5E35B1), const Color(0xFF7E57C2)],
    };
    final colors = badgeColors[d] ?? [_kPrimary, const Color(0xFF7C5CE6)];

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: colors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: colors.first.withValues(alpha: 0.3),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.tips_and_updates_rounded,
                color: Colors.white, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${AppTranslations.t('focus_area')} $label',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  desc,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Games list ────────────────────────────────────────────────────────────────

  Widget _buildGamesTitle() {
    return Row(
      children: [
        Text(
          AppTranslations.t('game_order'),
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: _kTextDark,
          ),
        ),
        const Spacer(),
        if (widget.disability == null)
          GestureDetector(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AssessmentGame1Screen()),
            ),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: _kPrimary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                AppTranslations.t('take_assessment'),
                style: TextStyle(
                  color: _kPrimary,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
      ],
    );
  }

  List<Widget> _buildGameCards() {
    final rankLabels = [
      AppTranslations.t('rank_1'),
      AppTranslations.t('rank_2'),
      AppTranslations.t('rank_3'),
      AppTranslations.t('rank_4'),
    ];
    const rankColors = [
      Color(0xFFFFAB00), // Gold
      Color(0xFF9E9E9E), // Silver
      Color(0xFFFF7043), // Bronze
      Color(0xFF42A5F5), // Blue
    ];

    return List.generate(_orderedGames.length, (i) {
      final g = _orderedGames[i];
      final isFirst = i == 0 && widget.disability != null;
      return Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: GestureDetector(
          onTap: g.onTap,
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              boxShadow: [
                BoxShadow(
                  color: isFirst
                      ? g.gradient.first.withValues(alpha: 0.2)
                      : Colors.black.withValues(alpha: 0.05),
                  blurRadius: isFirst ? 18 : 10,
                  offset: const Offset(0, 4),
                ),
              ],
              border: isFirst
                  ? Border.all(
                      color: g.gradient.first.withValues(alpha: 0.5),
                      width: 1.5,
                    )
                  : null,
            ),
            child: Row(
              children: [
                // Rank badge + gradient icon panel
                Container(
                  width: 88,
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: g.gradient,
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(22),
                      bottomLeft: Radius.circular(22),
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(g.icon, color: Colors.white, size: 28),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 3),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.25),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          rankLabels[i],
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                // Content
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                g.title,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: _kTextDark,
                                ),
                              ),
                            ),
                            if (i == 0 && widget.disability != null)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 7, vertical: 3),
                                decoration: BoxDecoration(
                                  color: rankColors[0].withValues(alpha: 0.15),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  AppTranslations.t('priority_badge'),
                                  style: TextStyle(
                                    color: rankColors[0],
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          g.description,
                          style: const TextStyle(
                            fontSize: 12,
                            color: _kTextMid,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: g.gradient.first.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                g.tag,
                                style: TextStyle(
                                  color: g.gradient.first,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const Spacer(),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(colors: g.gradient),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    AppTranslations.t('play_btn'),
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  SizedBox(width: 3),
                                  Icon(Icons.arrow_forward_rounded,
                                      color: Colors.white, size: 12),
                                ],
                              ),
                            ),
                          ],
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
    });
  }
}
