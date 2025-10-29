import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:flutter_tts/flutter_tts.dart';
import 'package:flutter_email_sender/flutter_email_sender.dart';
import 'package:provider/provider.dart';
import '../services/api_service.dart';
import '../services/user_session.dart';
import '../widgets/voice_assistant_button.dart';

class SendEmailScreen extends StatefulWidget {
  const SendEmailScreen({super.key});

  @override
  State<SendEmailScreen> createState() => _SendEmailScreenState();
}

class _SendEmailScreenState extends State<SendEmailScreen> {
  final stt.SpeechToText _speech = stt.SpeechToText();
  final FlutterTts _flutterTts = FlutterTts();
  final ApiService _apiService = ApiService();
  
  final TextEditingController _fromController = TextEditingController();
  final TextEditingController _toController = TextEditingController();
  final TextEditingController _subjectController = TextEditingController();
  final TextEditingController _bodyController = TextEditingController();
  
  bool _isListening = false;
  bool _hasSpokenPageName = false;
  String _listeningFor = '';
  String _statusMessage = 'Tap a microphone to use voice input';
  bool _hasRecordedAnalytics = false;

  @override
  void initState() {
    super.initState();
    _initializeTts();
    _initializeSpeech();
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
    await _flutterTts.speak('You are now at the send email');
  }

