import 'dart:async';
import 'package:flutter/material.dart';
import 'home_screen.dart'; // Adaptive Memory Trainer
import '../dyslexia_app/screens/colour coordination_home_screen.dart' as dyslexia_home;
import '../colour_identification_app/main.dart' as colour_id;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../motor_coordination/app.dart' as motor_coordination;
import '../services/auth_service.dart';
import 'comprehensive_dashboard_screen.dart';
import 'profile_screen.dart';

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
  late AnimationController _fadeController;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _loadUser();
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
  }

  Future<void> _loadUser() async {
    final u = await AuthService.getUser();
    if (mounted) {
      setState(() {
        user = u;
        _isLoadingUser = false;
      });
    }
  }

  @override
  void dispose() {
    _timer.cancel();
    _fadeController.dispose();
    super.dispose();
  }

  String _greeting() {
    final h = _currentTime.hour;
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    return 'Good evening';
  }

  String _formatDateTime() {
    const months = [
      'Jan','Feb','Mar','Apr','May','Jun',
      'Jul','Aug','Sep','Oct','Nov','Dec',
    ];
    final m = months[_currentTime.month - 1];
    final d = _currentTime.day;
    int h = _currentTime.hour;
    final ampm = h >= 12 ? 'PM' : 'AM';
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
    if (_currentIndex == 2) return const ComprehensiveDashboardScreen();
    if (_currentIndex == 3) return const ProfileScreen();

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
                _sectionTitle('Learning Modules'),
                const SizedBox(height: 14),
                _buildModulesList(),
                const SizedBox(height: 28),
                _sectionTitle("Today's Progress"),
                const SizedBox(height: 14),
                _buildDailySummary(),
              ],
            ),
          ),
        ),
      ],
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
                        'ADAPTIVE LEARNING',
                        style: TextStyle(
                          color: Color(0xFFD1C4E9),
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.8,
                        ),
                      ),
                    ],
                  ),
                  _NotificationBell(onTap: () {}),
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
          value: '3',
          unit: ' days',
          label: 'Streak',
          color: const Color(0xFFFF6B35),
          bgColor: const Color(0xFFFFF0EB),
        ),
        const SizedBox(width: 10),
        _StatCard(
          icon: Icons.star_rounded,
          value: '1,250',
          unit: ' pts',
          label: 'Score',
          color: const Color(0xFFFFAB00),
          bgColor: const Color(0xFFFFFDE7),
        ),
        const SizedBox(width: 10),
        _StatCard(
          icon: Icons.task_alt_rounded,
          value: '80',
          unit: '%',
          label: 'Daily',
          color: const Color(0xFF43A047),
          bgColor: const Color(0xFFEDF7ED),
        ),
      ],
    );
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

  // ─── Modules list (vertical, no overflow) ────────────────────────────────

  Widget _buildModulesList() {
    final modules = [
      _ModuleData(
        title: 'Short-Term Memory',
        description: 'Train with adaptive memory challenges.',
        icon: Icons.psychology_rounded,
        gradient: const [Color(0xFFD63384), Color(0xFFEC407A)],
        tag: 'Memory',
        onTap: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => const HomeScreen())),
      ),
      _ModuleData(
        title: 'Reading Trainer',
        description: 'Improve reading speed and vocabulary.',
        icon: Icons.menu_book_rounded,
        gradient: const [Color(0xFF00897B), Color(0xFF26A69A)],
        tag: 'Literacy',
        onTap: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => const dyslexia_home.HomeScreen())),
      ),
      _ModuleData(
        title: 'Motor & Literacy',
        description: 'Improve writing and movement skills.',
        icon: Icons.edit_rounded,
        gradient: const [Color(0xFFE65100), Color(0xFFFB8C00)],
        tag: 'Motor',
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => const ProviderScope(child: motor_coordination.App()),
          ),
        ),
      ),
      _ModuleData(
        title: 'Colour Coordination',
        description: 'Sharpen colour recognition skills.',
        icon: Icons.palette_rounded,
        gradient: const [Color(0xFF5E35B1), Color(0xFF7E57C2)],
        tag: 'Vision',
        onTap: () => Navigator.push(context,
            MaterialPageRoute(builder: (_) => const colour_id.HomePage())),
      ),
    ];

    // 2-column grid using rows to avoid aspect ratio overflow
    final rows = <Widget>[];
    for (int i = 0; i < modules.length; i += 2) {
      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: _ModuleCard(data: modules[i])),
              const SizedBox(width: 12),
              if (i + 1 < modules.length)
                Expanded(child: _ModuleCard(data: modules[i + 1]))
              else
                const Expanded(child: SizedBox()),
            ],
          ),
        ),
      );
      if (i + 2 < modules.length) rows.add(const SizedBox(height: 12));
    }

    return Column(children: rows);
  }

  // ─── Daily summary ────────────────────────────────────────────────────────

  Widget _buildDailySummary() {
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
            label: 'Time trained today',
            value: '25 min',
            progress: 0.6,
            color: const Color(0xFF42A5F5),
          ),
          const SizedBox(height: 18),
          _ProgressRow(
            icon: Icons.emoji_events_rounded,
            label: 'Best session score',
            value: '120 pts',
            progress: 0.75,
            color: const Color(0xFFFFA726),
          ),
          const SizedBox(height: 18),
          _ProgressRow(
            icon: Icons.military_tech_rounded,
            label: 'Achievements',
            value: '2 unlocked',
            progress: 0.4,
            color: const Color(0xFFAB47BC),
          ),
        ],
      ),
    );
  }

  // ─── Bottom nav ───────────────────────────────────────────────────────────

  Widget _buildBottomNav() {
    const items = [
      _NavItem(icon: Icons.home_rounded, label: 'Home'),
      _NavItem(icon: Icons.videogame_asset_rounded, label: 'Games'),
      _NavItem(icon: Icons.bar_chart_rounded, label: 'Progress'),
      _NavItem(icon: Icons.person_rounded, label: 'Profile'),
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

class _ModuleData {
  const _ModuleData({
    required this.title,
    required this.description,
    required this.icon,
    required this.gradient,
    required this.tag,
    required this.onTap,
  });

  final String title, description, tag;
  final IconData icon;
  final List<Color> gradient;
  final VoidCallback onTap;
}

class _ModuleCard extends StatelessWidget {
  const _ModuleCard({required this.data});
  final _ModuleData data;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: data.onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: data.gradient,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: data.gradient.first.withValues(alpha: 0.3),
              blurRadius: 12,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Tag chip
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.22),
                borderRadius: BorderRadius.circular(30),
              ),
              child: Text(
                data.tag,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 9,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                ),
              ),
            ),
            const SizedBox(height: 12),
            // Icon
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.22),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(data.icon, color: Colors.white, size: 24),
            ),
            const SizedBox(height: 12),
            // Title
            Text(
              data.title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.bold,
                height: 1.25,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 4),
            // Description
            Text(
              data.description,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.82),
                fontSize: 10.5,
                height: 1.35,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 14),
            // Start button
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Start',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(width: 3),
                      Icon(Icons.arrow_forward_rounded, color: Colors.white, size: 12),
                    ],
                  ),
                ),
              ],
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
