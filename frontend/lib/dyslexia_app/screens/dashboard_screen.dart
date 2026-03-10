import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';
import '../services/language_notifier.dart';
import '../services/app_translations.dart';
import 'leaderboard_screen.dart';

class DashboardScreen extends StatefulWidget {
  final bool isEmbed;
  const DashboardScreen({super.key, this.isEmbed = false});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final ApiService _api = ApiService();

  String _playerName = 'Player';
  bool _loading = true;
  Map<String, dynamic> _data = {};

  static const _gameKeys = ['fluency', 'pronunciation', 'vocabulary'];
  static const _gameColors = [Color(0xFF3B82F6), Color(0xFF22C55E), Color(0xFFF97316)];
  static const _gameIcons = [
    Icons.menu_book_rounded,
    Icons.mic_rounded,
    Icons.psychology_rounded,
  ];

  List<String> get _gameLabels => [
        AppTranslations.t('game_label_fluency'),
        AppTranslations.t('game_label_pronunciation'),
        AppTranslations.t('game_label_vocabulary'),
      ];

  @override
  void initState() {
    super.initState();
    LanguageNotifier.instance.addListener(_onLanguageChanged);
    _loadPlayerName();
  }

  void _onLanguageChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    LanguageNotifier.instance.removeListener(_onLanguageChanged);
    super.dispose();
  }

  Future<void> _loadPlayerName() async {
    final prefs = await SharedPreferences.getInstance();
    final name = prefs.getString('player_name') ?? 'Player';
    setState(() => _playerName = name);
    _fetchDashboard(name);
  }

  Future<void> _fetchDashboard(String name) async {
    setState(() => _loading = true);
    final data = await _api.getDashboard(name);
    if (mounted) {
      setState(() {
        _data = data;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        backgroundColor: const Color(0xFFF4F5F7),
        appBar: widget.isEmbed
            ? null
            : AppBar(
                title: const Text(
                  'Reading Progress',
                  style: TextStyle(
                      color: Color(0xFF2D3142), fontWeight: FontWeight.bold),
                ),
                backgroundColor: Colors.transparent,
                elevation: 0,
                iconTheme: const IconThemeData(color: Color(0xFF2D3142)),
              ),
        body: const Center(
            child: CircularProgressIndicator(color: Colors.indigoAccent)),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF4F5F7),
      appBar: widget.isEmbed
          ? null
          : AppBar(
              title: const Text(
                'Reading Progress',
                style: TextStyle(
                    color: Color(0xFF2D3142), fontWeight: FontWeight.bold),
              ),
              backgroundColor: Colors.transparent,
              elevation: 0,
              iconTheme: const IconThemeData(color: Color(0xFF2D3142)),
            ),
      body: RefreshIndicator(
        onRefresh: () => _fetchDashboard(_playerName),
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildGlobalOverview(),
              const SizedBox(height: 24),
              _buildSectionTitle(AppTranslations.t('game_progress')),
              _buildGameCards(),
              const SizedBox(height: 24),
              _buildSectionTitle(AppTranslations.t('recent_activity')),
              _buildRecentScores(),
              const SizedBox(height: 24),
              _buildLeaderboardButton(),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0, left: 4.0),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w800,
          color: Color(0xFF2D3142),
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildGlobalOverview() {
    final total = _data['total_levels_completed'] ?? 0;
    final avg = (_data['overall_avg_score'] ?? 0.0) as double;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
              color: Colors.indigo.withValues(alpha: 0.3),
              blurRadius: 15,
              offset: const Offset(0, 8)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Reading Overview',
            style: TextStyle(
                color: Colors.white70,
                fontSize: 16,
                fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildOverviewMetric(
                  Icons.emoji_events_rounded, '$total / 30', 'Levels Done'),
              _buildOverviewMetric(
                  Icons.star_rounded, '${avg.toStringAsFixed(1)}%', 'Avg Score'),
              _buildOverviewMetric(
                  Icons.sports_esports_rounded, '3', 'Games'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildOverviewMetric(IconData icon, String value, String label) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Icon(icon, color: Colors.white, size: 28),
        const SizedBox(height: 8),
        Text(value,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Text(label,
            style: const TextStyle(color: Colors.white70, fontSize: 12)),
      ],
    );
  }

  Widget _buildGameCards() {
    final games = _data['games'] as Map<String, dynamic>? ?? {};
    return Column(
      children: List.generate(_gameKeys.length, (idx) {
        final key = _gameKeys[idx];
        final color = _gameColors[idx];
        final label = _gameLabels[idx];
        final icon = _gameIcons[idx];
        final gameData = games[key] as Map<String, dynamic>? ?? {
          'levels_completed': 0,
          'avg_score': 0.0,
          'best_score': 0.0,
        };
        final levels = gameData['levels_completed'] as int? ?? 0;
        final avg = (gameData['avg_score'] as num?)?.toDouble() ?? 0.0;
        final best = (gameData['best_score'] as num?)?.toDouble() ?? 0.0;
        final progress = levels / 10.0;

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: color.withValues(alpha: 0.3), width: 1.5),
            boxShadow: [
              BoxShadow(
                  color: color.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 4)),
            ],
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.15),
                        shape: BoxShape.circle),
                    child: Icon(icon, color: color, size: 28),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(label,
                        style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF2D3142))),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12)),
                    child: Text('$levels/10 Levels',
                        style: TextStyle(
                            color: color,
                            fontWeight: FontWeight.bold,
                            fontSize: 13)),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: progress,
                  backgroundColor: color.withValues(alpha: 0.1),
                  valueColor: AlwaysStoppedAnimation<Color>(color),
                  minHeight: 10,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _buildMiniStat(AppTranslations.t('avg'),
                      '${avg.toStringAsFixed(1)}%', color),
                  _buildMiniStat(AppTranslations.t('best'),
                      '${best.toStringAsFixed(1)}%', const Color(0xFFEAB308)),
                  _buildMiniStat(
                      AppTranslations.t('levels'), '$levels', color),
                ],
              ),
            ],
          ),
        );
      }),
    );
  }

  Widget _buildMiniStat(String label, String value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(value,
            style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: color)),
        const SizedBox(height: 4),
        Text(label,
            style: const TextStyle(
                fontSize: 11,
                color: Colors.black54,
                fontWeight: FontWeight.w600)),
      ],
    );
  }

  Widget _buildRecentScores() {
    final recent = (_data['recent_scores'] as List<dynamic>?) ?? [];

    if (recent.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: const [
            BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 4))
          ],
        ),
        child: const Center(
          child: Text('No recent activity yet.',
              style: TextStyle(color: Colors.black54, fontSize: 14)),
        ),
      );
    }

    const gameColors = {
      'fluency': Color(0xFF3B82F6),
      'pronunciation': Color(0xFF22C55E),
      'vocabulary': Color(0xFFF97316),
    };
    const gameIcons = {
      'fluency': Icons.menu_book_rounded,
      'pronunciation': Icons.mic_rounded,
      'vocabulary': Icons.psychology_rounded,
    };

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 4))
        ],
      ),
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: recent.length,
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (ctx, i) {
          final r = recent[i] as Map<String, dynamic>;
          final game = r['game_type'] as String;
          final level = r['level'] as int;
          final score = (r['score'] as num).toDouble();
          final color = gameColors[game] ?? Colors.purple;
          final icon = gameIcons[game] ?? Icons.sports_esports;

          return ListTile(
            leading: CircleAvatar(
              backgroundColor: color.withValues(alpha: 0.15),
              child: Icon(icon, color: color, size: 20),
            ),
            title: Text(
              game[0].toUpperCase() + game.substring(1),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text('Level $level',
                style: const TextStyle(color: Colors.black54)),
            trailing: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '${score.toStringAsFixed(0)}%',
                style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.bold,
                    fontSize: 13),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildLeaderboardButton() {
    return GestureDetector(
      onTap: () => Navigator.push(
          context, MaterialPageRoute(builder: (_) => const LeaderboardScreen())),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFFFFD700), Color(0xFFFFA500)],
          ),
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFFFD700).withValues(alpha: 0.4),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text('🏆', style: TextStyle(fontSize: 22)),
            const SizedBox(width: 10),
            Text(
              AppTranslations.t('view_leaderboard'),
              style: const TextStyle(
                  color: Color(0xFF1A1A1A),
                  fontSize: 16,
                  fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }
}
