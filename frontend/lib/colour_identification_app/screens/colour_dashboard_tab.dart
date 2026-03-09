import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../../services/auth_service.dart';

class ColourDashboardTab extends StatefulWidget {
  final bool isEmbed;
  const ColourDashboardTab({super.key, this.isEmbed = false});

  @override
  State<ColourDashboardTab> createState() => _ColourDashboardTabState();
}

class _ColourDashboardTabState extends State<ColourDashboardTab> {
  bool _isLoading = true;
  Map<String, dynamic>? _progressData;
  String? _userId;

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  Future<void> _fetchData() async {
    final user = await AuthService.getUsername();
    if (user != null) {
      _userId = user;
      final data = await ApiService.fetchProgress(user);
      if (mounted) {
        setState(() {
          _progressData = data;
          _isLoading = false;
        });
      }
    } else {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: Colors.purpleAccent));
    }

    return Container(
      color: const Color(0xFFF9FAFB),
      child: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          if (!widget.isEmbed)
            SliverAppBar(
              title: const Text('Colour Coordination Progress', style: TextStyle(color: Colors.black87)),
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
                  const Text(
                    'Colour Coordination Stats',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Color(0xFF1F2937)),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Your progress across different matching capabilities.',
                    style: TextStyle(fontSize: 14, color: Color(0xFF6B7280)),
                  ),
                  const SizedBox(height: 24),
                  if (_progressData == null || _userId == null)
                    _buildEmptyState()
                  else
                    _buildStatsGrid(),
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
          BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 16, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        children: [
          Icon(Icons.format_shapes_rounded, size: 64, color: Colors.purple.shade200),
          const SizedBox(height: 16),
          const Text(
            'No Data Found',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87),
          ),
          const SizedBox(height: 8),
          const Text(
            'Complete some colour identification exercises to see your stats here.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.black54),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsGrid() {
    final matchScore = _getHighestScore('match');
    final sortingScore = _getHighestScore('sorting');
    final sequenceScore = _getHighestScore('sequence');
    final mixingScore = _getHighestScore('mixing');

    return Column(
      children: [
        Row(
          children: [
            Expanded(child: _buildStatCard('Matching', matchScore, Icons.dashboard_customize_rounded, Colors.blue)),
            const SizedBox(width: 16),
            Expanded(child: _buildStatCard('Sorting', sortingScore, Icons.sort_rounded, Colors.orange)),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(child: _buildStatCard('Sequencing', sequenceScore, Icons.linear_scale_rounded, Colors.green)),
            const SizedBox(width: 16),
            Expanded(child: _buildStatCard('Mixing', mixingScore, Icons.color_lens_rounded, Colors.purple)),
          ],
        ),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF8B5CF6), Color(0xFFC084FC)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(color: Colors.purple.withOpacity(0.3), blurRadius: 12, offset: const Offset(0, 6)),
            ],
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), shape: BoxShape.circle),
                child: const Icon(Icons.star_rounded, color: Colors.white, size: 32),
              ),
              const SizedBox(width: 16),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Overall Performance', style: TextStyle(color: Colors.white70, fontSize: 14)),
                    SizedBox(height: 4),
                    Text('Keep it up!', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                  ],
                ),
              )
            ],
          ),
        )
      ],
    );
  }

  int _getHighestScore(String category) {
    if (_progressData == null || !_progressData!.containsKey(category)) return 0;
    final list = _progressData![category] as List<dynamic>;
    if (list.isEmpty) return 0;
    int maxScore = 0;
    for (var score in list) {
      if (score is int && score > maxScore) maxScore = score;
    }
    return maxScore;
  }

  Widget _buildStatCard(String title, int maxScore, IconData icon, MaterialColor color) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 16, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.shade50,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color.shade500, size: 28),
          ),
          const SizedBox(height: 16),
          Text(title, style: const TextStyle(color: Colors.black54, fontSize: 14, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(maxScore.toString(), style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.black87)),
              const Padding(
                padding: EdgeInsets.only(bottom: 6.0, left: 4.0),
                child: Text('pts', style: TextStyle(color: Colors.black54, fontWeight: FontWeight.w500)),
              )
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: maxScore / 100.0, // Assuming 100 is max per level for simplistic UI
              backgroundColor: color.shade50,
              valueColor: AlwaysStoppedAnimation<Color>(color.shade400),
              minHeight: 6,
            ),
          )
        ],
      ),
    );
  }
}
