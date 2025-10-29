import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:provider/provider.dart';
import 'package:flutter_tts/flutter_tts.dart';
import '../services/api_service.dart';
import '../services/user_session.dart';
import '../widgets/voice_assistant_button.dart';

class YoloObjectDetectionScreen extends StatefulWidget {
  const YoloObjectDetectionScreen({super.key});

  @override
  State<YoloObjectDetectionScreen> createState() =>
      _YoloObjectDetectionScreenState();
}

class _YoloObjectDetectionScreenState extends State<YoloObjectDetectionScreen> {
  final ImagePicker _picker = ImagePicker();
  final ApiService _apiService = ApiService();
  final FlutterTts _flutterTts = FlutterTts();
  
  File? _selectedImage;
  List<Map<String, dynamic>> _detections = [];
  bool _isProcessing = false;
  bool _hasRecordedAnalytics = false;
  bool _hasSpokenPageName = false;

  @override
  void initState() {
    super.initState();
    _initializeTts();
  }

  Future<void> _initializeTts() async {
    await _flutterTts.setLanguage("en-US");
    await _flutterTts.setSpeechRate(0.5);
    await _flutterTts.setVolume(1.0);
    await _flutterTts.setPitch(1.0);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Record analytics when screen is opened
    _recordAnalytics();
    // Announce page name if not already spoken
    if (!_hasSpokenPageName) {
      _announcePageName();
      setState(() {
        _hasSpokenPageName = true;
      });
    }
  }

  Future<void> _announcePageName() async {
    // Add a small delay to ensure TTS is ready
    await Future.delayed(const Duration(milliseconds: 1000));
    await _flutterTts.speak('You are now at the YOLO object detection');
  }

  void _recordAnalytics() async {
    // Only record once per screen session
    if (_hasRecordedAnalytics) return;
    
    final userSession = Provider.of<UserSession>(context, listen: false);
    if (userSession.currentUser != null) {
      final result = await _apiService.recordAnalytics(
        userSession.currentUser!.id,
        'YOLO Object Detection',
      );
      
      if (result['success']) {
        setState(() {
          _hasRecordedAnalytics = true;
        });
      } else {
        // Handle error silently or log it
        debugPrint('Failed to record analytics: ${result['message']}');
      }
    }
  }

  Future<void> _pickImageFromCamera() async {
    try {
      final XFile? image = await _picker.pickImage(source: ImageSource.camera);
      if (image != null) {
        setState(() {
          _selectedImage = File(image.path);
          _detections = [];
        });
        await _detectObject();
      }
    } catch (e) {
      _showError('Error taking photo: $e');
    }
  }

  Future<void> _pickImageFromGallery() async {
    try {
      final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
      if (image != null) {
        setState(() {
          _selectedImage = File(image.path);
          _detections = [];
        });
        await _detectObject();
      }
    } catch (e) {
      _showError('Error picking image: $e');
    }
  }

