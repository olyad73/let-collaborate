import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';

class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({super.key});

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  int _touchedPieIndex = -1;

  // ── Sample data ──────────────────────────────────────────────
  final List<_BarData> _weeklyRides = [
    _BarData('Mon', 14),
    _BarData('Tue', 22),
    _BarData('Wed', 18),
    _BarData('Thu', 30),
    _BarData('Fri', 27),
    _BarData('Sat', 10),
    _BarData('Sun', 8),
  ];

  final List<FlSpot> _revenueSpots = [
    FlSpot(0, 120),
    FlSpot(1, 180),
    FlSpot(2, 150),
    FlSpot(3, 210),
    FlSpot(4, 195),
    FlSpot(5, 240),
    FlSpot(6, 220),
  ];

  final List<_PieData> _routeShare = [
    _PieData('Meskel–Bole', 35, const Color(0xFF1976D2)),
    _PieData('Mexico–Piassa', 25, const Color(0xFF43A047)),
    _PieData('Megnagna–Bole', 20, const Color(0xFFFB8C00)),
    _PieData('Other', 20, const Color(0xFFE53935)),
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FB),
      appBar: AppBar(
        title: const Text(
          'Statistics',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: colorScheme.primary,
        foregroundColor: Colors.white,
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: const [
            Tab(text: 'Rides'),
            Tab(text: 'Revenue'),
            Tab(text: 'Routes'),
          ],
        ),
      ),
      body: Column(
        children: [
          _SummaryRow(
            items: [
              _SummaryItem(
                label: 'Total Rides',
                value: '129',
                icon: Icons.directions_bus,
                color: colorScheme.primary,
              ),
              _SummaryItem(
                label: 'Revenue (ETB)',
                value: '1,315',
                icon: Icons.payments_outlined,
                color: const Color(0xFF43A047),
              ),
              _SummaryItem(
                label: 'Active Routes',
                value: '5',
                icon: Icons.route,
                color: const Color(0xFFFB8C00),
              ),
            ],
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildBarChart(colorScheme),
                _buildLineChart(colorScheme),
                _buildPieChart(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Bar Chart ────────────────────────────────────────────────
  Widget _buildBarChart(ColorScheme colorScheme) {
    final maxY =
        _weeklyRides.map((e) => e.value).reduce((a, b) => a > b ? a : b) + 8;

    return _ChartCard(
      title: 'Weekly Rides',
      subtitle: 'Number of rides per day this week',
      child: BarChart(
        BarChartData(
          maxY: maxY,
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (_) => colorScheme.primary.withOpacity(0.85),
              getTooltipItem: (group, groupIndex, rod, rodIndex) {
                return BarTooltipItem(
                  '${_weeklyRides[group.x].label}\n',
                  const TextStyle(
                      color: Colors.white, fontWeight: FontWeight.bold),
                  children: [
                    TextSpan(
                      text: rod.toY.toInt().toString(),
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w400),
                    ),
                  ],
                );
              },
            ),
          ),
          titlesData: FlTitlesData(
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 28,
                getTitlesWidget: (value, meta) {
                  final idx = value.toInt();
                  if (idx < 0 || idx >= _weeklyRides.length) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(_weeklyRides[idx].label,
                        style: const TextStyle(
                            fontSize: 12, color: Colors.black54)),
                  );
                },
              ),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 32,
                interval: 10,
                getTitlesWidget: (value, meta) => Text(
                  value.toInt().toString(),
                  style: const TextStyle(fontSize: 11, color: Colors.black45),
                ),
              ),
            ),
            topTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: 10,
            getDrawingHorizontalLine: (_) =>
                FlLine(color: Colors.grey.shade200, strokeWidth: 1),
          ),
          borderData: FlBorderData(show: false),
          barGroups: _weeklyRides.asMap().entries.map((entry) {
            return BarChartGroupData(
              x: entry.key,
              barRods: [
                BarChartRodData(
                  toY: entry.value.value,
                  color: colorScheme.primary,
                  width: 22,
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(6)),
                  backDrawRodData: BackgroundBarChartRodData(
                    show: true,
                    toY: maxY,
                    color: colorScheme.primary.withOpacity(0.07),
                  ),
                ),
              ],
            );
          }).toList(),
        ),
      ),
    );
  }

  // ── Line Chart ───────────────────────────────────────────────
  Widget _buildLineChart(ColorScheme colorScheme) {
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

    return _ChartCard(
      title: 'Daily Revenue',
      subtitle: 'Revenue in ETB over the past 7 days',
      child: LineChart(
        LineChartData(
          minY: 80,
          maxY: 280,
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipColor: (_) => colorScheme.primary.withOpacity(0.85),
              getTooltipItems: (spots) => spots
                  .map((s) => LineTooltipItem(
                        'ETB ${s.y.toInt()}',
                        const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.bold),
                      ))
                  .toList(),
            ),
          ),
          titlesData: FlTitlesData(
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 28,
                getTitlesWidget: (value, meta) {
                  final idx = value.toInt();
                  if (idx < 0 || idx >= days.length) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(days[idx],
                        style: const TextStyle(
                            fontSize: 12, color: Colors.black54)),
                  );
                },
              ),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 40,
                interval: 40,
                getTitlesWidget: (value, meta) => Text(
                  value.toInt().toString(),
                  style: const TextStyle(fontSize: 11, color: Colors.black45),
                ),
              ),
            ),
            topTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles:
                const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: 40,
            getDrawingHorizontalLine: (_) =>
                FlLine(color: Colors.grey.shade200, strokeWidth: 1),
          ),
          borderData: FlBorderData(show: false),
          lineBarsData: [
            LineChartBarData(
              spots: _revenueSpots,
              isCurved: true,
              curveSmoothness: 0.35,
              color: const Color(0xFF43A047),
              barWidth: 3,
              dotData: FlDotData(
                show: true,
                getDotPainter: (spot, percent, bar, index) =>
                    FlDotCirclePainter(
                  radius: 4,
                  color: Colors.white,
                  strokeWidth: 2.5,
                  strokeColor: const Color(0xFF43A047),
                ),
              ),
              belowBarData: BarAreaData(
                show: true,
                gradient: LinearGradient(
                  colors: [
                    const Color(0xFF43A047).withOpacity(0.25),
                    const Color(0xFF43A047).withOpacity(0.0),
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Pie Chart ────────────────────────────────────────────────
  Widget _buildPieChart() {
    return _ChartCard(
      title: 'Route Popularity',
      subtitle: 'Percentage share of rides per route',
      child: Column(
        children: [
          SizedBox(
            height: 190,
            child: PieChart(
              PieChartData(
                pieTouchData: PieTouchData(
                  touchCallback: (event, response) {
                    setState(() {
                      if (!event.isInterestedForInteractions ||
                          response == null ||
                          response.touchedSection == null) {
                        _touchedPieIndex = -1;
                        return;
                      }
                      _touchedPieIndex =
                          response.touchedSection!.touchedSectionIndex;
                    });
                  },
                ),
                sectionsSpace: 3,
                centerSpaceRadius: 44,
                sections: _routeShare.asMap().entries.map((entry) {
                  final isTouched = entry.key == _touchedPieIndex;
                  return PieChartSectionData(
                    value: entry.value.value,
                    color: entry.value.color,
                    radius: isTouched ? 66 : 54,
                    title: '${entry.value.value.toInt()}%',
                    titleStyle: TextStyle(
                      fontSize: isTouched ? 15 : 13,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 16,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: _routeShare
                .map((d) => Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 12,
                          height: 12,
                          decoration: BoxDecoration(
                            color: d.color,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(d.label,
                            style: const TextStyle(
                                fontSize: 12, color: Colors.black54)),
                      ],
                    ))
                .toList(),
          ),
        ],
      ),
    );
  }
}

// ── Reusable chart card ──────────────────────────────────────────
class _ChartCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget child;

  const _ChartCard(
      {required this.title, required this.subtitle, required this.child});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87)),
            const SizedBox(height: 4),
            Text(subtitle,
                style:
                    TextStyle(fontSize: 13, color: Colors.grey.shade500)),
            const SizedBox(height: 24),
            SizedBox(height: 240, child: child),
          ],
        ),
      ),
    );
  }
}

// ── Summary row ──────────────────────────────────────────────────
class _SummaryRow extends StatelessWidget {
  final List<_SummaryItem> items;
  const _SummaryRow({required this.items});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Theme.of(context).colorScheme.primary,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Row(
        children: items
            .map((item) => Expanded(
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    padding: const EdgeInsets.symmetric(
                        vertical: 12, horizontal: 8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.08),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Icon(item.icon, color: item.color, size: 24),
                        const SizedBox(height: 6),
                        Text(item.value,
                            style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: item.color)),
                        const SizedBox(height: 2),
                        Text(item.label,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                fontSize: 10, color: Colors.black45)),
                      ],
                    ),
                  ),
                ))
            .toList(),
      ),
    );
  }
}

// ── Data models ──────────────────────────────────────────────────
class _BarData {
  final String label;
  final double value;
  _BarData(this.label, this.value);
}

class _PieData {
  final String label;
  final double value;
  final Color color;
  _PieData(this.label, this.value, this.color);
}

class _SummaryItem {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  _SummaryItem(
      {required this.label,
      required this.value,
      required this.icon,
      required this.color});
}