  void _recordAnalytics() async {
    // Only record once per screen session
    if (_hasRecordedAnalytics) return;
    
    final userSession = Provider.of<UserSession>(context, listen: false);
    if (userSession.currentUser != null) {
      final result = await _apiService.recordAnalytics(
        userSession.currentUser!.id,
        'Send Email',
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

  Future<void> _initializeTts() async {
    await _flutterTts.setLanguage("en-US");
    await _flutterTts.setSpeechRate(0.5);
    await _flutterTts.setVolume(1.0);
    await _flutterTts.setPitch(1.0);
  }

  Future<void> _initializeSpeech() async {
    await _speech.initialize(
      onStatus: (status) => debugPrint('Speech status: $status'),
      onError: (error) => debugPrint('Speech error: $error'),
    );
  }

  Future<void> _speak(String text) async {
    await _flutterTts.speak(text);
  }

  Future<void> _startListening(String field) async {
    if (!_speech.isAvailable) {
      await _speak('Speech recognition not available');
      return;
    }

    setState(() {
      _isListening = true;
      _listeningFor = field;
      _statusMessage = 'Listening for $field...';
    });

    String promptText = '';
    switch (field) {
      case 'from':
        promptText = 'Please say your email address';
        break;
      case 'recipient':
        promptText = 'Please say the recipient email address';
        break;
      case 'subject':
        promptText = 'Please say the email subject';
        break;
      case 'body':
        promptText = 'Please say the email message';
        break;
    }
    await _speak(promptText);

    await _speech.listen(
      onResult: (result) {
        final recognizedText = result.recognizedWords;
        
        setState(() {
          switch (field) {
            case 'from':
              _fromController.text = recognizedText.replaceAll(' ', '').toLowerCase();
              break;
            case 'recipient':
              _toController.text = recognizedText.replaceAll(' ', '').toLowerCase();
              break;
            case 'subject':
              _subjectController.text = recognizedText;
              break;
            case 'body':
              _bodyController.text = recognizedText;
              break;
          }
        });

        if (result.finalResult) {
          _stopListening();
        }
      },
      listenFor: const Duration(seconds: 15),
      pauseFor: const Duration(seconds: 3),
    );
  }

  Future<void> _stopListening() async {
    await _speech.stop();
    setState(() {
      _isListening = false;
      _listeningFor = '';
      _statusMessage = 'Voice input complete';
    });
    await _speak('Voice input complete');
  }

  Future<void> _sendEmail() async {
    final from = _fromController.text.trim();
    final to = _toController.text.trim();
    final subject = _subjectController.text.trim();
    final body = _bodyController.text.trim();

    // Validate From email
    if (from.isEmpty) {
      await _speak('Please enter your email address');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please enter your email address (From)'),
            backgroundColor: Colors.orange,
          ),
        );
      }
      return;
    }

    if (!_isValidEmail(from)) {
      await _speak('Please enter a valid sender email address');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please enter a valid sender email address'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    // Validate To email
    if (to.isEmpty) {
      await _speak('Please enter recipient email address');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please enter recipient email'),
            backgroundColor: Colors.orange,
          ),
        );
      }
      return;
    }

    if (!_isValidEmail(to)) {
      await _speak('Please enter a valid recipient email address');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please enter a valid recipient email address'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    await _speak('Sending email...');

    try {
      final Email email = Email(
        body: 'From: $from\n\n$body',
        subject: subject,
        recipients: [to],
        isHTML: false,
      );

      await FlutterEmailSender.send(email);
      
      await _speak('Email sent successfully');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Email sent successfully ✅'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
        
        // Clear fields after successful send
        _fromController.clear();
        _toController.clear();
        _subjectController.clear();
        _bodyController.clear();
      }
    } catch (e) {
      debugPrint('Error sending email: $e');
      await _speak('Failed to send email. Showing email details');
      
      if (mounted) {
        _showEmailDetails(from, to, subject, body);
      }
    }
  }

  bool _isValidEmail(String email) {
    // Basic email validation
    final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    return emailRegex.hasMatch(email);
  }

  void _showEmailDetails(String from, String to, String subject, String body) async {
    await _speak('Showing email details');
    
    if (!mounted) return;
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Email Details'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Email could not be sent. Here are the details:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              if (from.isNotEmpty) ...[
                const Text('From:', style: TextStyle(fontWeight: FontWeight.bold)),
                Text(from),
                const Divider(),
              ],
              const Text('To:', style: TextStyle(fontWeight: FontWeight.bold)),
              Text(to),
              const Divider(),
              if (subject.isNotEmpty) ...[
                const Text('Subject:', style: TextStyle(fontWeight: FontWeight.bold)),
                Text(subject),
                const Divider(),
              ],
              if (body.isNotEmpty) ...[
                const Text('Message:', style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(body),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _speech.stop();
    _flutterTts.stop();
    _fromController.dispose();
    _toController.dispose();
    _subjectController.dispose();
    _bodyController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Send Email'),
        backgroundColor: Colors.teal,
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
                  Icons.email,
                  size: 80,
                  color: Colors.teal,
                ),
                const SizedBox(height: 20),
                
                Text(
                  'Compose Email with Voice',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                
                // Status Card
                Card(
                  color: Colors.teal.shade50,
                  child: Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: Text(
                      _statusMessage,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 14),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                
                // From Field
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'From:',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            IconButton(
                              onPressed: _isListening && _listeningFor == 'from'
                                  ? null
                                  : () => _startListening('from'),
                              icon: Icon(
                                _isListening && _listeningFor == 'from'
                                    ? Icons.mic
                                    : Icons.mic_none,
                                color: _isListening && _listeningFor == 'from'
                                    ? Colors.red
                                    : Colors.teal,
                              ),
                              tooltip: 'Voice input for sender email',
                            ),
                          ],
                        ),
                        TextField(
                          controller: _fromController,
                          decoration: const InputDecoration(
                            hintText: 'your.email@example.com',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.account_circle),
                          ),
                          keyboardType: TextInputType.emailAddress,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                
                // Recipient Field
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'To:',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            IconButton(
                              onPressed: _isListening && _listeningFor == 'recipient'
                                  ? null
                                  : () => _startListening('recipient'),
                              icon: Icon(
                                _isListening && _listeningFor == 'recipient'
                                    ? Icons.mic
                                    : Icons.mic_none,
                                color: _isListening && _listeningFor == 'recipient'
                                    ? Colors.red
                                    : Colors.teal,
                              ),
                              tooltip: 'Voice input for recipient',
                            ),
                          ],
                        ),
                        TextField(
                          controller: _toController,
                          decoration: const InputDecoration(
                            hintText: 'recipient@example.com',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.person),
                          ),
                          keyboardType: TextInputType.emailAddress,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                
                // Subject Field
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Subject:',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            IconButton(
                              onPressed: _isListening && _listeningFor == 'subject'
                                  ? null
                                  : () => _startListening('subject'),
                              icon: Icon(
                                _isListening && _listeningFor == 'subject'
                                    ? Icons.mic
                                    : Icons.mic_none,
                                color: _isListening && _listeningFor == 'subject'
                                    ? Colors.red
                                    : Colors.teal,
                              ),
                              tooltip: 'Voice input for subject',
                            ),
                          ],
                        ),
                        TextField(
                          controller: _subjectController,
                          decoration: const InputDecoration(
                            hintText: 'Email subject',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.subject),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                
                // Body Field
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Message:',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            IconButton(
                              onPressed: _isListening && _listeningFor == 'body'
                                  ? null
                                  : () => _startListening('body'),
                              icon: Icon(
                                _isListening && _listeningFor == 'body'
                                    ? Icons.mic
                                    : Icons.mic_none,
                                color: _isListening && _listeningFor == 'body'
                                    ? Colors.red
                                    : Colors.teal,
                              ),
                              tooltip: 'Voice input for message',
                            ),
                          ],
                        ),
                        TextField(
                          controller: _bodyController,
                          decoration: const InputDecoration(
                            hintText: 'Type or speak your message',
                            border: OutlineInputBorder(),
                            prefixIcon: Icon(Icons.message),
                          ),
                          maxLines: 6,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 30),
                
                // Send Button
                SizedBox(
                  height: 50,
                  child: ElevatedButton.icon(
                    onPressed: _sendEmail,
                    icon: const Icon(Icons.send),
                    label: const Text('Send Email'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.teal,
                      foregroundColor: Colors.white,
                      textStyle: const TextStyle(fontSize: 18),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
              ],
            ),
          ),
          const VoiceAssistantButton(currentScreen: 'email'),
        ],
      ),
    );
  }
}