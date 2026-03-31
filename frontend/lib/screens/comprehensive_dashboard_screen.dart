import 'package:flutter/material.dart';
import 'dashboard_screen.dart' as memory;
import '../dyslexia_app/screens/dashboard_screen.dart' as reading;
import '../motor_coordination/features/gameplay/motor_dashboard_tab.dart' as motor;
import '../colour_identification_app/screens/colour_dashboard_tab.dart' as colour;
import '../dyslexia_app/services/app_translations.dart';
import '../dyslexia_app/services/language_notifier.dart';

class ComprehensiveDashboardScreen extends StatefulWidget {
  const ComprehensiveDashboardScreen({super.key});

  @override
  State<ComprehensiveDashboardScreen> createState() => _ComprehensiveDashboardScreenState();
}

class _ComprehensiveDashboardScreenState extends State<ComprehensiveDashboardScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    LanguageNotifier.instance.addListener(_onLanguageChanged);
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F5F7),
      appBar: AppBar(
        title: Text(
          AppTranslations.t('overall_progress_title'),
          style: const TextStyle(
            color: Color(0xFF2D3142),
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
          ),
        ),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.deepPurple,
          unselectedLabelColor: Colors.grey.shade500,
          indicatorColor: Colors.deepPurple,
          indicatorWeight: 3,
          labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
          isScrollable: true,
          tabs: [
            Tab(icon: const Icon(Icons.psychology_rounded), text: AppTranslations.t('tab_memory')),
            Tab(icon: const Icon(Icons.menu_book_rounded), text: AppTranslations.t('tab_reading')),
            Tab(icon: const Icon(Icons.edit_rounded), text: AppTranslations.t('tab_motor_skills')),
            Tab(icon: const Icon(Icons.color_lens_rounded), text: AppTranslations.t('tab_colour_id')),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: const [
          memory.DashboardScreen(isEmbed: true),
          reading.DashboardScreen(isEmbed: true),
          motor.MotorDashboardTab(isEmbed: true),
          colour.ColourDashboardTab(isEmbed: true),
        ],
      ),
    );
  }
}
