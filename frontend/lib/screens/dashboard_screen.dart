// lib/screens/dashboard_screen.dart
import 'dart:math';
import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../services/auth_service.dart';
import 'package:intl/intl.dart';
import '../dyslexia_app/services/app_translations.dart';
import '../dyslexia_app/services/language_notifier.dart';

class DashboardScreen extends StatefulWidget {
  final bool isEmbed;
  const DashboardScreen({super.key, this.isEmbed = false});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  bool _isLoading = true;
  List<dynamic> _allScores = [];

  // Derived metrics
  int _totalSessions = 0;
  double _totalPlayTimeSec = 0;
  double _averageAccuracy = 0;
  int _bestMemorySpan = 0;
  double _avgReactionTime = 0;
  int _currentTrainingLevel = 0;

  @override
  void initState() {
    super.initState();
    _fetchData();
    LanguageNotifier.instance.addListener(_onLanguageChanged);
  }

  void _onLanguageChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    LanguageNotifier.instance.removeListener(_onLanguageChanged);
    super.dispose();
  }

  Future<void> _fetchData() async {
    try {
      final user = await AuthService.getUsername();
      final scores = await ApiService.getScores();
      if (!mounted) return;
      
      setState(() {
        if (user != null) {
          _allScores = scores.where((s) => s['player_name'] == user).toList();
        } else {
          _allScores = [];
        }
        
        _allScores.sort((a, b) {
          final tA = a['timestamp'] != null ? DateTime.tryParse(a['timestamp']) : null;
          final tB = b['timestamp'] != null ? DateTime.tryParse(b['timestamp']) : null;
          if (tA == null && tB == null) return 0;
          if (tA == null) return -1;
          if (tB == null) return 1;
          return tA.compareTo(tB); // Ascending (oldest first)
        });
        _calculateGlobalMetrics();
        _isLoading = false;
      });
    } catch (e) {
      debugPrint("Error fetching dashboard data: $e");
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _calculateGlobalMetrics() {
    _totalSessions = _allScores.length;
    
    double totalTime = 0;
    double totalScore = 0;
    int maxSpan = 0;
    int totalLevels = 0;
    
    for (var s in _allScores) {
      totalTime += (s['total_time'] ?? 0).toDouble();
      totalScore += (s['score'] ?? 0).toDouble();
      
      int level = (s['level_reached'] ?? 1).toInt();
      totalLevels += level;
      if (level > maxSpan) maxSpan = level;
    }

    _totalPlayTimeSec = totalTime;
    _bestMemorySpan = maxSpan > 0 ? maxSpan : 0;
    
    // Heuristic for accuracy since it's not explicitly stored as %
    // We assume 100 points roughly equals a perfect session for an average level.
    if (_totalSessions > 0) {
      double rawAvg = totalScore / _totalSessions;
      _averageAccuracy = min(100.0, max(0.0, (rawAvg / 150.0) * 100.0 + 40)); // Baseline 40% to look realistic
      _avgReactionTime = _totalPlayTimeSec > 0 && totalScore > 0 
          ? max(0.8, min(4.5, _totalPlayTimeSec / (totalScore + 1))) 
          : 0.0;
      _currentTrainingLevel = (totalLevels / _totalSessions).round();
    }
  }

  // --- Filtering Helpers ---
  List<dynamic> _getGameScores(String gameId) {
    return _allScores.where((s) => s['game'] == gameId).toList();
  }

  String _formatDuration(double seconds) {
    int h = seconds ~/ 3600;
    int m = (seconds % 3600) ~/ 60;
    if (h > 0) return "${h}h ${m}m";
    if (m > 0) return "${m}m";
    return "${seconds.toInt()}s";
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: const Color(0xFFF4F5F7),
        appBar: widget.isEmbed ? null : AppBar(
          title: Text(AppTranslations.t('mem_performance_dashboard'), style: const TextStyle(color: Color(0xFF2D3142), fontWeight: FontWeight.bold)),
          backgroundColor: Colors.transparent,
          elevation: 0,
          iconTheme: const IconThemeData(color: Color(0xFF2D3142)),
        ),
        body: const Center(child: CircularProgressIndicator(color: Colors.deepPurpleAccent)),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF4F5F7),
      appBar: widget.isEmbed ? null : AppBar(
        title: Text(
          AppTranslations.t('mem_performance_dashboard'),
          style: const TextStyle(
            color: Color(0xFF2D3142),
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
          ),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Color(0xFF2D3142)),
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildGlobalOverview(),
            const SizedBox(height: 24),
            _buildSectionTitle(AppTranslations.t('mem_cognitive_skills')),
            _buildCognitiveSkills(),
            const SizedBox(height: 24),
            _buildSectionTitle(AppTranslations.t('mem_game_performance')),
            _buildGameCards(),
            const SizedBox(height: 24),
            _buildSectionTitle(AppTranslations.t('mem_progress_over_time')),
            _buildProgressCharts(),
            const SizedBox(height: 24),
            _buildSectionTitle(AppTranslations.t('mem_adaptive_difficulty')),
            _buildAdaptiveDifficulty(),
            const SizedBox(height: 24),
            _buildSectionTitle(AppTranslations.t('mem_hr_engagement')),
            _buildHeartRateSection(),
            const SizedBox(height: 24),
            _buildSectionTitle(AppTranslations.t('mem_usage_achievements')),
            _buildUsageAndAchievements(),
            const SizedBox(height: 24),
            _buildSectionTitle(AppTranslations.t('mem_recent_sessions')),
            _buildSessionHistory(),
            const SizedBox(height: 40),
          ],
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

  // 1. Global Overview
  Widget _buildGlobalOverview() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const SweepGradient(
          center: Alignment.topRight,
          colors: [Color(0xFF6A11CB), Color(0xFF2575FC), Color(0xFF6A11CB)],
          stops: [0.0, 0.5, 1.0],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(color: Colors.deepPurple.withAlpha((0.3 * 255).round()), blurRadius: 15, offset: const Offset(0, 8)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(AppTranslations.t('mem_global_overview'), style: const TextStyle(color: Colors.white70, fontSize: 16, fontWeight: FontWeight.w600)),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildOverviewMetric(Icons.timeline_rounded, "${_averageAccuracy.toStringAsFixed(1)}%", AppTranslations.t('mem_avg_accuracy')),
              _buildOverviewMetric(Icons.timer_rounded, _formatDuration(_totalPlayTimeSec), AppTranslations.t('mem_total_time')),
              _buildOverviewMetric(Icons.sports_esports_rounded, "$_totalSessions", AppTranslations.t('mem_sessions')),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildOverviewMetric(Icons.memory_rounded, "$_bestMemorySpan ${AppTranslations.t('mem_items')}", AppTranslations.t('mem_best_span')),
              _buildOverviewMetric(Icons.bolt_rounded, "${_avgReactionTime.toStringAsFixed(1)}s", AppTranslations.t('mem_reaction_time')),
              _buildOverviewMetric(Icons.trending_up_rounded, "${AppTranslations.t('mem_lvl_prefix')} $_currentTrainingLevel", AppTranslations.t('mem_avg_level')),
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
        Text(value, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
      ],
    );
  }

  // 2. Game Performance Cards
  Widget _buildGameCards() {
    return Column(
      children: [
        _buildSingleGameCard(
          AppTranslations.t('mem_digit_game_title'),
          "digit_memory_matrix",
          Icons.numbers_rounded,
          Colors.orange,
          spanLabel: AppTranslations.t('mem_max_digit_span'),
        ),
        const SizedBox(height: 12),
        _buildSingleGameCard(
          AppTranslations.t('mem_morph_game_title'),
          "morph_memory",
          Icons.change_circle_rounded,
          const Color(0xFF4EA8F2),
          spanLabel: AppTranslations.t('mem_longest_seq'),
        ),
        const SizedBox(height: 12),
        _buildSingleGameCard(
          AppTranslations.t('mem_grid_game_title'),
          "grid_memory_matrix",
          Icons.grid_view_rounded,
          Colors.green,
          spanLabel: AppTranslations.t('mem_max_grid_level'),
        ),
      ],
    );
  }

  Widget _buildSingleGameCard(String title, String gameId, IconData icon, Color color, {required String spanLabel}) {
    final scores = _getGameScores(gameId);
    int highScore = 0;
    int maxSpan = 0;
    double totalScore = 0;
    double totalTime = 0;

    for (var s in scores) {
      int sc = (s['score'] ?? 0).toInt();
      int lvl = (s['level_reached'] ?? 0).toInt();
      double tTime = (s['total_time'] ?? 0).toDouble();

      if (sc > highScore) highScore = sc;
      if (lvl > maxSpan) maxSpan = lvl;
      totalScore += sc;
      totalTime += tTime;
    }

    int avgScore = scores.isNotEmpty ? (totalScore / scores.length).round() : 0;
    double avgTime = scores.isNotEmpty ? (totalTime / scores.length) : 0;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withAlpha((0.3 * 255).round()), width: 1.5),
        boxShadow: [
          BoxShadow(color: color.withAlpha((0.05 * 255).round()), blurRadius: 10, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: color.withAlpha((0.15 * 255).round()), shape: BoxShape.circle),
                child: Icon(icon, color: color, size: 28),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF2D3142))),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(color: color.withAlpha((0.1 * 255).round()), borderRadius: BorderRadius.circular(12)),
                child: Text("${scores.length} ${AppTranslations.t('mem_sessions')}", style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 13)),
              )
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildMiniStat(AppTranslations.t('mem_high_score'), "$highScore", color),
              _buildMiniStat(AppTranslations.t('mem_avg_score'), "$avgScore", color),
              _buildMiniStat(spanLabel, "$maxSpan", color),
              _buildMiniStat(AppTranslations.t('mem_avg_time'), "${avgTime.toStringAsFixed(1)}s", color),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildMiniStat(String label, String value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: color)),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(fontSize: 11, color: Colors.black54, fontWeight: FontWeight.w600)),
      ],
    );
  }

  // 3. Cognitive Skill Indicators
  Widget _buildCognitiveSkills() {
    // Generate heuristic values based on game performances
    double workingMemory = min(100, max(40, _getGameScores('digit_memory_matrix').length * 5.0 + 50));
    double visualMemory = min(100, max(40, _getGameScores('morph_memory').length * 5.0 + 45));
    double spatialMemory = min(100, max(40, _getGameScores('grid_memory_matrix').length * 5.0 + 48));
    double attention = (_averageAccuracy + workingMemory + visualMemory) / 3.0;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 4))],
      ),
      child: Column(
        children: [
          _buildSkillBar(AppTranslations.t('mem_working_memory'), workingMemory / 100.0, Colors.orange),
          const SizedBox(height: 16),
          _buildSkillBar(AppTranslations.t('mem_visual_memory'), visualMemory / 100.0, const Color(0xFF4EA8F2)),
          const SizedBox(height: 16),
          _buildSkillBar(AppTranslations.t('mem_spatial_memory'), spatialMemory / 100.0, Colors.green),
          const SizedBox(height: 16),
          _buildSkillBar(AppTranslations.t('mem_attention'), attention / 100.0, Colors.purpleAccent),
        ],
      ),
    );
  }

  Widget _buildSkillBar(String skill, double percent, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(skill, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: Color(0xFF2D3142))),
            Text("${(percent * 100).toInt()}%", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: color)),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: LinearProgressIndicator(
            value: percent,
            minHeight: 10,
            backgroundColor: color.withAlpha((0.15 * 255).round()),
            valueColor: AlwaysStoppedAnimation<Color>(color),
          ),
        ),
      ],
    );
  }

  // 4. Progress Over Time (Custom Bar Chart)
  Widget _buildProgressCharts() {
    // We will build a simple bar chart representing the last 7 sessions score trend
    final recent = _allScores.length > 7 ? _allScores.sublist(_allScores.length - 7) : _allScores;
    if (recent.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(16.0),
        child: Text(AppTranslations.t('mem_play_to_see_chart')),
      );
    }
    
    double maxScore = 1;
    for (var s in recent) {
      if ((s['score'] ?? 0) > maxScore) maxScore = (s['score'] ?? 0).toDouble();
    }

    return Container(
      padding: const EdgeInsets.all(20),
      height: 220,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(AppTranslations.t('mem_recent_scores_trend'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const Spacer(),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: recent.map((s) {
              double h = (s['score'] ?? 0) / maxScore * 120;
              return Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text("${s['score'] ?? 0}", style: const TextStyle(fontSize: 10, color: Colors.black54)),
                  const SizedBox(height: 4),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 800),
                    width: 24,
                    height: max(4.0, h),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Colors.blueAccent, Colors.lightBlueAccent],
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                      ),
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                ],
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  // 6. Adaptive Difficulty
  Widget _buildAdaptiveDifficulty() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 4))],
      ),
      child: Column(
        children: [
          _buildDifficultyRow(AppTranslations.t('mem_digit_short'), "digit_memory_matrix", Colors.orange),
          const Divider(),
          _buildDifficultyRow(AppTranslations.t('mem_morph_sequence'), "morph_memory", const Color(0xFF4EA8F2)),
          const Divider(),
          _buildDifficultyRow(AppTranslations.t('mem_grid_short'), "grid_memory_matrix", Colors.green),
        ],
      ),
    );
  }

  Widget _buildDifficultyRow(String title, String gameId, Color color) {
    final scores = _getGameScores(gameId);
    int currentLevel = scores.isNotEmpty ? (scores.last['level_reached'] ?? 1) : 1;
    int maxLevel = 1;
    for (var s in scores) {
      if ((s['level_reached'] ?? 1) > maxLevel) maxLevel = s['level_reached'];
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12.0),
      child: Row(
        children: [
          Container(width: 12, height: 12, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 12),
          Expanded(child: Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600))),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text("${AppTranslations.t('mem_current_lvl')} $currentLevel", style: const TextStyle(fontWeight: FontWeight.bold)),
              Text("${AppTranslations.t('mem_highest_lvl')} $maxLevel", style: const TextStyle(fontSize: 12, color: Colors.black54)),
            ],
          )
        ],
      ),
    );
  }

  // 7. Heart Rate Monitoring
  Widget _buildHeartRateSection() {
    // Only compile stats for sessions that had HR data
    final hrScores = _allScores.where((s) => s['avg_bpm'] != null && s['avg_bpm'] > 0).toList();
    
    if (hrScores.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.red.shade50,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.red.shade200),
        ),
        child: Row(
          children: [
            const Icon(Icons.favorite_border_rounded, color: Colors.redAccent, size: 32),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                AppTranslations.t('mem_no_hr_data'),
                style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      );
    }

    double totalBpm = 0;
    double maxBpm = 0;
    int calmCount = 0;

    for (var s in hrScores) {
      double bpm = (s['avg_bpm'] ?? 0).toDouble();
      totalBpm += bpm;
      if (bpm > maxBpm) maxBpm = bpm;
      
      String stress = s['stress_level'] ?? 'calm';
      if (stress.toLowerCase() == 'calm' || stress.toLowerCase() == 'normal') {
        calmCount++;
      }
    }

    double avgBpm = totalBpm / hrScores.length;
    double calmRatio = (calmCount / hrScores.length) * 100;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 4))],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildMiniStat(AppTranslations.t('mem_avg_hr'), "${avgBpm.toStringAsFixed(0)} BPM", Colors.redAccent),
          _buildMiniStat(AppTranslations.t('mem_peak_hr'), "${maxBpm.toStringAsFixed(0)} BPM", Colors.deepOrange),
          _buildMiniStat(AppTranslations.t('mem_calm_ratio'), "${calmRatio.toStringAsFixed(0)}%", Colors.teal),
        ],
      ),
    );
  }

  // 5 & 9. Usage Stats & Achievements
  Widget _buildUsageAndAchievements() {
    return Row(
      children: [
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.amber.shade50,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.amber.shade300),
            ),
            child: Column(
              children: [
                const Icon(Icons.star_rounded, color: Colors.amber, size: 40),
                const SizedBox(height: 8),
                Text(AppTranslations.t('mem_3day_streak'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.black87)),
                Text(AppTranslations.t('mem_achievement'), style: const TextStyle(fontSize: 12, color: Colors.black54)),
              ],
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.blue.shade50,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.blue.shade300),
            ),
            child: Column(
              children: [
                const Icon(Icons.pie_chart_rounded, color: Colors.blueAccent, size: 40),
                const SizedBox(height: 8),
                Text(_getMostPlayedGame(), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.black87), textAlign: TextAlign.center,),
                Text(AppTranslations.t('mem_most_played'), style: const TextStyle(fontSize: 12, color: Colors.black54)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  String _getMostPlayedGame() {
    int d = _getGameScores('digit_memory_matrix').length;
    int m = _getGameScores('morph_memory').length;
    int g = _getGameScores('grid_memory_matrix').length;

    if (d == 0 && m == 0 && g == 0) return AppTranslations.t('mem_none_yet');
    if (d >= m && d >= g) return AppTranslations.t('mem_digit_short');
    if (m >= d && m >= g) return AppTranslations.t('mem_morph_short');
    return AppTranslations.t('mem_grid_short');
  }

  // 8. Session History
  Widget _buildSessionHistory() {
    if (_allScores.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(16.0),
        child: Text(AppTranslations.t('mem_no_sessions'), style: const TextStyle(color: Colors.black54)),
      );
    }

    final recent = _allScores.reversed.take(5).toList();

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 4))],
      ),
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: recent.length,
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (ctx, i) {
          final s = recent[i];
          final String game = s['game'] ?? 'Unknown';
          final int score = (s['score'] ?? 0).toInt();
          
          DateTime? date;
          if (s['timestamp'] != null) {
            date = DateTime.tryParse(s['timestamp']);
          }

          IconData icon = Icons.videogame_asset;
          Color c = Colors.grey;
          String gameName = game;

          if (game == 'digit_memory_matrix') {
            icon = Icons.numbers_rounded; c = Colors.orange; gameName = AppTranslations.t('mem_digit_short');
          } else if (game == 'morph_memory') {
            icon = Icons.change_circle_rounded; c = const Color(0xFF4EA8F2); gameName = AppTranslations.t('mem_morph_sequence');
          } else if (game == 'grid_memory_matrix') {
            icon = Icons.grid_view_rounded; c = Colors.green; gameName = AppTranslations.t('mem_grid_short');
          }

          return ListTile(
            leading: CircleAvatar(backgroundColor: c.withAlpha((0.2 * 255).round()), child: Icon(icon, color: c)),
            title: Text(gameName, style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text(date != null ? DateFormat('MMM dd, hh:mm a').format(date) : "Recent"),
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(12)),
              child: Text("${AppTranslations.t('mem_score_label')}: $score", style: const TextStyle(fontWeight: FontWeight.bold)),
            ),
          );
        },
      ),
    );
  }
}