  Future<void> _detectObject() async {
    if (_selectedImage == null) {
      debugPrint('ERROR: No image selected');
      return;
    }

    setState(() {
      _isProcessing = true;
      _detections = [];
    });

    try {
      // Create multipart request
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('${ApiService.baseUrl}/detect/'),
      );
      
      // Add image file to request
      final file = await http.MultipartFile.fromPath('file', _selectedImage!.path);
      request.files.add(file);
      
      // Send request
      final response = await request.send();
      
      // Handle response
      if (response.statusCode == 200) {
        final respStr = await response.stream.bytesToString();
        final result = jsonDecode(respStr);
        
        setState(() {
          _detections = List<Map<String, dynamic>>.from(result['detections']);
          _isProcessing = false;
        });
        
        // Announce detection results with voice
        _announceDetectionResults();
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Object detection completed successfully!'),
              backgroundColor: Colors.green,
              duration: Duration(seconds: 2),
            ),
          );
        }
      } else {
        final respStr = await response.stream.bytesToString();
        throw Exception('Server error: ${response.statusCode}, $respStr');
      }
    } catch (e) {
      debugPrint('Detection error: $e');
      setState(() {
        _isProcessing = false;
      });
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error detecting objects: $e\nPlease try again.'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    }
  }

  Future<void> _announceDetectionResults() async {
    if (_detections.isEmpty) {
      await _flutterTts.speak('No objects detected in the image.');
      return;
    }

    // Group detections by label and count occurrences
    final Map<String, int> detectionCounts = {};
    for (var detection in _detections) {
      final label = detection['label'];
      detectionCounts[label] = (detectionCounts[label] ?? 0) + 1;
    }

    // Create announcement message
    String announcement = 'Detected ';
    final entries = detectionCounts.entries.toList();
    
    for (int i = 0; i < entries.length; i++) {
      final entry = entries[i];
      final label = entry.key;
      final count = entry.value;
      
      if (i > 0) {
        announcement += ', ';
        if (i == entries.length - 1) {
          announcement += 'and ';
        }
      }
      
      announcement += '$count ${label}${count > 1 ? 's' : ''}';
    }
    
    announcement += ' in the image.';
    
    // Speak the announcement
    await _flutterTts.speak(announcement);
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }

  @override
  void dispose() {
    _flutterTts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('YOLO Object Detection'),
        backgroundColor: Colors.deepOrange,
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 10),
                Icon(
                  Icons.camera_alt,
                  size: 80,
                  color: Colors.deepOrange,
                ),
                const SizedBox(height: 20),
                
                Text(
                  'YOLOv8 Object Detection',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 10),
                Text(
                  'Detect Humans, Animals, and Objects',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey.shade600,
                    fontWeight: FontWeight.w500,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                
                // Instructions
                Card(
                  color: Colors.deepOrange.shade50,
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.info_outline,
                          color: Colors.deepOrange,
                          size: 32,
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'How to use',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          '1. Take a photo or select from gallery\n'
                          '2. Image is sent to YOLOv8 model for processing\n'
                          '3. Get accurate detection results\n'
                          '4. View detected objects with confidence scores',
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                
                // Camera/Gallery Buttons
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _isProcessing ? null : _pickImageFromCamera,
                        icon: const Icon(Icons.camera_alt),
                        label: const Text('Camera'),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.all(16),
                          backgroundColor: Colors.deepOrange,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _isProcessing ? null : _pickImageFromGallery,
                        icon: const Icon(Icons.photo_library),
                        label: const Text('Gallery'),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.all(16),
                          backgroundColor: Colors.orange,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                
                // Selected Image
                if (_selectedImage != null) ...[
                  Card(
                    elevation: 4,
                    child: Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: Text(
                            'Selected Image',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.file(
                            _selectedImage!,
                            height: 250,
                            width: double.infinity,
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
                
                // Processing Indicator
                if (_isProcessing) ...[
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16.0),
                      child: Column(
                        children: [
                          CircularProgressIndicator(),
                          SizedBox(height: 16),
                          Text('Analyzing image with YOLOv8...'),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
                
                // Detection Results
                if (_detections.isNotEmpty) ...[
                  Card(
                    elevation: 4,
                    color: Colors.deepOrange.shade50,
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        children: [
                          const Text(
                            'Detection Results',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const Divider(),
                          const SizedBox(height: 12),
                          ..._detections.map((detection) {
                            return ListTile(
                              leading: Icon(
                                _getObjectIcon(detection['label']),
                                color: Colors.deepOrange,
                              ),
                              title: Text(
                                detection['label'],
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              trailing: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: Colors.deepOrange.shade100,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  '${(detection['confidence'] * 100).toStringAsFixed(0)}%',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.deepOrange.shade700,
                                  ),
                                ),
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
                const SizedBox(height: 20),
              ],
            ),
          ),
          const VoiceAssistantButton(currentScreen: 'yolo'),
        ],
      ),
    );
  }
  
  IconData _getObjectIcon(String label) {
    final humanLabels = ['person', 'people', 'man', 'woman', 'child', 'baby', 'face', 'hand', 'foot'];
    final animalLabels = ['dog', 'cat', 'bird', 'horse', 'cow', 'sheep', 'pig', 'chicken', 'duck', 
                         'elephant', 'lion', 'tiger', 'bear', 'zebra', 'giraffe', 'monkey', 'fish',
                         'puppy', 'kitten'];
    final vehicleLabels = ['car', 'bicycle', 'motorcycle', 'bus', 'truck', 'airplane', 'train', 'boat'];
    
    if (humanLabels.contains(label.toLowerCase())) {
      return Icons.person;
    } else if (animalLabels.contains(label.toLowerCase())) {
      return Icons.pets;
    } else if (vehicleLabels.contains(label.toLowerCase())) {
      return Icons.directions_car;
    } else {
      return Icons.category;
    }
  }
}