import 'package:flutter/material.dart';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'api_service.dart';
import 'calorie_result.dart';
import 'history_screen.dart';
import 'chat_screen.dart';
import 'splash_screen.dart';
import 'bmi_screen.dart';
import 'weekly_screen.dart';
import 'storage_service.dart';
import 'face_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: ".env");
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FoodSnap',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.green),
        useMaterial3: true,
      ),
      home: const SplashScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}

// ─── Main Screen with Bottom Nav ──────────────────────────────────────────────

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  MainScreenState createState() => MainScreenState();
}

class MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;
  List<ScanHistory> _history = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    final history = await StorageService.loadHistory();
    setState(() {
      _history = history;
      _isLoading = false;
    });
  }

  Future<void> _addToHistory(ScanHistory item) async {
    setState(() => _history.add(item));
    await StorageService.saveHistory(_history);
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: Colors.white,
        body: Center(
          child: CircularProgressIndicator(color: Colors.green),
        ),
      );
    }

    final screens = [
      HomeScreen(history: _history, onLogMeal: _addToHistory),
      ChatScreen(history: _history),
      HistoryScreen(
        history: _history,
        onDelete: _deleteFromHistory,
        onClearAll: _clearAllHistory,
      ),
      BmiScreen(),
      WeeklyScreen(history: _history),
      FaceScreen(),
    ];

    return Scaffold(
      body: screens[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        type: BottomNavigationBarType.fixed,
        selectedItemColor: Colors.green,
        unselectedItemColor: Colors.grey,
        selectedLabelStyle:
            const TextStyle(fontWeight: FontWeight.bold),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.chat),
            label: 'AI Advisor',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.history),
            label: 'History',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.monitor_weight),
            label: 'BMI',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.bar_chart),
            label: 'Weekly',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.face),
            label: 'Wellness',
),
        ],
      ),
    );
  }

  Future<void> _deleteFromHistory(int index) async {
    setState(() => _history.removeAt(index));
    await StorageService.saveHistory(_history);
  }

  Future<void> _clearAllHistory() async {
    setState(() => _history.clear());
    await StorageService.clearHistory();
  }
}


// ─── Home Screen ──────────────────────────────────────────────────────────────

class HomeScreen extends StatefulWidget {
  final List<ScanHistory> history;
  final Function(ScanHistory) onLogMeal;

  const HomeScreen({
    super.key,
    required this.history,
    required this.onLogMeal,
  });

  @override
  HomeScreenState createState() => HomeScreenState();
}

class HomeScreenState extends State<HomeScreen> {
  File? _image;
  CalorieResult? _result;
  final picker = ImagePicker();
  bool isLoading = false;
  String? errorMessage;
  double _servingMultiplier = 1.0;

  Future<void> _analyzeImage(File imageFile) async {
    setState(() {
      isLoading = true;
      _result = null;
      errorMessage = null;
      _servingMultiplier = 1.0;
    });
    try {
      final result = await ApiService.analyzeFood(imageFile);
      setState(() {
        isLoading = false;
        _result = result;
      });
    } catch (e) {
      setState(() {
        isLoading = false;
        errorMessage = "Failed to analyze image. Please try again.";
      });
    }
  }

  Future<void> _takePhoto() async {
    final pickedFile = await picker.pickImage(source: ImageSource.camera);
    if (pickedFile != null) {
      setState(() => _image = File(pickedFile.path));
      await _analyzeImage(_image!);
    }
  }

