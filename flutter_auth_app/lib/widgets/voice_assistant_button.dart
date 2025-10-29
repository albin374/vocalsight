import 'package:flutter/material.dart';
import '../services/voice_assistant_service.dart';
import '../screens/ocr_scanner_screen.dart';
import '../screens/whatsapp_messages_screen.dart';
import '../screens/voice_navigation_screen.dart';
import '../screens/guardian_location_screen.dart';
import '../screens/send_email_screen.dart';
// Removed object_detection_screen.dart import
import '../screens/youtube_voice_screen.dart';
import '../screens/news_screen.dart';
import '../screens/yolo_object_detection_screen.dart';
import '../screens/login_screen.dart';
import '../screens/register_screen.dart';

class VoiceAssistantButton extends StatefulWidget {
  final String currentScreen;

  const VoiceAssistantButton({
    super.key,
    required this.currentScreen,
  });

  @override
  State<VoiceAssistantButton> createState() => _VoiceAssistantButtonState();
}

class _VoiceAssistantButtonState extends State<VoiceAssistantButton>
    with SingleTickerProviderStateMixin {
  final VoiceAssistantService _voiceService = VoiceAssistantService();
  bool _isListening = false;
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _voiceService.initialize();

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);

    _scaleAnimation = Tween<double>(begin: 1.0, end: 1.2).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeInOut,
      ),
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    _voiceService.dispose();
    super.dispose();
  }

  Future<void> _handleVoiceCommand() async {
    if (_isListening) return;

    setState(() {
      _isListening = true;
    });

    try {
      await _voiceService.speak('How can I help you?');
      
      final recognizedText = await _voiceService.listen();

      if (recognizedText == null || recognizedText.isEmpty) {
        await _voiceService.speak('Sorry, I did not hear anything. Please try again.');
        setState(() {
          _isListening = false;
        });
        return;
      }

      debugPrint('Voice command recognized: $recognizedText');

      final command = _voiceService.parseCommand(recognizedText);

      if (command == null) {
        await _voiceService.speak('Sorry, I did not understand that command.');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Unrecognized command: "$recognizedText"'),
              backgroundColor: Colors.orange,
            ),
          );
        }
        setState(() {
          _isListening = false;
        });
        return;
      }

      // Execute the command
      await _executeCommand(command, recognizedText);
    } catch (e) {
      debugPrint('Error in voice command: $e');
      await _voiceService.speak('Sorry, something went wrong.');
    } finally {
      setState(() {
        _isListening = false;
      });
    }
  }

  Future<void> _executeCommand(VoiceCommand command, String originalText) async {
    if (!mounted) return;

    switch (command.action) {
      case VoiceAction.help:
        if (widget.currentScreen == 'home') {
          // Provide detailed help information only on home screen
          String helpMessage = 'For accessing the features in VocalSight, please tap the microphone button and tell one of the following commands: ';
          helpMessage += 'To open OCR Scanner, say "open QR scanner" or "open camera". ';
          helpMessage += 'To open WhatsApp messages, say "open WhatsApp" or "show messages". ';
          helpMessage += 'To open voice navigation, say "open navigation" or "navigate". ';
          helpMessage += 'To send guardian location, say "send location" or "guardian alert". ';
          helpMessage += 'To send email, say "send email" or "compose email". ';
          helpMessage += 'To open YouTube voice search, say "open YouTube" or "search YouTube". ';
          helpMessage += 'To read news, say "open news" or "latest news". ';
          helpMessage += 'To use YOLO object detection, say "open YOLO" or "Yolo detection". ';
          helpMessage += 'To go back to the previous page, say "go back" or "back". ';
          helpMessage += 'To go back to login page, say "go to login" or "back to login". ';
          helpMessage += 'To go back to registration page, say "go to register" or "back to register". ';
          helpMessage += 'The microphone button is placed at the bottom center of the screen.';
          
          await _voiceService.speak(helpMessage);
        } else {
          // On other screens, provide a simpler help message
          await _voiceService.speak('To go back to the previous page, say "go back" or "back". For more commands, go to the home screen and ask for help.');
        }
        break;

      case VoiceAction.goToLogin:
        await _voiceService.speak('Going to login page');
        if (mounted) {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (context) => const LoginScreen()),
            (route) => false,
          );
        }
        break;

      case VoiceAction.goToRegister:
        await _voiceService.speak('Going to registration page');
        if (mounted) {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (context) => const RegisterScreen()),
            (route) => false,
          );
        }
        break;

      case VoiceAction.openQRScanner:
        await _voiceService.speak('Opening QR scanner');
        if (mounted) {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const OcrScannerScreen()),
          );
        }
        break;

      case VoiceAction.openWhatsApp:
        await _voiceService.speak('Opening WhatsApp messages');
        if (mounted) {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const WhatsAppMessagesScreen()),
          );
        }
        break;

      case VoiceAction.openNavigation:
        await _voiceService.speak('Opening voice navigation');
        if (mounted) {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const VoiceNavigationScreen()),
          );
        }
        break;

      case VoiceAction.sendLocation:
        await _voiceService.speak('Opening guardian location to send alert');
        if (mounted) {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const GuardianLocationScreen()),
          );
        }
        break;

      case VoiceAction.sendEmail:
        await _voiceService.speak('Opening email composer');
        if (mounted) {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const SendEmailScreen()),
          );
        }
        break;

      case VoiceAction.objectDetection:
        // This action is no longer supported since we removed the object detection screen
        await _voiceService.speak('Object detection feature is not available');
        break;

      case VoiceAction.openYouTube:
        await _voiceService.speak('Opening YouTube voice search');
        if (mounted) {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const YoutubeVoiceScreen()),
          );
        }
        break;

      case VoiceAction.openNews:
        await _voiceService.speak('Opening news');
        if (mounted) {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const NewsScreen()),
          );
        }
        break;

      case VoiceAction.openYoloDetection:
        await _voiceService.speak('Opening YOLO object detection');
        if (mounted) {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const YoloObjectDetectionScreen()),
          );
        }
        break;

      case VoiceAction.goHome:
        await _voiceService.speak('Going to home screen');
        if (mounted) {
          Navigator.popUntil(context, (route) => route.isFirst);
        }
        break;

      case VoiceAction.goBack:
        if (widget.currentScreen == 'home') {
          await _voiceService.speak('Already on home screen');
        } else {
          await _voiceService.speak('Going back to the previous page');
          if (mounted) {
            Navigator.pop(context);
          }
        }
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      bottom: 20,
      left: 0,
      right: 0,
      child: Center(
        child: GestureDetector(
          onTap: _handleVoiceCommand,
          child: AnimatedBuilder(
            animation: _scaleAnimation,
            builder: (context, child) {
              return Transform.scale(
                scale: _isListening ? _scaleAnimation.value : 1.0,
                child: Container(
                  width: 70,
                  height: 70,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: _isListening
                          ? [Colors.red.shade400, Colors.red.shade700]
                          : [Colors.blue.shade400, Colors.blue.shade700],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: _isListening
                            ? Colors.red.withValues(alpha: 0.5)
                            : Colors.blue.withValues(alpha: 0.5),
                        blurRadius: 20,
                        spreadRadius: 5,
                      ),
                    ],
                  ),
                  child: Icon(
                    _isListening ? Icons.mic : Icons.mic_none,
                    color: Colors.white,
                    size: 35,
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}