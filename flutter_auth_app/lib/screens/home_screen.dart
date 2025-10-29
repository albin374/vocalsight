import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_tts/flutter_tts.dart'; // Add this import
import '../services/user_session.dart';
import 'login_screen.dart';
import 'ocr_scanner_screen.dart';
import 'whatsapp_messages_screen.dart';
import 'voice_navigation_screen.dart';
import 'guardian_location_screen.dart';
import 'send_email_screen.dart';
// Removed object_detection_screen.dart import
import 'yolo_object_detection_screen.dart'; // Add this import
import 'youtube_voice_screen.dart';
import 'news_screen.dart';
import 'settings_screen.dart'; // Add this import
import '../widgets/voice_assistant_button.dart';

class HomeScreen extends StatefulWidget { // Change to StatefulWidget
  final String username;
  final String phoneNumber;
  final String? loginSuccessMessage; // Add this parameter

  const HomeScreen({
    super.key,
    required this.username,
    required this.phoneNumber,
    this.loginSuccessMessage, // Add this parameter
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final FlutterTts _flutterTts = FlutterTts();
  bool _hasSpokenWelcome = false;
  bool _hasSpokenPageName = false;

  @override
  void initState() {
    super.initState();
    _initializeTts();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Speak welcome message only once when the screen is first loaded
    if (!_hasSpokenWelcome) {
      _speakWelcomeMessage();
      setState(() {
        _hasSpokenWelcome = true;
      });
    }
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
    await _flutterTts.speak('You are now at the home screen');
  }

  void _initializeTts() async {
    try {
      await _flutterTts.setLanguage("en-US");
      await _flutterTts.setSpeechRate(0.5);
      await _flutterTts.setVolume(1.0);
      await _flutterTts.setPitch(1.0);
      debugPrint('TTS initialized successfully');
    } catch (e) {
      debugPrint('Error initializing TTS: $e');
    }
  }

  Future<void> _speakWelcomeMessage() async {
    try {
      String welcomeMessage = '';
      
      // Add login success message if provided
      if (widget.loginSuccessMessage != null && widget.loginSuccessMessage!.isNotEmpty) {
        welcomeMessage += '${widget.loginSuccessMessage!} ';
        debugPrint('Login success message: ${widget.loginSuccessMessage}');
      } else {
        debugPrint('No login success message provided');
      }
      
      // Add welcome message with username
      welcomeMessage += 'Welcome ${widget.username} to the VocalSight. ';
      debugPrint('Username: ${widget.username}');
      
      // Add help prompt
      welcomeMessage += 'To know more about the application, tap the button in the bottom center and say help.';
      debugPrint('Complete message: $welcomeMessage');
      
      // Add a small delay to ensure TTS is ready
      await Future.delayed(const Duration(milliseconds: 500));
      await _flutterTts.speak(welcomeMessage);
      debugPrint('Message spoken successfully');
    } catch (e) {
      debugPrint('Error speaking welcome message: $e');
    }
  }

  @override
  void dispose() {
    _flutterTts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final userSession = Provider.of<UserSession>(context);
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('VocalSight'),
        centerTitle: true,
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              // Navigate to settings screen
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const SettingsScreen(),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () {
              userSession.clearUser();
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (context) => const LoginScreen()),
                (route) => false,
              );
            },
          ),
        ],
      ),
      body: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 16.0, right: 16.0, top: 16.0, bottom: 100.0),
            child: GridView.count(
              crossAxisCount: 2,
              mainAxisSpacing: 16,
              crossAxisSpacing: 16,
              childAspectRatio: 1.0,
              children: [
                // OCR Scanner Card
                _buildSquareFeatureCard(
                  context: context,
                  icon: Icons.document_scanner,
                  title: 'OCR Scanner',
                  description: 'Scan and read text',
                  color: Colors.blue,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const OcrScannerScreen(),
                      ),
                    );
                  },
                ),
                
                // WhatsApp Messages Card
                _buildSquareFeatureCard(
                  context: context,
                  icon: Icons.message,
                  title: 'WhatsApp',
                  description: 'View messages',
                  color: const Color(0xFF25D366),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const WhatsAppMessagesScreen(),
                      ),
                    );
                  },
                ),
                
                // Voice Navigation Card
                _buildSquareFeatureCard(
                  context: context,
                  icon: Icons.navigation,
                  title: 'Voice Navigation',
                  description: 'Navigate by voice',
                  color: Colors.orange,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const VoiceNavigationScreen(),
                      ),
                    );
                  },
                ),
                
                // Guardian Location Card
                _buildSquareFeatureCard(
                  context: context,
                  icon: Icons.emergency_share,
                  title: 'Guardian Alert',
                  description: 'Share location',
                  color: Colors.red,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const GuardianLocationScreen(),
                      ),
                    );
                  },
                ),
                
                // Send Email Card
                _buildSquareFeatureCard(
                  context: context,
                  icon: Icons.email,
                  title: 'Send Email',
                  description: 'Voice email composer',
                  color: Colors.teal,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const SendEmailScreen(),
                      ),
                    );
                  },
                ),
                
                // YouTube Voice Search Card
                _buildSquareFeatureCard(
                  context: context,
                  icon: Icons.youtube_searched_for,
                  title: 'YouTube',
                  description: 'Voice search videos',
                  color: Colors.red.shade700,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const YoutubeVoiceScreen(),
                      ),
                    );
                  },
                ),
                
                // News Card
                _buildSquareFeatureCard(
                  context: context,
                  icon: Icons.article,
                  title: 'News',
                  description: 'Latest news & updates',
                  color: Colors.deepPurple,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const NewsScreen(),
                      ),
                    );
                  },
                ),
                
                // YOLO Object Detection Card - Add this card
                _buildSquareFeatureCard(
                  context: context,
                  icon: Icons.auto_awesome,
                  title: 'YOLO Detection',
                  description: 'Advanced object detection',
                  color: Colors.deepOrange,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const YoloObjectDetectionScreen(),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          const VoiceAssistantButton(currentScreen: 'home'),
        ],
      ),
    );
  }
  
  Widget _buildSquareFeatureCard({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String description,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                color.withValues(alpha: 0.1),
                color.withValues(alpha: 0.05),
              ],
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  size: 36,
                  color: color,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Text(
                description,
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.grey.shade600,
                ),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}