  Future<void> _pickFromGallery() async {
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() => _image = File(pickedFile.path));
      await _analyzeImage(_image!);
    }
  }

  Widget _servingChip(String label, double value) {
    final isSelected = _servingMultiplier == value;
    return GestureDetector(
      onTap: () => setState(() => _servingMultiplier = value),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? Colors.green : Colors.grey[200],
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : Colors.grey[700],
            fontWeight:
                isSelected ? FontWeight.bold : FontWeight.normal,
            fontSize: 13,
          ),
        ),
      ),
    );
  }

  Widget _statCard({
    required IconData icon,
    required Color iconColor,
    required String label,
    required String value,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.grey[100],
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: iconColor, size: 20),
                const SizedBox(width: 4),
                Text(label,
                    style: TextStyle(
                        color: Colors.grey[600], fontSize: 12)),
              ],
            ),
            const SizedBox(height: 4),
            Text(value,
                style: const TextStyle(
                    fontSize: 16, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  Widget _nutrientBar(String label, int value, Color color, int max) {
    final percent = (value / max).clamp(0.0, 1.0);
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('$label ${value}g',
              style:
                  const TextStyle(fontSize: 11, color: Colors.grey)),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: percent,
              backgroundColor: Colors.grey[200],
              color: color,
              minHeight: 8,
            ),
          ),
        ],
      ),
    );
  }

  Color _healthScoreColor(int score) {
    if (score <= 3) return Colors.red;
    if (score <= 6) return Colors.orange;
    return Colors.green;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text('🏠 Home',
            style: TextStyle(fontWeight: FontWeight.bold)),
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
            // ── Daily Progress Card ────────────────────────────────────
Builder(builder: (context) {
  final now = DateTime.now();
  final todayCalories = widget.history
      .where((h) =>
          h.scannedAt.year == now.year &&
          h.scannedAt.month == now.month &&
          h.scannedAt.day == now.day)
      .fold(0, (sum, h) => sum + h.result.calories);
  final goal = 2000;
  final percent = (todayCalories / goal).clamp(0.0, 1.0);
  final remaining = goal - todayCalories;
  final color = percent < 0.5
      ? Colors.green
      : percent < 0.85
          ? Colors.orange
          : Colors.red;

  return Container(
    padding: const EdgeInsets.all(16),
    margin: const EdgeInsets.only(bottom: 16),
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
              "Today's Calories",
              style: TextStyle(
                  fontWeight: FontWeight.bold, fontSize: 16),
            ),
            Text(
              '$todayCalories / $goal kcal',
              style: TextStyle(
                  color: color, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: percent,
            backgroundColor: Colors.grey[200],
            color: color,
            minHeight: 12,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              remaining > 0
                  ? '🔥 $remaining kcal remaining'
                  : '⚠️ Goal exceeded by ${-remaining} kcal',
              style: TextStyle(color: color, fontSize: 13),
            ),
            Text(
              '${(percent * 100).round()}%',
              style: TextStyle(
                  color: Colors.grey[500], fontSize: 13),
            ),
          ],
        ),
      ],
    ),
  );
}),

