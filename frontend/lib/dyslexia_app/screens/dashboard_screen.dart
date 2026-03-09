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
  static const _gameEmojis = ['📖', '🎤', '🧠'];
  static const _gameColors = [Color(0xFF3B82F6), Color(0xFF22C55E), Color(0xFFF97316)];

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

  Future<void> _editName() async {
    final controller = TextEditingController(text: _playerName);
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E1B4B),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(AppTranslations.t('your_name'),
            style: const TextStyle(color: Colors.white)),
        content: TextField(
          controller: controller,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: AppTranslations.t('enter_name'),
            hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.4)),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.white.withValues(alpha: 0.3)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFF8B5CF6)),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(AppTranslations.t('cancel'),
                style: const TextStyle(color: Colors.white60)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF8B5CF6)),
            onPressed: () => Navigator.pop(ctx, controller.text.trim()),
            child: Text(AppTranslations.t('save')),
          ),
        ],
      ),
    );

    if (result != null && result.isNotEmpty) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('player_name', result);
      setState(() => _playerName = result);
      _fetchDashboard(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF6366F1), Color(0xFF8B5CF6), Color(0xFFD97AB8), Color(0xFFEC9878)],
            stops: [0.0, 0.35, 0.70, 1.0],
          ),
        ),
        child: SafeArea(
          child: _loading
              ? const Center(child: CircularProgressIndicator(color: Colors.white))
              : RefreshIndicator(
                  onRefresh: () => _fetchDashboard(_playerName),
                  child: CustomScrollView(
                    physics: const BouncingScrollPhysics(),
                    slivers: [
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 16),
                              _buildHeader(),
                              const SizedBox(height: 20),
                              _buildPlayerCard(),
                              const SizedBox(height: 20),
                              _buildOverallStats(),
                              const SizedBox(height: 20),
                              _buildSectionTitle(AppTranslations.t('game_progress')),
                              const SizedBox(height: 12),
                              ..._buildGameCards(),
                              const SizedBox(height: 20),
                              _buildSectionTitle(AppTranslations.t('recent_activity')),
                              const SizedBox(height: 12),
                              _buildRecentScores(),
                              const SizedBox(height: 20),
                              _buildLeaderboardButton(),
                              const SizedBox(height: 28),
                            ],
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

  Widget _buildHeader() {
    return Row(
      children: [
        if (!widget.isEmbed) ...[
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
              ),
              child: const Icon(Icons.arrow_back_rounded, color: Colors.white, size: 22),
            ),
          ),
          const SizedBox(width: 14),
        ],
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(AppTranslations.t('dashboard'),
                style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
            Text(AppTranslations.t('your_progress'),
                style: const TextStyle(color: Colors.white70, fontSize: 12)),
          ],
        ),
        const Spacer(),
        const Text('📊', style: TextStyle(fontSize: 28)),
      ],
    );
  }

  Widget _buildPlayerCard() {
    return GestureDetector(
      onTap: _editName,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                color: const Color(0xFF8B5CF6).withValues(alpha: 0.5),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white.withValues(alpha: 0.5), width: 2),
              ),
              child: Center(
                child: Text(
                  _playerName.isNotEmpty ? _playerName[0].toUpperCase() : 'P',
                  style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_playerName,
                      style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                  Text(AppTranslations.t('tap_edit_name'),
                      style: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 12)),
                ],
              ),
            ),
            Icon(Icons.edit_rounded, color: Colors.white.withValues(alpha: 0.6), size: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildOverallStats() {
    final total = _data['total_levels_completed'] ?? 0;
    final avg = (_data['overall_avg_score'] ?? 0.0) as double;

    return Row(
      children: [
        Expanded(child: _statBox(AppTranslations.t('levels_done'), '$total / 30', '🎯', const Color(0xFF6366F1))),
        const SizedBox(width: 12),
        Expanded(child: _statBox(AppTranslations.t('avg_score'), '${avg.toStringAsFixed(1)}%', '⭐', const Color(0xFFF59E0B))),
        const SizedBox(width: 12),
        Expanded(child: _statBox(AppTranslations.t('games'), '3', '🎮', const Color(0xFF22C55E))),
      ],
    );
  }

  Widget _statBox(String label, String value, String emoji, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.25),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Column(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 22)),
          const SizedBox(height: 6),
          Text(value,
              style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 3),
          Text(label,
              style: TextStyle(color: Colors.white.withValues(alpha: 0.65), fontSize: 11),
              textAlign: TextAlign.center),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(title,
        style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold));
  }

  List<Widget> _buildGameCards() {
    final games = _data['games'] as Map<String, dynamic>? ?? {};
    return List.generate(_gameKeys.length, (idx) {
      final key = _gameKeys[idx];
      final color = _gameColors[idx];
      final label = _gameLabels[idx];
      final emoji = _gameEmojis[idx];
      final gameData = games[key] as Map<String, dynamic>? ?? {
        'levels_completed': 0,
        'avg_score': 0.0,
        'best_score': 0.0,
      };
      final levels = gameData['levels_completed'] as int? ?? 0;
      final avg = (gameData['avg_score'] as num?)?.toDouble() ?? 0.0;
      final best = (gameData['best_score'] as num?)?.toDouble() ?? 0.0;
      final progress = levels / 10.0;

      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.13),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(emoji, style: const TextStyle(fontSize: 24)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(label,
                        style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold)),
                  ),
                  Text('$levels/10',
                      style: TextStyle(color: color, fontSize: 14, fontWeight: FontWeight.bold)),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: progress,
                  backgroundColor: Colors.white.withValues(alpha: 0.15),
                  valueColor: AlwaysStoppedAnimation<Color>(color),
                  minHeight: 8,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  _miniStat(AppTranslations.t('avg'), '${avg.toStringAsFixed(1)}%', Colors.white70),
                  const SizedBox(width: 20),
                  _miniStat(AppTranslations.t('best'), '${best.toStringAsFixed(1)}%', const Color(0xFFFFD700)),
                  const Spacer(),
                  _miniStat(AppTranslations.t('levels'), '$levels', color),
                ],
              ),
            ],
          ),
        ),
      );
    });
  }

  Widget _miniStat(String label, String value, Color valueColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(color: Colors.white.withValues(alpha: 0.55), fontSize: 11)),
        Text(value, style: TextStyle(color: valueColor, fontSize: 13, fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _buildRecentScores() {
    final recent = (_data['recent_scores'] as List<dynamic>?) ?? [];
    if (recent.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Center(
          child: Text(AppTranslations.t('no_activity'),
              style: const TextStyle(color: Colors.white70, fontSize: 14)),
        ),
      );
    }

    const gameColors = {
      'fluency': Color(0xFF3B82F6),
      'pronunciation': Color(0xFF22C55E),
      'vocabulary': Color(0xFFF97316),
    };
    const gameEmojis = {
      'fluency': '📖',
      'pronunciation': '🎤',
      'vocabulary': '🧠',
    };

    return Column(
      children: recent.map((item) {
        final r = item as Map<String, dynamic>;
        final game = r['game_type'] as String;
        final level = r['level'] as int;
        final score = (r['score'] as num).toDouble();
        final color = gameColors[game] ?? Colors.purple;
        final emoji = gameEmojis[game] ?? '🎮';

        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
          ),
          child: Row(
            children: [
              Text(emoji, style: const TextStyle(fontSize: 20)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(game[0].toUpperCase() + game.substring(1),
                        style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600)),
                    Text('${AppTranslations.t('level')} $level',
                        style: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 12)),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: color.withValues(alpha: 0.5)),
                ),
                child: Text('${score.toStringAsFixed(0)}%',
                    style: TextStyle(color: color, fontSize: 13, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildLeaderboardButton() {
    return GestureDetector(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const LeaderboardScreen())),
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
            Text(AppTranslations.t('view_leaderboard'),
                style: const TextStyle(color: Color(0xFF1A1A1A), fontSize: 16, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }
}
