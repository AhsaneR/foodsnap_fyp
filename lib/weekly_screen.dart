import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'history_screen.dart';

class WeeklyScreen extends StatelessWidget {
  final List<ScanHistory> history;

  const WeeklyScreen({super.key, required this.history});

  Map<int, int> _getWeeklyCalories() {
    final now = DateTime.now();
    final Map<int, int> dailyCalories = {0: 0, 1: 0, 2: 0, 3: 0, 4: 0, 5: 0, 6: 0};

    for (final item in history) {
      final diff = now.difference(item.scannedAt).inDays;
      if (diff >= 0 && diff < 7) {
        dailyCalories[6 - diff] = (dailyCalories[6 - diff] ?? 0) + item.result.calories;
      }
    }
    return dailyCalories;
  }

  Map<int, Map<String, int>> _getWeeklyNutrients() {
    final now = DateTime.now();
    final Map<int, Map<String, int>> daily = {};
    for (int i = 0; i < 7; i++) {
      daily[i] = {'protein': 0, 'carbs': 0, 'fats': 0};
    }

    for (final item in history) {
      final diff = now.difference(item.scannedAt).inDays;
      if (diff >= 0 && diff < 7) {
        final idx = 6 - diff;
        daily[idx]!['protein'] =
            (daily[idx]!['protein'] ?? 0) + (item.result.protein ?? 0);
        daily[idx]!['carbs'] =
            (daily[idx]!['carbs'] ?? 0) + (item.result.carbs ?? 0);
        daily[idx]!['fats'] =
            (daily[idx]!['fats'] ?? 0) + (item.result.fats ?? 0);
      }
    }
    return daily;
  }

  String _dayLabel(int index) {
    final now = DateTime.now();
    final day = now.subtract(Duration(days: 6 - index));
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return days[day.weekday - 1];
  }

  int get _totalWeekCalories {
    return _getWeeklyCalories().values.fold(0, (a, b) => a + b);
  }

  int get _totalMeals {
    final now = DateTime.now();
    return history.where((h) {
      final diff = now.difference(h.scannedAt).inDays;
      return diff >= 0 && diff < 7;
    }).length;
  }

  double get _avgDailyCalories {
    final days = _getWeeklyCalories().values.where((v) => v > 0).length;
    if (days == 0) return 0;
    return _totalWeekCalories / days;
  }

