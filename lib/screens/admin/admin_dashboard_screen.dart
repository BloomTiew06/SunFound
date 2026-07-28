import 'package:flutter/material.dart';

import '../../services/analytics_service.dart';
import '../../theme/app_colors.dart';

/// Admin analytics: campus-wide lost/found statistics, recovery rate,
/// most common categories/locations and a monthly reports chart.
class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  final _service = const AnalyticsService();
  late Future<AnalyticsOverview> _future;

  @override
  void initState() {
    super.initState();
    _future = _service.overview();
  }

  Future<void> _refresh() async {
    setState(() => _future = _service.overview());
    await _future;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(automaticallyImplyLeading: false, title: const Text('Admin Dashboard')),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: FutureBuilder<AnalyticsOverview>(
          future: _future,
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final s = snapshot.data!;
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    _StatTile(
                      label: 'Total reports',
                      value: '${s.totalReports}',
                      icon: Icons.inventory_2_outlined,
                    ),
                    _StatTile(
                      label: 'Lost',
                      value: '${s.totalLost}',
                      icon: Icons.help_outline,
                      color: AppColors.lostText,
                    ),
                    _StatTile(
                      label: 'Found',
                      value: '${s.totalFound}',
                      icon: Icons.volunteer_activism_outlined,
                      color: AppColors.foundText,
                    ),
                    _StatTile(
                      label: 'Returned',
                      value: '${s.returned}',
                      icon: Icons.check_circle_outline,
                      color: AppColors.success,
                    ),
                    _StatTile(
                      label: 'Recovery rate',
                      value: '${(s.recoveryRate * 100).round()}%',
                      icon: Icons.trending_up,
                    ),
                    _StatTile(
                      label: 'Students',
                      value: '${s.activeUsers}',
                      icon: Icons.people_outline,
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                _BreakdownCard(
                  title: 'Most common categories',
                  data: s.topCategories,
                ),
                const SizedBox(height: 12),
                _BreakdownCard(
                  title: 'Most common locations',
                  data: s.topLocations,
                ),
                const SizedBox(height: 12),
                _MonthlyCard(data: s.monthlyReports),
                const SizedBox(height: 12),
                if (s.openAbuseFlags > 0)
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.dangerSoft,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.flag_outlined,
                          color: AppColors.danger,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            '${s.openAbuseFlags} open abuse '
                            '${s.openAbuseFlags == 1 ? "flag" : "flags"} '
                            'awaiting review',
                            style: const TextStyle(
                              color: AppColors.danger,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color? color;

  const _StatTile({
    required this.label,
    required this.value,
    required this.icon,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final c = color ?? AppColors.primary;
    final width = (MediaQuery.of(context).size.width - 16 * 2 - 12 * 2) / 3;
    return Container(
      width: width.clamp(96, 240),
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
      decoration: BoxDecoration(
        color: AppColors.cardSoft,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Icon(icon, color: c, size: 22),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: c,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 11.5, color: AppColors.textGrey),
          ),
        ],
      ),
    );
  }
}

class _BreakdownCard extends StatelessWidget {
  final String title;
  final List<MapEntry<String, int>> data;

  const _BreakdownCard({required this.title, required this.data});

  @override
  Widget build(BuildContext context) {
    final max = data.isEmpty
        ? 1
        : data.map((e) => e.value).reduce((a, b) => a > b ? a : b);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardSoft,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          if (data.isEmpty)
            const Text(
              'No data yet',
              style: TextStyle(color: AppColors.textGrey),
            )
          else
            for (final e in data)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    SizedBox(
                      width: 110,
                      child: Text(
                        e.key,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: e.value / max,
                          minHeight: 8,
                          backgroundColor: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${e.value}',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}

class _MonthlyCard extends StatelessWidget {
  final List<MapEntry<String, int>> data;

  const _MonthlyCard({required this.data});

  @override
  Widget build(BuildContext context) {
    final max = data.isEmpty
        ? 1
        : data
              .map((e) => e.value)
              .reduce((a, b) => a > b ? a : b)
              .clamp(1, 999);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardSoft,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Monthly reports',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 140,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final e in data)
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          '${e.value}',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Container(
                          margin: const EdgeInsets.symmetric(horizontal: 5),
                          height: (e.value / max) * 80 + 4,
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          e.key.split(' ').first,
                          style: const TextStyle(
                            fontSize: 10,
                            color: AppColors.textGrey,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
