import 'package:flutter/material.dart';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'api_service.dart';
import 'face_result.dart';

class FaceScreen extends StatefulWidget {
  const FaceScreen({super.key});

  @override
  FaceScreenState createState() => FaceScreenState();
}

class FaceScreenState extends State<FaceScreen> {
  File? _image;
  FaceResult? _result;
  final picker = ImagePicker();
  bool isLoading = false;
  String? errorMessage;

  Future<void> _analyzeImage(File imageFile) async {
    setState(() {
      isLoading = true;
      _result = null;
      errorMessage = null;
    });
    try {
      final result = await ApiService.analyzeFace(imageFile);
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

  Future<void> _takeSelfie() async {
    final pickedFile = await picker.pickImage(
      source: ImageSource.camera,
      preferredCameraDevice: CameraDevice.front,
    );
    if (pickedFile != null) {
      setState(() => _image = File(pickedFile.path));
      await _analyzeImage(_image!);
    }
  }

  Color _scoreColor(int score) {
    if (score <= 3) return Colors.red;
    if (score <= 6) return Colors.orange;
    return Colors.green;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text('😊 Face Wellness',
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
            // Disclaimer
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.amber[50],
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.amber[300]!),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline, color: Colors.amber[800], size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'This is a fun wellness check, not medical advice. Always consult a doctor for health concerns.',
                      style: TextStyle(fontSize: 12, color: Colors.amber[900]),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // Image box
            Container(
              height: 260,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: const [
                  BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 4))
                ],
              ),
              clipBehavior: Clip.hardEdge,
              child: _image == null
                  ? Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.face_retouching_natural,
                            size: 64, color: Colors.grey[400]),
                        const SizedBox(height: 12),
                        Text('Take a selfie for a wellness check',
                            style: TextStyle(fontSize: 16, color: Colors.grey[500])),
                      ],
                    )
                  : Image.file(_image!, fit: BoxFit.cover, width: double.infinity),
            ),

            const SizedBox(height: 16),

            // Selfie button
            ElevatedButton.icon(
              onPressed: isLoading ? null : _takeSelfie,
              icon: const Icon(Icons.camera_front),
              label: const Text('Take Selfie'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
            ),

            const SizedBox(height: 20),

            // Loading
            if (isLoading)
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Column(
                  children: [
                    CircularProgressIndicator(color: Colors.green),
                    SizedBox(height: 12),
                    Text('Analyzing your wellness...',
                        style: TextStyle(fontSize: 16, color: Colors.grey)),
                  ],
                ),
              ),

            // Error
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
                          style: const TextStyle(color: Colors.red)),
                    ),
                  ],
                ),
              ),

            // Result
            if (_result != null) ...[
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: const [
                    BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 4))
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header with score
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: _scoreColor(_result!.wellnessScore),
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(16),
                          topRight: Radius.circular(16),
                        ),
                      ),
                      child: Column(
                        children: [
                          Text(_result!.overallStatus,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold)),
                          const SizedBox(height: 8),
                          Text('Wellness Score: ${_result!.wellnessScore}/10',
                              style: const TextStyle(
                                  color: Colors.white, fontSize: 16)),
                        ],
                      ),
                    ),

                    // Condition cards
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          _conditionRow(Icons.water_drop, 'Hydration',
                              _result!.hydrationLevel ?? 'N/A', Colors.blue),
                          const Divider(),
                          _conditionRow(Icons.bedtime, 'Tiredness',
                              _result!.tirednessLevel ?? 'N/A', Colors.purple),
                          const Divider(),
                          _conditionRow(Icons.face, 'Skin',
                              _result!.skinCondition ?? 'N/A', Colors.orange),
                          const Divider(),
                          _conditionRow(Icons.remove_red_eye, 'Eyes',
                              _result!.eyeCondition ?? 'N/A', Colors.teal),
                        ],
                      ),
                    ),

                    // Suggestions
                    if (_result!.suggestions != null &&
                        _result!.suggestions!.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.green[50],
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.green[200]!),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('💡 Wellness Tips',
                                  style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14)),
                              const SizedBox(height: 8),
                              ..._result!.suggestions!.map((tip) => Padding(
                                    padding: const EdgeInsets.only(bottom: 6),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Text('• '),
                                        Expanded(
                                            child: Text(tip,
                                                style: const TextStyle(
                                                    fontSize: 13))),
                                      ],
                                    ),
                                  )),
                            ],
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

  Widget _conditionRow(IconData icon, String label, String value, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(width: 12),
          Text(label,
              style: const TextStyle(
                  fontWeight: FontWeight.bold, fontSize: 14)),
          const Spacer(),
          Flexible(
            child: Text(value,
                textAlign: TextAlign.right,
                style: TextStyle(color: Colors.grey[700], fontSize: 13)),
          ),
        ],
      ),
    );
  }
}