import 'package:flutter/material.dart';
import 'dashboard_screen.dart' as memory;
import '../dyslexia_app/screens/dashboard_screen.dart' as reading;
import '../motor_coordination/features/gameplay/motor_dashboard_tab.dart' as motor;
import '../colour_identification_app/screens/colour_dashboard_tab.dart' as colour;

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
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F5F7), // Match memory dashboard bg
      appBar: AppBar(
        title: const Text(
          "Overall Progress & Analytics",
          style: TextStyle(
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
          tabs: const [
            Tab(icon: Icon(Icons.psychology_rounded), text: 'Memory'),
            Tab(icon: Icon(Icons.menu_book_rounded), text: 'Reading'),
            Tab(icon: Icon(Icons.edit_rounded), text: 'Motor Skills'),
            Tab(icon: Icon(Icons.color_lens_rounded), text: 'Colour ID'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: const [
          // Memory Dashboard
          memory.DashboardScreen(isEmbed: true),

          // Reading/Dyslexia Dashboard
          reading.DashboardScreen(isEmbed: true),

          // Motor Coordination Dashboard
          motor.MotorDashboardTab(isEmbed: true),

          // Colour Identification Dashboard
          colour.ColourDashboardTab(isEmbed: true),
        ],
      ),
    );
  }
}
