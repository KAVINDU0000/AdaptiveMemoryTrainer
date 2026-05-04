import 'dart:math';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:frontend/motor_coordination/services/motor_progress_service.dart';
import '../../../dyslexia_app/services/app_translations.dart';
import '../../../dyslexia_app/services/language_notifier.dart';

class MotorDashboardTab extends StatefulWidget {
  final bool isEmbed;
  const MotorDashboardTab({super.key, this.isEmbed = false});

  @override
  State<MotorDashboardTab> createState() => _MotorDashboardTabState();
}

class _MotorDashboardTabState extends State<MotorDashboardTab> {
  bool _isLoading = true;
  Map<String, dynamic> _stats = {};

  @override
  void initState() {
    super.initState();
    LanguageNotifier.instance.addListener(_onLangChanged);
    _fetchData();
  }

  void _onLangChanged() { if (mounted) setState(() {}); }

  @override
  void dispose() {
    LanguageNotifier.instance.removeListener(_onLangChanged);
    super.dispose();
  }

  Future<void> _fetchData() async {
    final stats = await MotorProgressService.getStats();
    if (mounted) {
      setState(() {
        _stats = stats;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: Colors.deepOrange),
      );
    }

    final int sessions    = _stats['sessions'] as int;
    final int correct     = _stats['correct']  as int;
    final int attempts    = _stats['attempts'] as int;
    final double accuracy = (_stats['accuracy'] as double).clamp(0.0, 100.0);
    final List<Map<String, dynamic>> recent =
        (_stats['recent'] as List).cast<Map<String, dynamic>>();

    return Container(
      color: const Color(0xFFF9FAFB),
      child: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          if (!widget.isEmbed)
            SliverAppBar(
              title: Text(
                AppTranslations.t('motor_dashboard_title'),
                style: const TextStyle(color: Colors.black87),
              ),
              backgroundColor: Colors.white,
              elevation: 0,
              iconTheme: IconThemeData(color: Colors.black87),
            ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    AppTranslations.t('motor_stats_title'),
                    style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1F2937)),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    AppTranslations.t('motor_stats_desc'),
                    style: const TextStyle(fontSize: 14, color: Color(0xFF6B7280)),
                  ),
                  const SizedBox(height: 24),
                  if (sessions == 0)
                    _buildEmptyState()
                  else ...[
                    _buildOverviewCard(sessions, correct, attempts, accuracy),
                    const SizedBox(height: 20),
                    _buildAccuracyCard(accuracy),
                    const SizedBox(height: 20),
                    if (recent.isNotEmpty) _buildRecentSessions(recent),
                  ],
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
            BoxShadow(
              color: Colors.black.withAlpha((0.04 * 255).round()),
              blurRadius: 16,
              offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        children: [
          Icon(Icons.edit_off_rounded, size: 64, color: Colors.orange.shade200),
          const SizedBox(height: 16),
          Text(
            AppTranslations.t('motor_no_sessions'),
            style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.black87),
          ),
          const SizedBox(height: 8),
          Text(
            AppTranslations.t('motor_no_sessions_desc'),
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.black54),
          ),
        ],
      ),
    );
  }

  Widget _buildOverviewCard(
      int sessions, int correct, int attempts, double accuracy) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFE65100), Color(0xFFFB8C00)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
            BoxShadow(
              color: Colors.orange.withAlpha((0.3 * 255).round()),
              blurRadius: 14,
              offset: const Offset(0, 6)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppTranslations.t('motor_overall'),
            style: const TextStyle(
                color: Colors.white70,
                fontSize: 14,
                fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _overviewMetric(Icons.sports_esports_rounded, '$sessions', AppTranslations.t('motor_sessions')),
              _overviewMetric(Icons.check_circle_rounded, '$correct', AppTranslations.t('motor_correct')),
              _overviewMetric(Icons.timeline_rounded, '${accuracy.toStringAsFixed(0)}%', AppTranslations.t('motor_accuracy')),
            ],
          ),
        ],
      ),
    );
  }

  Widget _overviewMetric(IconData icon, String value, String label) {
    return Column(
      children: [
        Icon(icon, color: Colors.white, size: 26),
        const SizedBox(height: 6),
        Text(value,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold)),
        const SizedBox(height: 2),
        Text(label,
            style: const TextStyle(color: Colors.white70, fontSize: 11)),
      ],
    );
  }

  Widget _buildAccuracyCard(double accuracy) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
              color: Colors.black12, blurRadius: 8, offset: Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                AppTranslations.t('motor_letter_accuracy'),
                style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                    color: Color(0xFF1F2937)),
              ),
              Text(
                '${accuracy.toStringAsFixed(1)}%',
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: Colors.orange.shade700),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: accuracy / 100.0,
              minHeight: 12,
              backgroundColor: Colors.orange.shade50,
              valueColor:
                  AlwaysStoppedAnimation<Color>(Colors.orange.shade400),
            ),
          ),
          const SizedBox(height: 12),
          Row(children: [
            _levelBadge(AppTranslations.t('motor_beginner'),   0,  40,  accuracy),
            const SizedBox(width: 8),
            _levelBadge(AppTranslations.t('motor_developing'), 40, 70,  accuracy),
            const SizedBox(width: 8),
            _levelBadge(AppTranslations.t('motor_proficient'), 70, 90,  accuracy),
            const SizedBox(width: 8),
            _levelBadge(AppTranslations.t('motor_expert'),     90, 101, accuracy),
          ]),
        ],
      ),
    );
  }

  Widget _levelBadge(String label, int lo, int hi, double accuracy) {
    final active = accuracy >= lo && accuracy < hi;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 6),
        decoration: BoxDecoration(
          color: active ? Colors.orange.shade400 : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w700,
              color: active ? Colors.white : Colors.black38),
        ),
      ),
    );
  }

  Widget _buildRecentSessions(List<Map<String, dynamic>> recent) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
              color: Colors.black12, blurRadius: 8, offset: Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 4),
            child: Text(
              AppTranslations.t('motor_recent_sessions'),
              style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1F2937)),
            ),
          ),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: min(recent.length, 7),
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (ctx, i) {
              final s        = recent[i];
              final int c    = s['correct']  as int;
              final int att  = s['attempts'] as int;
              final double a = att > 0 ? c / att * 100 : 0;
              DateTime? date;
              try { date = DateTime.parse(s['date'] as String); } catch (_) {}

              final Color col = a >= 70
                  ? Colors.green
                  : a >= 40 ? Colors.orange : Colors.red;

              return ListTile(
                leading: CircleAvatar(
                  backgroundColor: col.withAlpha((0.15 * 255).round()),
                  child: Icon(Icons.edit_rounded, color: col, size: 20),
                ),
                title: Text(
                  '${AppTranslations.t('motor_session')} ${recent.length - i}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(date != null
                    ? DateFormat('MMM dd, hh:mm a').format(date)
                    : AppTranslations.t('motor_recent')),
                trailing: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: col.withAlpha((0.1 * 255).round()),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${a.toStringAsFixed(0)}%  ($c/$att)',
                    style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: col,
                        fontSize: 12),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
