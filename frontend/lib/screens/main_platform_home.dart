import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../dyslexia_app/services/language_notifier.dart';
import '../dyslexia_app/services/app_translations.dart';
import '../services/auth_service.dart';
import '../services/assessment_service.dart';
import '../services/api_service.dart';
import 'comprehensive_dashboard_screen.dart';
import 'profile_screen.dart';
import 'games_tab_screen.dart';
import 'assessment_game1_screen.dart';
import 'login_screen.dart';

// ─── Design tokens ───────────────────────────────────────────────────────────
const _kPrimary   = Color(0xFF5C35D4);
const _kBg        = Color(0xFFF0F2F8);
const _kCardBg    = Colors.white;
const _kTextDark  = Color(0xFF1A1A2E);
const _kTextMid   = Color(0xFF5A5A7A);
const _kTextLight = Color(0xFF9B9BB5);

class MainPlatformHome extends StatefulWidget {
  const MainPlatformHome({super.key});

  @override
  State<MainPlatformHome> createState() => _MainPlatformHomeState();
}

class _MainPlatformHomeState extends State<MainPlatformHome>
    with SingleTickerProviderStateMixin {
  int _currentIndex = 0;
  late Timer _timer;
  late DateTime _currentTime;
  Map<String, dynamic>? user;
  bool _isLoadingUser = true;
  bool _assessmentDone = false;
  String? _disability;
  late AnimationController _fadeController;
  late Animation<double> _fadeAnim;

  // Today's progress (real data)
  bool _isLoadingProgress = true;
  double _todayMinutes = 0;
  int _todayBestScore = 0;
  int _todaySessions = 0;
  int _streakDays = 0;
  int _totalScore = 0;
  int _dailyPercent = 0;

  @override
  void initState() {
    super.initState();
    _loadUser();
    _loadAssessment();
    _loadTodayProgress();
    _currentTime = DateTime.now();
    _timer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() => _currentTime = DateTime.now());
    });
    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _fadeAnim = CurvedAnimation(parent: _fadeController, curve: Curves.easeOut);
    _fadeController.forward();
    LanguageNotifier.instance.addListener(_onLangChanged);
  }

  void _onLangChanged() { if (mounted) setState(() {}); }

  Future<void> _loadUser() async {
    final u = await AuthService.getUser();
    if (mounted) {
      setState(() {
        user = u;
        _isLoadingUser = false;
      });
    }
  }

  Future<void> _loadAssessment() async {
    final done = await AssessmentService.isCompleted();
    final dis = await AssessmentService.getDisability();
    if (mounted) {
      setState(() {
        _assessmentDone = done;
        _disability = dis;
      });
    }
  }

  Future<void> _loadTodayProgress() async {
    try {
      final username = await AuthService.getUsername();
      final scores = await ApiService.getScores();

      List<dynamic> myScores = username != null
          ? scores.where((s) => s['player_name'] == username).toList()
          : [];

      final now = DateTime.now();
      final todayStart = DateTime(now.year, now.month, now.day);

      final todayScores = myScores.where((s) {
        final ts = s['timestamp'] != null ? DateTime.tryParse(s['timestamp']) : null;
        return ts != null && ts.isAfter(todayStart);
      }).toList();

      // Today totals
      double totalTimeSec = 0;
      int bestScore = 0;
      for (var s in todayScores) {
        totalTimeSec += (s['total_time'] ?? 0).toDouble();
        final sc = (s['score'] ?? 0).toInt();
        if (sc > bestScore) bestScore = sc;
      }

      // All-time total score
      int totalScore = 0;
      for (var s in myScores) {
        totalScore += ((s['score'] ?? 0) as num).toInt();
      }

      // Streak: count consecutive days (including today) that have a session
      final sessionDays = <String>{};
      for (var s in myScores) {
        final ts = s['timestamp'] != null ? DateTime.tryParse(s['timestamp']) : null;
        if (ts != null) {
          sessionDays.add('${ts.year}-${ts.month.toString().padLeft(2,'0')}-${ts.day.toString().padLeft(2,'0')}');
        }
      }
      int streak = 0;
      DateTime checkDay = todayStart;
      while (true) {
        final key = '${checkDay.year}-${checkDay.month.toString().padLeft(2,'0')}-${checkDay.day.toString().padLeft(2,'0')}';
        if (sessionDays.contains(key)) {
          streak++;
          checkDay = checkDay.subtract(const Duration(days: 1));
        } else {
          break;
        }
      }

      // Daily goal: 30 minutes
      const dailyGoalMinutes = 30.0;
      final todayMinutes = totalTimeSec / 60.0;
      final dailyPercent = (todayMinutes / dailyGoalMinutes * 100).clamp(0.0, 100.0).round();

      if (mounted) {
        setState(() {
          _todayMinutes = todayMinutes;
          _todayBestScore = bestScore;
          _todaySessions = todayScores.length;
          _streakDays = streak;
          _totalScore = totalScore;
          _dailyPercent = dailyPercent;
          _isLoadingProgress = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoadingProgress = false);
    }
  }

  @override
  void dispose() {
    _timer.cancel();
    _fadeController.dispose();
    LanguageNotifier.instance.removeListener(_onLangChanged);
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

  String _greeting() {
    final h = _currentTime.hour;
    if (h < 12) return AppTranslations.t('good_morning');
    if (h < 17) return AppTranslations.t('good_afternoon');
    return AppTranslations.t('good_evening');
  }

  String _formatDateTime() {
    final months = AppTranslations.t('months').split(',');
    final m = months[_currentTime.month - 1];
    final d = _currentTime.day;
    int h = _currentTime.hour;
    final ampm = h >= 12 ? AppTranslations.t('pm') : AppTranslations.t('am');
    h = h % 12;
    if (h == 0) h = 12;
    final min = _currentTime.minute.toString().padLeft(2, '0');
    return '$m $d  •  $h:$min $ampm';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBg,
      body: FadeTransition(opacity: _fadeAnim, child: _buildBody()),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildBody() {
    if (_currentIndex == 1) {
      return GamesTabScreen(
        key: ValueKey(_disability),
        disability: _disability,
      );
    }
    if (_currentIndex == 2) return const ComprehensiveDashboardScreen();
    if (_currentIndex == 3) return const ProfileScreen();

    // ── Home tab ──────────────────────────────────────────────────────────────
    return Column(
      children: [
        _buildHeader(),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 20),
                _buildStatsRow(),
                const SizedBox(height: 28),
                _buildAssessmentSection(),
                const SizedBox(height: 28),
                _sectionTitle(AppTranslations.t('todays_progress')),
                const SizedBox(height: 14),
                _buildDailySummary(),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ─── Assessment section (shown on Home tab) ────────────────────────────────

  Widget _buildAssessmentSection() {
    if (_assessmentDone && _disability != null) {
      return _buildAssessmentResult();
    }
    return _buildAssessmentBanner();
  }

  Widget _buildAssessmentBanner() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionTitle(AppTranslations.t('discover_profile')),
        const SizedBox(height: 6),
        Text(
          AppTranslations.t('assessment_desc'),
          style: TextStyle(fontSize: 13, color: _kTextMid, height: 1.4),
        ),
        const SizedBox(height: 16),
        // Game cards row
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: _assessmentGameCard(
                number: '1',
                title: AppTranslations.t('colour_memory_card'),
                subtitle: AppTranslations.t('quick_questions'),
                icon: Icons.palette_rounded,
                colors: const [Color(0xFF5C35D4), Color(0xFF7C5CE6)],
              )),
              const SizedBox(width: 12),
              Expanded(child: _assessmentGameCard(
                number: '2',
                title: AppTranslations.t('reading_motor_card'),
                subtitle: AppTranslations.t('quick_questions'),
                icon: Icons.menu_book_rounded,
                colors: const [Color(0xFF00695C), Color(0xFF26A69A)],
              )),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 52,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: _kPrimary,
              elevation: 0,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
            ),
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => const AssessmentGame1Screen()),
              );
              _loadAssessment();
            },
            icon: const Icon(Icons.play_arrow_rounded,
                color: Colors.white, size: 20),
            label: Text(
              AppTranslations.t('start_assessment'),
              style: TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _assessmentGameCard({
    required String number,
    required String title,
    required String subtitle,
    required IconData icon,
    required List<Color> colors,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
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
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.22),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '${AppTranslations.t('game_number_prefix')} $number',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 9,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Icon(icon, color: Colors.white, size: 26),
          const SizedBox(height: 8),
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.bold,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            subtitle,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.8),
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAssessmentResult() {
    final label = AssessmentService.disabilityLabel(_disability!);
    final desc = AssessmentService.disabilityDescription(_disability!);

    final badgeColors = <String, List<Color>>{
      'memory':  [const Color(0xFFD63384), const Color(0xFFEC407A)],
      'reading': [const Color(0xFF00897B), const Color(0xFF26A69A)],
      'motor':   [const Color(0xFFE65100), const Color(0xFFFB8C00)],
      'colour':  [const Color(0xFF5E35B1), const Color(0xFF7E57C2)],
    };
    final colors =
        badgeColors[_disability] ?? [_kPrimary, const Color(0xFF7C5CE6)];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _sectionTitle(AppTranslations.t('your_learning_profile')),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: colors,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: colors.first.withValues(alpha: 0.3),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.insights_rounded,
                        color: Colors.white, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      '${AppTranslations.t('focus_area')} $label',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () async {
                      await AssessmentService.reset();
                      _loadAssessment();
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        AppTranslations.t('redo'),
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                desc,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.88),
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 14),
              GestureDetector(
                onTap: () => setState(() => _currentIndex = 1),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        AppTranslations.t('go_to_games'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(width: 4),
                      Icon(Icons.arrow_forward_rounded,
                          color: Colors.white, size: 14),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ─── Language toggle ─────────────────────────────────────────────────────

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

  // ─── Header ───────────────────────────────────────────────────────────────

  Widget _buildHeader() {
    final name = _isLoadingUser
        ? '...'
        : (user?['display_name'] ?? user?['username'] ?? 'User') as String;
    final initials = name.isNotEmpty ? name[0].toUpperCase() : 'U';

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
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 30),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                      const Text(
                        'NEUROSPARK',
                        style: TextStyle(
                          color: Color(0xFFD1C4E9),
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.8,
                        ),
                      ),
                    ],
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ValueListenableBuilder<String>(
                        valueListenable: LanguageNotifier.instance,
                        builder: (_, lang, __) => _buildLanguageToggle(lang),
                      ),
                      const SizedBox(width: 8),
                      _NotificationBell(onTap: () {}),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: _logout,
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: Colors.redAccent.withValues(alpha: 0.25),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: Colors.redAccent.withValues(alpha: 0.5),
                              width: 1.5,
                            ),
                          ),
                          child: const Icon(Icons.logout_rounded,
                              color: Colors.white, size: 16),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 20),
              // Avatar + greeting
              Row(
                children: [
                  _Avatar(initials: initials),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _greeting(),
                          style: const TextStyle(
                            color: Color(0xFFCBB8FF),
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          name,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.3,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _formatDateTime(),
                          style: const TextStyle(
                            color: Color(0xFFB0BEC5),
                            fontSize: 12,
                          ),
                        ),
                      ],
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

  // ─── Stats row ────────────────────────────────────────────────────────────

  Widget _buildStatsRow() {
    return Row(
      children: [
        _StatCard(
          icon: Icons.local_fire_department_rounded,
          value: _isLoadingProgress ? '–' : '$_streakDays',
          unit: AppTranslations.t('days_unit'),
          label: AppTranslations.t('streak_label'),
          color: const Color(0xFFFF6B35),
          bgColor: const Color(0xFFFFF0EB),
        ),
        const SizedBox(width: 10),
        _StatCard(
          icon: Icons.star_rounded,
          value: _isLoadingProgress ? '–' : _formatScore(_totalScore),
          unit: AppTranslations.t('pts_unit'),
          label: AppTranslations.t('score_label'),
          color: const Color(0xFFFFAB00),
          bgColor: const Color(0xFFFFFDE7),
        ),
        const SizedBox(width: 10),
        _StatCard(
          icon: Icons.task_alt_rounded,
          value: _isLoadingProgress ? '–' : '$_dailyPercent',
          unit: '%',
          label: AppTranslations.t('daily_label'),
          color: const Color(0xFF43A047),
          bgColor: const Color(0xFFEDF7ED),
        ),
      ],
    );
  }

  String _formatScore(int score) {
    if (score >= 1000) {
      return '${(score / 1000).toStringAsFixed(score % 1000 == 0 ? 0 : 1)}k';
    }
    return '$score';
  }

  // ─── Section title ────────────────────────────────────────────────────────

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.bold,
        color: _kTextDark,
        letterSpacing: 0.2,
      ),
    );
  }

  // ─── Daily summary ────────────────────────────────────────────────────────

  Widget _buildDailySummary() {
    // Daily goals: 30 min, 300 pts best session, 3 sessions
    const goalMinutes = 30.0;
    const goalBestScore = 300.0;
    const goalSessions = 3;

    final timeValue = _isLoadingProgress
        ? '–'
        : '${_todayMinutes.toStringAsFixed(_todayMinutes < 1 ? 1 : 0)} min';
    final timeProgress = _isLoadingProgress ? 0.0 : (_todayMinutes / goalMinutes).clamp(0.0, 1.0);

    final bestValue = _isLoadingProgress
        ? '–'
        : '$_todayBestScore pts';
    final bestProgress = _isLoadingProgress ? 0.0 : (_todayBestScore / goalBestScore).clamp(0.0, 1.0);

    final sessionsValue = _isLoadingProgress
        ? '–'
        : '$_todaySessions session${_todaySessions == 1 ? '' : 's'}';
    final sessionsProgress = _isLoadingProgress ? 0.0 : (_todaySessions / goalSessions).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _kCardBg,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          _ProgressRow(
            icon: Icons.timer_rounded,
            label: AppTranslations.t('time_trained'),
            value: timeValue,
            progress: timeProgress,
            color: const Color(0xFF42A5F5),
          ),
          const SizedBox(height: 18),
          _ProgressRow(
            icon: Icons.emoji_events_rounded,
            label: AppTranslations.t('best_session'),
            value: bestValue,
            progress: bestProgress,
            color: const Color(0xFFFFA726),
          ),
          const SizedBox(height: 18),
          _ProgressRow(
            icon: Icons.military_tech_rounded,
            label: AppTranslations.t('achievements'),
            value: sessionsValue,
            progress: sessionsProgress,
            color: const Color(0xFFAB47BC),
          ),
        ],
      ),
    );
  }

  // ─── Bottom nav ───────────────────────────────────────────────────────────

  Widget _buildBottomNav() {
    final items = [
      _NavItem(icon: Icons.home_rounded, label: AppTranslations.t('nav_home')),
      _NavItem(icon: Icons.videogame_asset_rounded, label: AppTranslations.t('nav_games')),
      _NavItem(icon: Icons.bar_chart_rounded, label: AppTranslations.t('nav_progress')),
      _NavItem(icon: Icons.person_rounded, label: AppTranslations.t('nav_profile')),
    ];

    return Container(
      decoration: BoxDecoration(
        color: _kCardBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 24,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(items.length, (i) {
              final selected = i == _currentIndex;
              return GestureDetector(
                onTap: () => setState(() => _currentIndex = i),
                behavior: HitTestBehavior.opaque,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeOut,
                  padding: EdgeInsets.symmetric(
                    horizontal: selected ? 16 : 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? _kPrimary.withValues(alpha: 0.12)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        items[i].icon,
                        color: selected ? _kPrimary : _kTextLight,
                        size: 24,
                      ),
                      if (selected) ...[
                        const SizedBox(width: 6),
                        Text(
                          items[i].label,
                          style: const TextStyle(
                            color: _kPrimary,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

// ─── Small reusable widgets ───────────────────────────────────────────────────

class _Avatar extends StatelessWidget {
  const _Avatar({required this.initials});
  final String initials;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 54,
      height: 54,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          colors: [Color(0xFFCFBEFF), Color(0xFFFFFFFF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: Colors.white.withValues(alpha: 0.7), width: 2.5),
      ),
      child: Center(
        child: Text(
          initials,
          style: const TextStyle(
            color: Color(0xFF5C35D4),
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}

class _NotificationBell extends StatelessWidget {
  const _NotificationBell({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.15),
          shape: BoxShape.circle,
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            const Icon(Icons.notifications_rounded, color: Colors.white, size: 22),
            Positioned(
              top: 9,
              right: 9,
              child: Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: Color(0xFFFF5252),
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.value,
    required this.unit,
    required this.label,
    required this.color,
    required this.bgColor,
  });

  final IconData icon;
  final String value, unit, label;
  final Color color, bgColor;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: color.withValues(alpha: 0.2), width: 1.5),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: RichText(
                text: TextSpan(
                  children: [
                    TextSpan(
                      text: value,
                      style: TextStyle(
                        color: color,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    TextSpan(
                      text: unit,
                      style: TextStyle(
                        color: color.withValues(alpha: 0.7),
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(
                color: _kTextMid,
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProgressRow extends StatelessWidget {
  const _ProgressRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.progress,
    required this.color,
  });

  final IconData icon;
  final String label, value;
  final double progress;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      label,
                      style: const TextStyle(
                        color: _kTextDark,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    value,
                    style: TextStyle(
                      color: color,
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: progress,
                  backgroundColor: color.withValues(alpha: 0.12),
                  valueColor: AlwaysStoppedAnimation<Color>(color),
                  minHeight: 6,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _NavItem {
  const _NavItem({required this.icon, required this.label});
  final IconData icon;
  final String label;
}
