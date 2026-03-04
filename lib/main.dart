import 'package:flutter/material.dart';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:image_picker/image_picker.dart';

void main() {
  runApp(const PawSenseApp());
}

class PawSenseApp extends StatelessWidget {
  const PawSenseApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'PawSense AI',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFB5A4D6),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
        fontFamily: 'Nunito',
      ),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Uint8List? _imageBytes;
  bool _isLoading = false;
  Map<String, dynamic>? _breedResult;
  Map<String, dynamic>? _moodResult;
  final ImagePicker _picker = ImagePicker();

  Future<void> _pickImage() async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      final bytes = await image.readAsBytes();
      setState(() {
        _imageBytes = bytes;
        _breedResult = null;
        _moodResult = null;
      });
      await _analyze(bytes, image.name);
    }
  }

  Future<void> _analyze(Uint8List bytes, String filename) async {
    setState(() => _isLoading = true);

    try {
      // Breed prediction
      var breedRequest = http.MultipartRequest(
        'POST', Uri.parse('http://localhost:8000/predict/breed'),
      );
      breedRequest.files.add(http.MultipartFile.fromBytes('file', bytes, filename: filename));
      var breedResponse = await breedRequest.send();
      var breedData = json.decode(await breedResponse.stream.bytesToString());

      // Mood prediction
      var moodRequest = http.MultipartRequest(
        'POST', Uri.parse('http://localhost:8000/predict/mood'),
      );
      moodRequest.files.add(http.MultipartFile.fromBytes('file', bytes, filename: filename));
      var moodResponse = await moodRequest.send();
      var moodData = json.decode(await moodResponse.stream.bytesToString());

      setState(() {
        _breedResult = breedData;
        _moodResult = moodData;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  String _getMoodEmoji(String mood) {
    switch (mood) {
      case 'happy': return '😊';
      case 'sad': return '😢';
      case 'angry': return '😠';
      case 'relaxed': return '😌';
      default: return '🐶';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F0FF),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 20),
              const Text('🐾 PawSense AI',
                style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Color(0xFF6B4FA0))),
              const SizedBox(height: 8),
              const Text('Scan your dog to detect breed & mood',
                style: TextStyle(fontSize: 16, color: Color(0xFF9E8CC5))),
              const SizedBox(height: 32),

              // Image area
              GestureDetector(
                onTap: _pickImage,
                child: Container(
                  width: double.infinity,
                  height: 280,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEDE7FF),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: const Color(0xFFB5A4D6), width: 2),
                  ),
                  child: _imageBytes != null
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(22),
                        child: Image.memory(_imageBytes!, fit: BoxFit.cover),
                      )
                    : const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text('🐶', style: TextStyle(fontSize: 60)),
                          SizedBox(height: 12),
                          Text('Tap to upload dog photo',
                            style: TextStyle(fontSize: 16, color: Color(0xFF9E8CC5))),
                        ],
                      ),
                ),
              ),

              const SizedBox(height: 24),

              if (_isLoading)
                const Column(children: [
                  CircularProgressIndicator(color: Color(0xFF6B4FA0)),
                  SizedBox(height: 12),
                  Text('Analyzing your dog...', style: TextStyle(color: Color(0xFF9E8CC5))),
                ]),

              // Breed results
              if (_breedResult != null) ...[
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [BoxShadow(color: Colors.purple.withOpacity(0.1), blurRadius: 10)],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('🐾 Breed Detection',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF6B4FA0))),
                      const SizedBox(height: 12),
                      ...(_breedResult!['predictions'] as List).map((p) => Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(p['breed'], style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEDE7FF),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text('${p['confidence']}%',
                                style: const TextStyle(color: Color(0xFF6B4FA0), fontWeight: FontWeight.bold)),
                            ),
                          ],
                        ),
                      )),
                    ],
                  ),
                ),
              ],

              // Mood results
              if (_moodResult != null) ...[
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [BoxShadow(color: Colors.purple.withOpacity(0.1), blurRadius: 10)],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('😊 Mood Analysis',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF6B4FA0))),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Text(_getMoodEmoji(_moodResult!['mood']), style: const TextStyle(fontSize: 40)),
                          const SizedBox(width: 16),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(_moodResult!['mood'].toString().toUpperCase(),
                                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF6B4FA0))),
                              Text('${_moodResult!['confidence']}% confidence',
                                style: const TextStyle(color: Color(0xFF9E8CC5))),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF5F0FF),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(_moodResult!['tip'],
                          style: const TextStyle(fontSize: 14, color: Color(0xFF6B4FA0))),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}