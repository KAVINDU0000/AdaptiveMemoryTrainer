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

class MainPlatformHome extends StatefulWidget {
  const MainPlatformHome({super.key});

  @override
  State<MainPlatformHome> createState() => _MainPlatformHomeState();
}

class _MainPlatformHomeState extends State<MainPlatformHome> {
  int _currentIndex = 0;
  late Timer _timer;
  late DateTime _currentTime;
  Map<String, dynamic>? user;
  bool _isLoadingUser = true;

  // Base typography conforming to high readability / dyslexia-friendly standards.
  // Large letterSpacing and wordSpacing help separate distinguishing characteristics.
  final TextStyle _baseTextStyle = const TextStyle(
    fontFamily: 'Roboto', // Accessible standard fallback
    letterSpacing: 1.2,
    wordSpacing: 2.0,
    height: 1.3,
  );

  @override
  void initState() {
    super.initState();
    _loadUser();
    _currentTime = DateTime.now();
    _timer = Timer.periodic(const Duration(minutes: 1), (timer) {
      if (mounted) {
        setState(() {
          _currentTime = DateTime.now();
        });
      }
    });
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
    super.dispose();
  }

  String _formatDateTime() {
    final months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    String month = months[_currentTime.month - 1];
    int day = _currentTime.day;
    int hour = _currentTime.hour;
    int minute = _currentTime.minute;
    String ampm = hour >= 12 ? 'PM' : 'AM';
    hour = hour % 12;
    if (hour == 0) hour = 12;
    String minStr = minute.toString().padLeft(2, '0');

    return '$month $day, $hour:$minStr $ampm';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC), // Soft, low-glare background
      body: _buildBody(),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildBody() {
    if (_currentIndex == 2) {
      return const ComprehensiveDashboardScreen();
    }
    if (_currentIndex == 3) {
      return const ProfileScreen();
    }
    // Default to Home for other indices for now
    return SafeArea(
      child: Column(
        children: [
          _buildTopAppBar(),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 10.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildWelcomeSection(),
                  const SizedBox(height: 24),
                  _buildModulesGrid(),
                  const SizedBox(height: 24),
                  _buildDailySummary(),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopAppBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Dyslexia Learning Platform',
            style: _baseTextStyle.copyWith(
              fontSize: 16,
              color: Colors.deepPurple[700],
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const CircleAvatar(
                    radius: 28,
                    backgroundColor: Color(0xFFD1C4E9), // Soft purple
                    child: Icon(Icons.person, color: Colors.deepPurple, size: 36),
                  ),
                  const SizedBox(width: 16),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _isLoadingUser 
                            ? 'Hello... 👋' 
                            : 'Hello, ${user?['display_name'] ?? user?['username'] ?? 'User'} 👋',
                        style: _baseTextStyle.copyWith(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _formatDateTime(),
                        style: _baseTextStyle.copyWith(
                          fontSize: 16,
                          color: Colors.grey[700],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: IconButton(
                  icon: const Icon(Icons.notifications_active_rounded, size: 30, color: Colors.amber),
                  onPressed: () {},
                ),
              )
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildWelcomeSection() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFFE3F2FD), // Pastel blue
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: Colors.blue.withOpacity(0.15),
            blurRadius: 12,
            offset: const Offset(0, 6),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Welcome back!',
            style: _baseTextStyle.copyWith(
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: Colors.blue[900],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Let\'s play and learn today.',
            style: _baseTextStyle.copyWith(
              fontSize: 18,
              color: Colors.blue[800],
            ),
          ),
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.7),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildProgressIndicator(
                  icon: Icons.local_fire_department_rounded,
                  value: '3 Days',
                  label: 'Streak',
                  color: Colors.deepOrange,
                ),
                Container(width: 2, height: 40, color: Colors.blue.withOpacity(0.2)),
                _buildProgressIndicator(
                  icon: Icons.star_rounded,
                  value: '1,250',
                  label: 'Total Score',
                  color: Colors.amber[700]!,
                ),
                Container(width: 2, height: 40, color: Colors.blue.withOpacity(0.2)),
                _buildProgressIndicator(
                  icon: Icons.task_alt_rounded,
                  value: '80%',
                  label: 'Daily',
                  color: Colors.green[600]!,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressIndicator({
    required IconData icon,
    required String value,
    required String label,
    required Color color,
  }) {
    return Column(
      children: [
        Icon(icon, color: color, size: 32),
        const SizedBox(height: 8),
        Text(
          value,
          style: _baseTextStyle.copyWith(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        Text(
          label,
          style: _baseTextStyle.copyWith(
            fontSize: 14,
            color: Colors.black54,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildModulesGrid() {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      mainAxisSpacing: 16,
      crossAxisSpacing: 16,
      childAspectRatio: 0.55, // Adjusted to prevent RenderFlex overflow on small screens
      children: [
        _buildModuleCard(
          title: 'Short-Term Memory',
          description: 'Train your memory skills.',
          icon: Icons.psychology_rounded,
          backgroundColor: const Color(0xFFFCE4EC), // Soft pink
          iconColor: Colors.pink[400]!,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const HomeScreen()),
            );
          },
        ),
        _buildModuleCard(
          title: 'Reading Trainer',
          description: 'Improve your reading and vocabulary',
          icon: Icons.palette_rounded,
          backgroundColor: const Color(0xFFE8F5E9), // Soft green
          iconColor: Colors.green[500]!,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const dyslexia_home.HomeScreen()),
            );
          },
        ),
        _buildModuleCard(
          title: 'Motor Coordination & Literacy',
          description: 'Improve writing and movement skills.',
          icon: Icons.edit_rounded,
          backgroundColor: const Color(0xFFFFF3E0), // Soft orange
          iconColor: Colors.orange[500]!,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const ProviderScope(
                  child: motor_coordination.App(),
                ),
              ),
            );
          },
        ),
        _buildModuleCard(
          title: 'Enhance Colour coordination',
          description: 'Learn to identify colors.',
          icon: Icons.format_shapes_rounded,
          backgroundColor: const Color(0xFFF3E5F5), // Soft purple
          iconColor: Colors.purple[400]!,
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const colour_id.HomePage()),
            );
          },
        ),
      ],
    );
  }

  Widget _buildModuleCard({
    required String title,
    required String description,
    required IconData icon,
    required Color backgroundColor,
    required Color iconColor,
    required VoidCallback onTap,
  }) {
    return Material(
      color: backgroundColor,
      borderRadius: BorderRadius.circular(28),
      elevation: 4,
      shadowColor: backgroundColor.withOpacity(0.5),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(28),
        splashColor: iconColor.withOpacity(0.2),
        highlightColor: iconColor.withOpacity(0.1),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            border: Border.all(color: Colors.white, width: 2),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 32, color: iconColor),
              ),
              const SizedBox(height: 6),
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        title,
                        textAlign: TextAlign.center,
                        style: _baseTextStyle.copyWith(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        description,
                        textAlign: TextAlign.center,
                        style: _baseTextStyle.copyWith(
                          fontSize: 12,
                          color: Colors.black54,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: iconColor.withOpacity(0.2),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    )
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Play',
                      style: _baseTextStyle.copyWith(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: iconColor,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(Icons.play_arrow_rounded, size: 16, color: iconColor),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDailySummary() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Today's Progress",
            style: _baseTextStyle.copyWith(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Colors.blueGrey[900],
            ),
          ),
          const SizedBox(height: 20),
          _buildSummaryRow(Icons.timer_rounded, '25 minutes trained', Colors.blue),
          const SizedBox(height: 16),
          _buildSummaryRow(Icons.emoji_events_rounded, 'Best Score: 120', Colors.orange),
          const SizedBox(height: 16),
          _buildSummaryRow(Icons.military_tech_rounded, '2 Achievements unlocked', Colors.purple),
        ],
      ),
    );
  }

  Widget _buildSummaryRow(IconData icon, String text, Color color) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: color.withOpacity(0.15),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Icon(icon, color: color, size: 28),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Text(
            text,
            style: _baseTextStyle.copyWith(
              fontSize: 18,
              color: Colors.black87,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBottomNav() {
    return Container(
      decoration: BoxDecoration(
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 20,
            offset: const Offset(0, -4),
          )
        ],
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (index) {
            setState(() {
              _currentIndex = index;
            });
          },
          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.white,
          selectedItemColor: Colors.deepPurple,
          unselectedItemColor: Colors.grey[400],
          showUnselectedLabels: true,
          selectedLabelStyle: _baseTextStyle.copyWith(fontSize: 14, fontWeight: FontWeight.bold),
          unselectedLabelStyle: _baseTextStyle.copyWith(fontSize: 12, fontWeight: FontWeight.bold),
          iconSize: 32,
          items: const [
            BottomNavigationBarItem(icon: Icon(Icons.home_rounded), label: 'Home'),
            BottomNavigationBarItem(icon: Icon(Icons.videogame_asset_rounded), label: 'Games'),
            BottomNavigationBarItem(icon: Icon(Icons.bar_chart_rounded), label: 'Progress'),
            BottomNavigationBarItem(icon: Icon(Icons.person_rounded), label: 'Profile'),
          ],
        ),
      ),
    );
  }
}