  @override
  Widget build(BuildContext context) {
    final weeklyCalories = _getWeeklyCalories();
    final maxCalories = weeklyCalories.values.isEmpty
        ? 2000.0
        : weeklyCalories.values
            .reduce((a, b) => a > b ? a : b)
            .toDouble()
            .clamp(500.0, 5000.0);

    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text(
          '📊 Weekly Summary',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [

            // ── Summary Stats ──────────────────────────────────────
            Row(
              children: [
                _summaryCard(
                  icon: Icons.local_fire_department,
                  iconColor: Colors.orange,
                  label: 'Total Calories',
                  value: '$_totalWeekCalories kcal',
                ),
                const SizedBox(width: 12),
                _summaryCard(
                  icon: Icons.restaurant,
                  iconColor: Colors.green,
                  label: 'Total Meals',
                  value: '$_totalMeals meals',
                ),
              ],
            ),

            const SizedBox(height: 12),

            Row(
              children: [
                _summaryCard(
                  icon: Icons.today,
                  iconColor: Colors.blue,
                  label: 'Daily Average',
                  value: '${_avgDailyCalories.round()} kcal',
                ),
                const SizedBox(width: 12),
                _summaryCard(
                  icon: Icons.flag,
                  iconColor: Colors.purple,
                  label: 'Daily Goal',
                  value: '2000 kcal',
                ),
              ],
            ),

            const SizedBox(height: 20),

            // ── Calorie Bar Chart ──────────────────────────────────
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: const [
                  BoxShadow(
                      color: Colors.black12,
                      blurRadius: 8,
                      offset: Offset(0, 4))
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Calories This Week',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.green[50],
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          'Goal: 2000',
                          style: TextStyle(
                              color: Colors.green[700], fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    height: 200,
                    child: BarChart(
                      BarChartData(
                        alignment: BarChartAlignment.spaceAround,
                        maxY: maxCalories * 1.2,
                        barTouchData: BarTouchData(
                          touchTooltipData: BarTouchTooltipData(
                            getTooltipItem: (group, groupIndex,
                                rod, rodIndex) {
                              return BarTooltipItem(
                                '${rod.toY.round()} kcal',
                                const TextStyle(color: Colors.white),
                              );
                            },
                          ),
                        ),
                        titlesData: FlTitlesData(
                          leftTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: 40,
                              getTitlesWidget: (value, meta) {
                                if (value == 0) return const Text('');
                                return Text(
                                  '${value.round()}',
                                  style: const TextStyle(
                                      fontSize: 10,
                                      color: Colors.grey),
                                );
                              },
                            ),
                          ),
                          rightTitles: const AxisTitles(
                              sideTitles:
                                  SideTitles(showTitles: false)),
                          topTitles: const AxisTitles(
                              sideTitles:
                                  SideTitles(showTitles: false)),
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              getTitlesWidget: (value, meta) {
                                return Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Text(
                                    _dayLabel(value.toInt()),
                                    style: const TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                        gridData: FlGridData(
                          drawHorizontalLine: true,
                          horizontalInterval: 500,
                          getDrawingHorizontalLine: (value) => FlLine(
                            color: Colors.grey[200]!,
                            strokeWidth: 1,
                          ),
                          drawVerticalLine: false,
                        ),
                        borderData: FlBorderData(show: false),
                        extraLinesData: ExtraLinesData(
                          horizontalLines: [
                            HorizontalLine(
                              y: 2000,
                              color: Colors.red.withOpacity(0.5),
                              strokeWidth: 2,
                              dashArray: [5, 5],
                              label: HorizontalLineLabel(
                                show: true,
                                alignment: Alignment.topRight,
                                style: const TextStyle(
                                    color: Colors.red, fontSize: 10),
                                labelResolver: (line) => 'Goal',
                              ),
                            ),
                          ],
                        ),
                        barGroups: List.generate(7, (i) {
                          final calories =
                              weeklyCalories[i]?.toDouble() ?? 0;
                          final color = calories > 2000
                              ? Colors.red
                              : calories > 1500
                                  ? Colors.orange
                                  : Colors.green;
                          return BarChartGroupData(
                            x: i,
                            barRods: [
                              BarChartRodData(
                                toY: calories,
                                color: color,
                                width: 28,
                                borderRadius: const BorderRadius.only(
                                  topLeft: Radius.circular(6),
                                  topRight: Radius.circular(6),
                                ),
                              ),
                            ],
                          );
                        }),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // ── Nutrient Breakdown ─────────────────────────────────
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: const [
                  BoxShadow(
                      color: Colors.black12,
                      blurRadius: 8,
                      offset: Offset(0, 4))
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Weekly Nutrients',
                    style: TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  const SizedBox(height: 16),
                  _weeklyNutrientRow(),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // ── Best & Worst Day ───────────────────────────────────
            _bestWorstCard(weeklyCalories),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _summaryCard({
    required IconData icon,
    required Color iconColor,
    required String label,
    required String value,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [
            BoxShadow(color: Colors.black12, blurRadius: 6)
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: iconColor, size: 28),
            const SizedBox(height: 8),
            Text(label,
                style:
                    TextStyle(color: Colors.grey[500], fontSize: 12)),
            const SizedBox(height: 4),
            Text(value,
                style: const TextStyle(
                    fontWeight: FontWeight.bold, fontSize: 15)),
          ],
        ),
      ),
    );
  }

  Widget _weeklyNutrientRow() {
    final nutrients = _getWeeklyNutrients();
    int totalProtein = 0, totalCarbs = 0, totalFats = 0;
    for (final day in nutrients.values) {
      totalProtein += day['protein'] ?? 0;
      totalCarbs += day['carbs'] ?? 0;
      totalFats += day['fats'] ?? 0;
    }

    final total = totalProtein + totalCarbs + totalFats;

    return Column(
      children: [
        _nutrientRow('Protein', totalProtein, Colors.blue, total),
        const SizedBox(height: 12),
        _nutrientRow('Carbs', totalCarbs, Colors.orange, total),
        const SizedBox(height: 12),
        _nutrientRow('Fats', totalFats, Colors.red, total),
      ],
    );
  }

  Widget _nutrientRow(String label, int value, Color color, int total) {
    final percent = total == 0 ? 0.0 : value / total;
    return Row(
      children: [
        SizedBox(
          width: 60,
          child: Text(label,
              style: const TextStyle(
                  fontSize: 13, fontWeight: FontWeight.bold)),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: percent,
              backgroundColor: Colors.grey[200],
              color: color,
              minHeight: 10,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text('${value}g',
            style: TextStyle(
                color: Colors.grey[600], fontSize: 13)),
      ],
    );
  }

  Widget _bestWorstCard(Map<int, int> weeklyCalories) {
    final nonZero =
        weeklyCalories.entries.where((e) => e.value > 0).toList();
    if (nonZero.isEmpty) {
      return const SizedBox();
    }

    final best = nonZero.reduce((a, b) =>
        (a.value - 2000).abs() < (b.value - 2000).abs() ? a : b);
    final worst = nonZero.reduce((a, b) =>
        (a.value - 2000).abs() > (b.value - 2000).abs() ? a : b);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(color: Colors.black12, blurRadius: 8)
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Day Highlights',
              style:
                  TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.green[50],
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.green[200]!),
                  ),
                  child: Column(
                    children: [
                      const Text('🏆 Best Day',
                          style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.green)),
                      const SizedBox(height: 4),
                      Text(_dayLabel(best.key),
                          style: const TextStyle(fontSize: 18)),
                      Text('${best.value} kcal',
                          style: TextStyle(
                              color: Colors.grey[600], fontSize: 12)),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red[50],
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.red[200]!),
                  ),
                  child: Column(
                    children: [
                      const Text('📉 Needs Work',
                          style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.red)),
                      const SizedBox(height: 4),
                      Text(_dayLabel(worst.key),
                          style: const TextStyle(fontSize: 18)),
                      Text('${worst.value} kcal',
                          style: TextStyle(
                              color: Colors.grey[600], fontSize: 12)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}