const SizedBox(height: 0),

            // ── Image Box ──────────────────────────────────────────
            Container(
              height: 260,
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
              clipBehavior: Clip.hardEdge,
              child: _image == null
                  ? Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.camera_alt,
                            size: 64, color: Colors.grey[400]),
                        const SizedBox(height: 12),
                        Text('Take a photo of your food',
                            style: TextStyle(
                                fontSize: 16,
                                color: Colors.grey[500])),
                      ],
                    )
                  : Image.file(_image!,
                      fit: BoxFit.cover, width: double.infinity),
            ),

            const SizedBox(height: 16),

            // ── Buttons ────────────────────────────────────────────
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: isLoading ? null : _takePhoto,
                    icon: const Icon(Icons.camera_alt),
                    label: const Text('Camera'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      padding:
                          const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: isLoading ? null : _pickFromGallery,
                    icon: const Icon(Icons.photo_library),
                    label: const Text('Gallery'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green[700],
                      foregroundColor: Colors.white,
                      padding:
                          const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 20),

            // ── Loading ────────────────────────────────────────────
            if (isLoading)
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: const [
                    BoxShadow(color: Colors.black12, blurRadius: 8)
                  ],
                ),
                child: const Column(
                  children: [
                    CircularProgressIndicator(color: Colors.green),
                    SizedBox(height: 12),
                    Text('Analyzing your food...',
                        style: TextStyle(
                            fontSize: 16, color: Colors.grey)),
                  ],
                ),
              ),

            // ── Error ──────────────────────────────────────────────
            if (errorMessage != null)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.red[50],
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.red[200]!),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline, color: Colors.red),
                    const SizedBox(width: 8),
                    Expanded(
                        child: Text(errorMessage!,
                            style:
                                const TextStyle(color: Colors.red))),
                  ],
                ),
              ),

            // ── Result Card ────────────────────────────────────────
            if (_result != null) ...[
              Container(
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

                    // Header
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: const BoxDecoration(
                        color: Colors.green,
                        borderRadius: BorderRadius.only(
                          topLeft: Radius.circular(16),
                          topRight: Radius.circular(16),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.restaurant,
                              color: Colors.white),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _result!.foodName,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold),
                            ),
                          ),
                          if (_result!.mealType != null)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.white24,
                                borderRadius:
                                    BorderRadius.circular(20),
                              ),
                              child: Text(_result!.mealType!,
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12)),
                            ),
                        ],
                      ),
                    ),

                    // Serving Selector
                    Padding(
                      padding:
                          const EdgeInsets.fromLTRB(16, 16, 16, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('How much did you eat?',
                              style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                  color: Colors.grey)),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment:
                                MainAxisAlignment.spaceBetween,
                            children: [
                              _servingChip('1/4', 0.25),
                              _servingChip('1/2', 0.5),
                              _servingChip('3/4', 0.75),
                              _servingChip('1x', 1.0),
                              _servingChip('1.5x', 1.5),
                              _servingChip('2x', 2.0),
                            ],
                          ),
                        ],
                      ),
                    ),

                    // Calories & Portion
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          _statCard(
                            icon: Icons.local_fire_department,
                            iconColor: Colors.orange,
                            label: 'Calories',
                            value:
                                '${(_result!.calories * _servingMultiplier).round()} kcal',
                          ),
                          const SizedBox(width: 12),
                          _statCard(
                            icon: Icons.set_meal,
                            iconColor: Colors.blue,
                            label: 'Portion',
                            value: _result!.portionSize ?? 'N/A',
                          ),
                        ],
                      ),
                    ),

                    // Nutrition Breakdown
                    Padding(
                      padding:
                          const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Nutritional Breakdown',
                              style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16)),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              _nutrientBar(
                                  'Protein',
                                  ((_result!.protein ?? 0) *
                                          _servingMultiplier)
                                      .round(),
                                  Colors.blue,
                                  50),
                              const SizedBox(width: 8),
                              _nutrientBar(
                                  'Carbs',
                                  ((_result!.carbs ?? 0) *
                                          _servingMultiplier)
                                      .round(),
                                  Colors.orange,
                                  100),
                              const SizedBox(width: 8),
                              _nutrientBar(
                                  'Fats',
                                  ((_result!.fats ?? 0) *
                                          _servingMultiplier)
                                      .round(),
                                  Colors.red,
                                  65),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              _nutrientBar(
                                  'Fiber',
                                  ((_result!.fiber ?? 0) *
                                          _servingMultiplier)
                                      .round(),
                                  Colors.green,
                                  30),
                              const SizedBox(width: 8),
                              _nutrientBar(
                                  'Sugar',
                                  ((_result!.sugar ?? 0) *
                                          _servingMultiplier)
                                      .round(),
                                  Colors.pink,
                                  50),
                              const SizedBox(width: 8),
                              const Expanded(child: SizedBox()),
                            ],
                          ),
                        ],
                      ),
                    ),

                    // Health Score
                    Padding(
                      padding:
                          const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: _healthScoreColor(
                                  _result!.healthScore ?? 0)
                              .withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                              color: _healthScoreColor(
                                  _result!.healthScore ?? 0)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Text('Health Score  ',
                                    style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14)),
                                ...List.generate(
                                  10,
                                  (i) => Icon(
                                    i < (_result!.healthScore ?? 0)
                                        ? Icons.circle
                                        : Icons.circle_outlined,
                                    size: 14,
                                    color: _healthScoreColor(
                                        _result!.healthScore ?? 0),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  '${_result!.healthScore ?? 0}/10',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: _healthScoreColor(
                                        _result!.healthScore ?? 0),
                                  ),
                                ),
                              ],
                            ),
                            if (_result!.healthReason != null) ...[
                              const SizedBox(height: 6),
                              Text(_result!.healthReason!,
                                  style:
                                      const TextStyle(fontSize: 13)),
                            ],
                            if (_result!.healthierAlternative !=
                                null) ...[
                              const SizedBox(height: 6),
                              Row(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  const Text('🥗 ',
                                      style:
                                          TextStyle(fontSize: 13)),
                                  Expanded(
                                    child: Text(
                                      _result!.healthierAlternative!,
                                      style: const TextStyle(
                                          fontSize: 13,
                                          fontStyle:
                                              FontStyle.italic),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),

                    // Allergens
                    if (_result!.allergens != null &&
                        _result!.allergens!.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                            16, 0, 16, 16),
                        child: Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: _result!.allergens!
                              .map((a) => Container(
                                    padding:
                                        const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 4),
                                    decoration: BoxDecoration(
                                      color: Colors.red[50],
                                      borderRadius:
                                          BorderRadius.circular(20),
                                      border: Border.all(
                                          color: Colors.red[200]!),
                                    ),
                                    child: Text('⚠️ $a',
                                        style: TextStyle(
                                            color: Colors.red[700],
                                            fontSize: 11)),
                                  ))
                              .toList(),
                        ),
                      ),

                    // Tip
                    if (_result!.notes != null)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                            16, 0, 16, 16),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.green[50],
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                                color: Colors.green[200]!),
                          ),
                          child: Row(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              const Text('💡',
                                  style: TextStyle(fontSize: 16)),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(_result!.notes!,
                                    style: TextStyle(
                                        color: Colors.green[800],
                                        fontSize: 14)),
                              ),
                            ],
                          ),
                        ),
                      ),

                    // Log Meal Button
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                          16, 0, 16, 16),
                      child: ElevatedButton.icon(
                        onPressed: () {
                          final adjustedResult = CalorieResult(
                            foodName: _result!.foodName,
                            calories: (_result!.calories *
                                    _servingMultiplier)
                                .round(),
                            portionSize: _result!.portionSize,
                            notes: _result!.notes,
                            protein: ((_result!.protein ?? 0) *
                                    _servingMultiplier)
                                .round(),
                            carbs: ((_result!.carbs ?? 0) *
                                    _servingMultiplier)
                                .round(),
                            fats: ((_result!.fats ?? 0) *
                                    _servingMultiplier)
                                .round(),
                            fiber: ((_result!.fiber ?? 0) *
                                    _servingMultiplier)
                                .round(),
                            sugar: ((_result!.sugar ?? 0) *
                                    _servingMultiplier)
                                .round(),
                            healthScore: _result!.healthScore,
                            healthReason: _result!.healthReason,
                            healthierAlternative:
                                _result!.healthierAlternative,
                            mealType: _result!.mealType,
                            allergens: _result!.allergens,
                          );
                          widget.onLogMeal(ScanHistory(
                            result: adjustedResult,
                            scannedAt: DateTime.now(),
                          ));
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                '✅ ${adjustedResult.foodName} logged — ${adjustedResult.calories} kcal',
                              ),
                              backgroundColor: Colors.green,
                            ),
                          );
                        },
                        icon: const Icon(Icons.add_circle),
                        label: const Text('Log This Meal'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                          minimumSize:
                              const Size(double.infinity, 48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}