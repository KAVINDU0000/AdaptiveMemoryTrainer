import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../services/language_notifier.dart';
import '../services/app_translations.dart';

class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen>
    with SingleTickerProviderStateMixin {
  final ApiService _api = ApiService();
  late final TabController _tabController;

  static const _tabKeys = ['fluency', 'pronunciation', 'vocabulary'];
  static const _tabEmojis = ['📖', '🎤', '🧠'];
  static const _tabColors = [Color(0xFF3B82F6), Color(0xFF22C55E), Color(0xFFF97316)];

  List<String> get _tabLabels => [
        AppTranslations.t('tab_fluency'),
        AppTranslations.t('tab_pronunciation'),
        AppTranslations.t('tab_vocabulary'),
      ];

  final Map<String, List<Map<String, dynamic>>> _data = {
    'fluency': [],
    'pronunciation': [],
    'vocabulary': [],
  };
  final Map<String, bool> _loading = {
    'fluency': true,
    'pronunciation': true,
    'vocabulary': true,
  };

  @override
  void initState() {
    super.initState();
    LanguageNotifier.instance.addListener(_onLanguageChanged);
    _tabController = TabController(length: _tabKeys.length, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) setState(() {});
    });
    for (final key in _tabKeys) {
      _fetchLeaderboard(key);
    }
  }

  void _onLanguageChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    LanguageNotifier.instance.removeListener(_onLanguageChanged);
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _fetchLeaderboard(String gameType) async {
    final data = await _api.getLeaderboard(gameType);
    if (mounted) {
      setState(() {
        _data[gameType] = data;
        _loading[gameType] = false;
      });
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
            colors: [Color(0xFF6366F1), Color(0xFF8B5CF6), Color(0xFFD97AB8)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(),
              _buildTabBar(),
              Expanded(child: _buildTabBarView()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Row(
        children: [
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
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(AppTranslations.t('leaderboard'),
                  style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
              Text(AppTranslations.t('top_players'),
                  style: const TextStyle(color: Colors.white70, fontSize: 12)),
            ],
          ),
          const Spacer(),
          const Text('🏆', style: TextStyle(fontSize: 30)),
        ],
      ),
    );
  }

  Widget _buildTabBar() {
    final labels = _tabLabels;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(14),
        ),
        child: TabBar(
          controller: _tabController,
          indicator: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.3),
            borderRadius: BorderRadius.circular(12),
          ),
          indicatorSize: TabBarIndicatorSize.tab,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          labelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
          tabs: List.generate(
            _tabKeys.length,
            (i) => Tab(text: '${_tabEmojis[i]} ${labels[i]}'),
          ),
        ),
      ),
    );
  }

  Widget _buildTabBarView() {
    return TabBarView(
      controller: _tabController,
      children: List.generate(_tabKeys.length, (i) {
        final key = _tabKeys[i];
        final color = _tabColors[i];
        if (_loading[key]!) {
          return const Center(child: CircularProgressIndicator(color: Colors.white));
        }
        final entries = _data[key]!;
        if (entries.isEmpty) return _buildEmpty();
        return _buildList(entries, color);
      }),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('🎯', style: TextStyle(fontSize: 48)),
          const SizedBox(height: 12),
          Text(AppTranslations.t('no_scores'),
              style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Text(AppTranslations.t('complete_level_msg'),
              style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 13)),
        ],
      ),
    );
  }

  Widget _buildList(List<Map<String, dynamic>> entries, Color accentColor) {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      itemCount: entries.length,
      itemBuilder: (context, index) {
        final e = entries[index];
        final rank = e['rank'] as int;
        final name = e['player_name'] as String;
        final total = e['total_score'] as double;
        final levels = e['levels_completed'] as int;
        final avg = e['avg_score'] as double;

        String medal = '';
        if (rank == 1) { medal = '🥇'; }
        else if (rank == 2) { medal = '🥈'; }
        else if (rank == 3) { medal = '🥉'; }

        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: rank <= 3 ? 0.22 : 0.13),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: rank <= 3
                  ? Colors.white.withValues(alpha: 0.4)
                  : Colors.white.withValues(alpha: 0.15),
            ),
          ),
          child: Row(
            children: [
              // Rank
              SizedBox(
                width: 40,
                child: medal.isNotEmpty
                    ? Text(medal, style: const TextStyle(fontSize: 24), textAlign: TextAlign.center)
                    : Text('#$rank',
                        style: const TextStyle(color: Colors.white70, fontSize: 16, fontWeight: FontWeight.bold),
                        textAlign: TextAlign.center),
              ),
              const SizedBox(width: 12),
              // Avatar circle
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.3),
                  shape: BoxShape.circle,
                  border: Border.all(color: accentColor.withValues(alpha: 0.6)),
                ),
                child: Center(
                  child: Text(
                    name.isNotEmpty ? name[0].toUpperCase() : 'P',
                    style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              // Name + stats
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name,
                        style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 3),
                    Text('$levels ${AppTranslations.t('levels_avg')} $avg%',
                        style: TextStyle(color: Colors.white.withValues(alpha: 0.65), fontSize: 12)),
                  ],
                ),
              ),
              // Total score
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(total.toStringAsFixed(0),
                      style: TextStyle(color: accentColor, fontSize: 20, fontWeight: FontWeight.bold)),
                  Text(AppTranslations.t('pts'),
                      style: TextStyle(color: Colors.white.withValues(alpha: 0.6), fontSize: 11)),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
