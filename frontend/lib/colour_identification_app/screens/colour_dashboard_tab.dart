import 'package:flutter/material.dart';
import '../services/progress_service.dart';
import '../../dyslexia_app/services/app_translations.dart';
import '../../dyslexia_app/services/language_notifier.dart';

/// Reads colour-game progress directly from the local [ProgressService] cache,
/// which is backed by SharedPreferences.  No external API call is required.
class ColourDashboardTab extends StatefulWidget {
  final bool isEmbed;
  const ColourDashboardTab({super.key, this.isEmbed = false});

  @override
  State<ColourDashboardTab> createState() => _ColourDashboardTabState();
}

class _ColourDashboardTabState extends State<ColourDashboardTab> {
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    LanguageNotifier.instance.addListener(_onLangChanged);
    _loadData();
  }

  void _onLangChanged() { if (mounted) setState(() {}); }

  @override
  void dispose() {
    LanguageNotifier.instance.removeListener(_onLangChanged);
    super.dispose();
  }

  Future<void> _loadData() async {
    // Ensure the service is initialised (loads from SharedPreferences).
    await ProgressService.init();
    if (mounted) setState(() => _isLoading = false);
  }

  // ── helpers ────────────────────────────────────────────────────────────

  /// Total stars earned across all levels for [gameKey].
  int _totalStars(String gameKey) {
    int total = 0;
    for (int i = 0; i < ProgressService.totalLevels; i++) {
      total += ProgressService.getStars(gameKey, i);
    }
    return total;
  }

  /// Number of levels completed (>=1 star) for [gameKey].
  int _levelsCompleted(String gameKey) {
    int count = 0;
    for (int i = 0; i < ProgressService.totalLevels; i++) {
      if (ProgressService.getStars(gameKey, i) > 0) count++;
    }
    return count;
  }

  /// Overall star score (0-100) for a game, normalised for display.
  double _gameScore(String gameKey) {
    const maxStarsPerLevel = 3;
    const maxTotal = maxStarsPerLevel * ProgressService.totalLevels;
    return _totalStars(gameKey) / maxTotal;
  }

  /// Overall score across all four games, 0-100.
  double _overallScore() {
    const games = ['match', 'sequence', 'sorting', 'mixing'];
    double sum = 0;
    for (final g in games) sum += _gameScore(g);
    return (sum / games.length) * 100;
  }

  // ── build ──────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(
          child: CircularProgressIndicator(color: Colors.purpleAccent));
    }

    const games = ['match', 'sequence', 'sorting', 'mixing'];
    final bool hasAnyData =
        games.any((g) => _levelsCompleted(g) > 0);

    return Container(
      color: const Color(0xFFF9FAFB),
      child: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          if (!widget.isEmbed)
            SliverAppBar(
              title: Text(
                AppTranslations.t('colour_dash_title'),
                style: const TextStyle(color: Colors.black87),
              ),
              backgroundColor: Colors.white,
              elevation: 0,
              iconTheme: const IconThemeData(color: Colors.black87),
            ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    AppTranslations.t('colour_dash_stats'),
                    style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1F2937)),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    AppTranslations.t('colour_dash_desc'),
                    style: const TextStyle(fontSize: 14, color: Color(0xFF6B7280)),
                  ),
                  const SizedBox(height: 24),
                  if (!hasAnyData)
                    _buildEmptyState()
                  else ...[
                    _buildOverviewCard(),
                    const SizedBox(height: 20),
                    _buildGameGrid(),
                    const SizedBox(height: 20),
                    _buildLevelBreakdown(),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha((0.04 * 255).round()),
              blurRadius: 16,
              offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        children: [
          Icon(Icons.palette_rounded,
              size: 64, color: Colors.purple.shade200),
          const SizedBox(height: 16),
          Text(
            AppTranslations.t('colour_no_data'),
            style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.black87),
          ),
          const SizedBox(height: 8),
          Text(
            AppTranslations.t('colour_no_data_desc'),
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.black54),
          ),
        ],
      ),
    );
  }

  Widget _buildOverviewCard() {
    final overall = _overallScore();
    int totalStars = 0;
    int totalCompleted = 0;
    for (final g in ['match', 'sequence', 'sorting', 'mixing']) {
      totalStars     += _totalStars(g);
      totalCompleted += _levelsCompleted(g);
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF5E35B1), Color(0xFFC084FC)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
            BoxShadow(
              color: Colors.purple.withAlpha((0.3 * 255).round()),
              blurRadius: 14,
              offset: const Offset(0, 6)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppTranslations.t('colour_overall'),
            style: const TextStyle(
                color: Colors.white70,
                fontSize: 14,
                fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _overviewMetric(
                  Icons.star_rounded, '$totalStars', AppTranslations.t('colour_stars_label')),
              _overviewMetric(
                  Icons.lock_open_rounded, '$totalCompleted', AppTranslations.t('colour_levels_done')),
              _overviewMetric(
                  Icons.timeline_rounded,
                  '${overall.toStringAsFixed(0)}%',
                  AppTranslations.t('colour_score')),
            ],
          ),
        ],
      ),
    );
  }

  Widget _overviewMetric(IconData icon, String value, String label) {
    return Column(
      children: [
        Icon(icon, color: Colors.white, size: 26),
        const SizedBox(height: 6),
        Text(value,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold)),
        const SizedBox(height: 2),
        Text(label,
            style: const TextStyle(color: Colors.white70, fontSize: 11)),
      ],
    );
  }

  Widget _buildGameGrid() {
    final gameInfo = [
      ('match',    AppTranslations.t('colour_match_title'),   Icons.dashboard_customize_rounded, Colors.blue),
      ('sequence', AppTranslations.t('colour_same_title'),    Icons.search_rounded,              Colors.teal),
      ('sorting',  AppTranslations.t('colour_sorting_title'), Icons.sort_rounded,                Colors.orange),
      ('mixing',   AppTranslations.t('colour_mixing_title'),  Icons.color_lens_rounded,          Colors.purple),
    ];

    return Column(
      children: [
        Row(
          children: [
            Expanded(child: _buildGameCard(gameInfo[0].$1, gameInfo[0].$2,
                gameInfo[0].$3, gameInfo[0].$4 as MaterialColor)),
            const SizedBox(width: 16),
            Expanded(child: _buildGameCard(gameInfo[1].$1, gameInfo[1].$2,
                gameInfo[1].$3, gameInfo[1].$4 as MaterialColor)),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(child: _buildGameCard(gameInfo[2].$1, gameInfo[2].$2,
                gameInfo[2].$3, gameInfo[2].$4 as MaterialColor)),
            const SizedBox(width: 16),
            Expanded(child: _buildGameCard(gameInfo[3].$1, gameInfo[3].$2,
                gameInfo[3].$3, gameInfo[3].$4 as MaterialColor)),
          ],
        ),
      ],
    );
  }

  Widget _buildGameCard(
      String key, String title, IconData icon, MaterialColor color) {
    final stars     = _totalStars(key);
    final completed = _levelsCompleted(key);
    final score     = _gameScore(key);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
            BoxShadow(
              color: Colors.black.withAlpha((0.04 * 255).round()),
              blurRadius: 14,
              offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: color.shade50,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color.shade600, size: 26),
          ),
          const SizedBox(height: 12),
          Text(title,
              style: const TextStyle(
                  color: Colors.black54,
                  fontSize: 12,
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '$stars',
                style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: color.shade700),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 4.0, left: 3.0),
                child: Text(
                  '/ ${3 * ProgressService.totalLevels} \u2605',
                  style: const TextStyle(
                      color: Colors.black38, fontSize: 11),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '$completed / ${ProgressService.totalLevels} levels',
            style: const TextStyle(color: Colors.black38, fontSize: 11),
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: score,
              backgroundColor: color.shade50,
              valueColor: AlwaysStoppedAnimation<Color>(color.shade400),
              minHeight: 6,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLevelBreakdown() {
    final games = [
      ('match',    AppTranslations.t('colour_match_title'),   const Color(0xFF1565C0)),
      ('sequence', AppTranslations.t('colour_same_title'),    const Color(0xFF00695C)),
      ('sorting',  AppTranslations.t('colour_sorting_title'), const Color(0xFFE65100)),
      ('mixing',   AppTranslations.t('colour_mixing_title'),  const Color(0xFF6A1B9A)),
    ];

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
              color: Colors.black12, blurRadius: 8, offset: Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppTranslations.t('colour_level_progress'),
            style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1F2937)),
          ),
          const SizedBox(height: 16),
          ...games.map((g) => Padding(
                padding: const EdgeInsets.only(bottom: 14.0),
                child: _buildGameLevelRow(g.$1, g.$2, g.$3),
              )),
        ],
      ),
    );
  }

  Widget _buildGameLevelRow(String key, String title, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title,
            style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13,
                color: color)),
        const SizedBox(height: 6),
        Row(
          children: List.generate(ProgressService.totalLevels, (i) {
            final stars = ProgressService.getStars(key, i);
            return Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2.0),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(3, (s) => Icon(
                        s < stars ? Icons.star_rounded : Icons.star_outline_rounded,
                        color: s < stars ? Colors.amber : Colors.grey.shade300,
                        size: 12,
                      )),
                    ),
                    const SizedBox(height: 3),
                    Container(
                      height: 6,
                      decoration: BoxDecoration(
                        color: stars > 0 ? color.withAlpha((0.7 * 255).round()) : Colors.grey.shade200,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'L${i + 1}',
                      style: TextStyle(
                          fontSize: 9,
                          color: stars > 0 ? color : Colors.grey.shade400,
                          fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
            );
          }),
        ),
      ],
    );
  }
}
