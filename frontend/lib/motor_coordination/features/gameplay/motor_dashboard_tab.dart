import 'package:flutter/material.dart';

class MotorDashboardTab extends StatelessWidget {
  final bool isEmbed;
  const MotorDashboardTab({super.key, this.isEmbed = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFFF9FAFB),
      child: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          if (!isEmbed)
            SliverAppBar(
              title: const Text('Motor Coordination & Literacy Progress', style: TextStyle(color: Colors.black87)),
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
                    'Motor Skills Stats',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Color(0xFF1F2937)),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Your handwriting and coordination progress.',
                    style: TextStyle(fontSize: 14, color: Color(0xFF6B7280)),
                  ),
                  const SizedBox(height: 24),
                  _buildPlaceholderState(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlaceholderState() {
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
          Icon(Icons.edit_off_rounded, size: 64, color: Colors.orange.shade200),
          const SizedBox(height: 16),
          const Text(
            'Keep Practicing!',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87),
          ),
          const SizedBox(height: 8),
          const Text(
            'Your detailed motor coordination statistics will appear here soon once enough data is gathered.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.black54),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(child: _buildMiniStat('Sessions', '0', Colors.orange)),
              const SizedBox(width: 16),
              Expanded(child: _buildMiniStat('Accuracy', 'N/A', Colors.blue)),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildMiniStat(String label, String value, MaterialColor color) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        color: color.shade50,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Text(value, style: TextStyle(color: color.shade700, fontSize: 24, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text(label, style: TextStyle(color: color.shade400, fontSize: 13, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
