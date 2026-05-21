import 'package:flutter/material.dart';
import 'calorie_result.dart';

class ScanHistory {
  final CalorieResult result;
  final DateTime scannedAt;

  ScanHistory({required this.result, required this.scannedAt});
}

class HistoryScreen extends StatefulWidget {
  final List<ScanHistory> history;
  final Function(int index) onDelete;
  final Function() onClearAll;

  const HistoryScreen({
    super.key,
    required this.history,
    required this.onDelete,
    required this.onClearAll,
  });

  @override
  HistoryScreenState createState() => HistoryScreenState();
}

class HistoryScreenState extends State<HistoryScreen> {
  int _todayCalories() {
    final now = DateTime.now();
    return widget.history
        .where((h) =>
            h.scannedAt.year == now.year &&
            h.scannedAt.month == now.month &&
            h.scannedAt.day == now.day)
        .fold(0, (sum, h) => sum + h.result.calories);
  }

  void _deleteItem(int displayIndex) {
    final actualIndex =
        widget.history.length - 1 - displayIndex;
    final deleted = widget.history[actualIndex];

    widget.onDelete(actualIndex);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${deleted.result.foodName} removed'),
        backgroundColor: Colors.red[400],
      ),
    );
  }

  Color _calorieColor(int calories) {
    if (calories < 200) return Colors.green;
    if (calories < 500) return Colors.orange;
    return Colors.red;
  }

  String _formatTime(DateTime dt) {
    final hour = dt.hour > 12 ? dt.hour - 12 : dt.hour;
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    final minute = dt.minute.toString().padLeft(2, '0');
    return '${dt.day}/${dt.month}/${dt.year}  $hour:$minute $period';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text(
          '📋 History',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          if (widget.history.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep),
              tooltip: 'Clear all',
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: const Text('Clear History'),
                    content: const Text(
                        'Are you sure you want to delete all meals?'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text('Cancel'),
                      ),
                      TextButton(
                        onPressed: () {
                          widget.onClearAll();
                          Navigator.pop(ctx);
                        },
                        child: const Text('Delete All',
                            style: TextStyle(color: Colors.red)),
                      ),
                    ],
                  ),
                );
              },
            ),
        ],
      ),
      body: widget.history.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.history,
                      size: 80, color: Colors.grey[300]),
                  const SizedBox(height: 16),
                  Text(
                    'No meals logged yet!',
                    style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey[400]),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Scan food and tap Log This Meal',
                    style: TextStyle(
                        fontSize: 14, color: Colors.grey[400]),
                  ),
                ],
              ),
            )
          : Column(
              children: [
                // Total calories banner
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  color: Colors.green,
                  child: Column(
                    children: [
                      const Text(
                        'Total Calories Today',
                        style: TextStyle(
                            color: Colors.white70, fontSize: 14),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${_todayCalories()} kcal',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${widget.history.length} meal${widget.history.length == 1 ? '' : 's'} logged',
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 13),
                      ),
                    ],
                  ),
                ),

                // Swipe hint
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 8),
                  color: Colors.orange[50],
                  child: Row(
                    children: [
                      Icon(Icons.swipe_left,
                          size: 16, color: Colors.orange[700]),
                      const SizedBox(width: 6),
                      Text(
                        'Swipe left on a meal to delete it',
                        style: TextStyle(
                            fontSize: 12,
                            color: Colors.orange[700]),
                      ),
                    ],
                  ),
                ),

                // History list
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: widget.history.length,
                    itemBuilder: (context, index) {
                      final item = widget.history[
                          widget.history.length - 1 - index];
                      return Dismissible(
                        key: Key(
                            '${item.result.foodName}_${item.scannedAt}'),
                        direction: DismissDirection.endToStart,
                        onDismissed: (_) => _deleteItem(index),
                        background: Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: Colors.red,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 20),
                          child: const Column(
                            mainAxisAlignment:
                                MainAxisAlignment.center,
                            children: [
                              Icon(Icons.delete,
                                  color: Colors.white),
                              SizedBox(height: 4),
                              Text('Delete',
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 12)),
                            ],
                          ),
                        ),
                        child: _historyCard(item),
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }

  Widget _historyCard(ScanHistory item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
              color: Colors.black12,
              blurRadius: 6,
              offset: Offset(0, 3))
        ],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            color: Colors.green[50],
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(Icons.restaurant,
              color: Colors.green, size: 28),
        ),
        title: Text(
          item.result.foodName,
          style: const TextStyle(
              fontWeight: FontWeight.bold, fontSize: 16),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(Icons.local_fire_department,
                    color: Colors.orange, size: 14),
                const SizedBox(width: 4),
                Text('${item.result.calories} kcal',
                    style: const TextStyle(color: Colors.orange)),
                const SizedBox(width: 12),
                const Icon(Icons.set_meal,
                    color: Colors.blue, size: 14),
                const SizedBox(width: 4),
                Text(item.result.portionSize ?? 'N/A',
                    style: const TextStyle(color: Colors.blue)),
              ],
            ),
            const SizedBox(height: 4),
            if (item.result.protein != null)
              Text(
                'P: ${item.result.protein}g  C: ${item.result.carbs}g  F: ${item.result.fats}g',
                style: TextStyle(
                    color: Colors.grey[500], fontSize: 12),
              ),
            const SizedBox(height: 4),
            Text(
              _formatTime(item.scannedAt),
              style:
                  TextStyle(color: Colors.grey[400], fontSize: 12),
            ),
          ],
        ),
        trailing: Container(
          padding: const EdgeInsets.symmetric(
              horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: _calorieColor(item.result.calories),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            '${item.result.calories}',
            style: const TextStyle(
                color: Colors.white, fontWeight: FontWeight.bold),
          ),
        ),
      ),
    );
  }
}