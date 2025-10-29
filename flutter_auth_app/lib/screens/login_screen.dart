import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:flutter_tts/flutter_tts.dart';
import 'package:provider/provider.dart';
import 'dart:async';
import '../services/api_service.dart';
import '../services/user_session.dart';
import '../models/user.dart';
import 'register_screen.dart';
import 'home_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _phoneController = TextEditingController();
  final _apiService = ApiService();
  bool _isLoading = false;
  bool _hasSpokenWelcome = false;
  
  // Speech to text
  late stt.SpeechToText _speech;
  bool _isListeningPhone = false;
  bool _isListeningVoiceCommand = false;
  bool _speechAvailable = false;
  
  // Text to speech for login announcement
  final FlutterTts _flutterTts = FlutterTts();
  
  @override
  void initState() {
    super.initState();
    _speech = stt.SpeechToText();
    _initSpeech();
    _initTts();
    
    // Add listener to automatically login when phone number is entered
    _phoneController.addListener(_onPhoneInputChanged);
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
  }

  // Function to handle automatic login when phone number is entered
  void _onPhoneInputChanged() {
    // Remove any non-digit characters
    String digitsOnly = _phoneController.text.replaceAll(RegExp(r'[^0-9]'), '');
    
    // If we have at least 10 digits, automatically attempt login
    if (digitsOnly.length >= 10 && !_isLoading) {
      // Add a small delay to ensure user has finished typing
      Future.delayed(const Duration(milliseconds: 500), () {
        if (mounted && !_isLoading) {
          _handleLogin();
        }
      });
    }
  }

  void _initSpeech() async {
    _speechAvailable = await _speech.initialize(
      onStatus: (status) {},
      onError: (error) {},
    );
    setState(() {});
  }

  void _initTts() async {
    await _flutterTts.setLanguage("en-US");
    await _flutterTts.setSpeechRate(0.4);
    await _flutterTts.setVolume(1.0);
    await _flutterTts.setPitch(1.0);
  }
  
  Future<void> _speakWelcomeMessage() async {
    String welcomeMessage = 'You are now on the login page of VocalSight. ';
    welcomeMessage += 'Please enter your registered phone number to login. ';
    welcomeMessage += 'You can also tap the microphone button at the bottom to say "register" if you need to create a new account.';
    
    await _flutterTts.speak(welcomeMessage);
  }
  
  // Method to speak error messages
  Future<void> _speakErrorMessage(String message) async {
    await _flutterTts.speak(message);
  }

  void _startListening() async {
    if (!_speechAvailable) {
      String errorMessage = 'Speech recognition not available';
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Speech recognition not available'),
          backgroundColor: Colors.red,
        ),
      );
      _speakErrorMessage(errorMessage); // Add voice announcement
      return;
    }

    setState(() {
      _isListeningPhone = true;
    });

    await _speech.listen(
      onResult: (result) {
        if (mounted) {
          setState(() {
            // For phone number, extract only digits
            String recognizedText = result.recognizedWords;
            _phoneController.text = recognizedText.replaceAll(RegExp(r'[^0-9]'), '');
          });
          
          // If final result, stop listening
          if (result.finalResult) {
            _stopListening();
          }
        }
      },
      listenFor: const Duration(seconds: 10),
      pauseFor: const Duration(seconds: 5),
      listenOptions: stt.SpeechListenOptions(
        partialResults: true,
        cancelOnError: true,
        listenMode: stt.ListenMode.confirmation,
      ),
    );

    // Auto-stop after duration
    Future.delayed(const Duration(seconds: 10), () {
      if (mounted && _isListeningPhone) {
        _stopListening();
      }
    });
  }

  void _stopListening() {
    _speech.stop();
    setState(() {
      _isListeningPhone = false;
    });
  }
  
  // Start listening for voice commands (login/register)
  Future<void> _startListeningForCommands() async {
    if (!_speechAvailable) {
      String errorMessage = 'Speech recognition not available';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(errorMessage),
          backgroundColor: Colors.red,
        ),
      );
      _speakErrorMessage(errorMessage);
      return;
    }

    setState(() {
      _isListeningVoiceCommand = true;
    });

    // Speak instruction for voice commands
    await _speakErrorMessage('Please say "login" to login or "register" to go to the registration page');

    // Start listening for commands after speaking is complete
    await _speech.listen(
      onResult: (result) async {
        if (mounted && result.finalResult) {
          String command = result.recognizedWords.toLowerCase();
          
          if (command.contains('login')) {
            _speech.stop();
            // For login via voice, we would need to collect phone number
            // For now, we'll just inform the user to enter phone number manually
            await _speakErrorMessage('Please enter your phone number  to login');
          } else if (command.contains('register')) {
            _speech.stop();
            await _speakErrorMessage('Going to registration page');
            if (mounted) {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (context) => const RegisterScreen()),
              );
            }
          } else {
            await _speakErrorMessage('Unrecognized command. Please say "login" or "register"');
            // Continue listening for valid commands
            return;
          }
          
          setState(() {
            _isListeningVoiceCommand = false;
          });
        }
      },
      listenFor: const Duration(seconds: 10),
      pauseFor: const Duration(seconds: 5),
      listenOptions: stt.SpeechListenOptions(
        partialResults: true,
        cancelOnError: true,
        listenMode: stt.ListenMode.confirmation,
      ),
    );

    // Auto-stop after duration
    Future.delayed(const Duration(seconds: 10), () {
      if (mounted && _isListeningVoiceCommand) {
        _stopListeningForCommands();
      }
    });
  }

  void _stopListeningForCommands() {
    _speech.stop();
    setState(() {
      _isListeningVoiceCommand = false;
    });
  }
  
  @override
  void dispose() {
    _phoneController.removeListener(_onPhoneInputChanged);
    _phoneController.dispose();
    _speech.stop();
    _flutterTts.stop();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
      });

      final result = await _apiService.login(_phoneController.text);
      debugPrint('Login API result: $result');

      setState(() {
        _isLoading = false;
      });

      if (result['success']) {
        // Create user object and store in session
        final user = User.fromJson(result['data']);
        debugPrint('User data: ${result['data']}');
        if (mounted) {
          Provider.of<UserSession>(context, listen: false).setUser(user);
        }
        
        String successMessage = result['data']['message'];
        debugPrint('Login success message: $successMessage');
        
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => HomeScreen(
                username: result['data']['username'],
                phoneNumber: result['data']['phone_number'],
                loginSuccessMessage: successMessage, // Pass the success message
              ),
            ),
          );
        }
      } else {
        String errorMessage = result['message'];
        String voiceCommandMessage = '';
        
        // Provide more specific error messages based on the error type
        if (errorMessage.contains('not found')) {
          voiceCommandMessage = 'Phone number not found. Please check your phone number or register for a new account.';
        } else if (errorMessage.contains('Network error')) {
          voiceCommandMessage = 'Network connection error. Please check your internet connection and try again.';
        } else {
          voiceCommandMessage = 'Login failed. $errorMessage';
        }
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(errorMessage),
              backgroundColor: Colors.red,
            ),
          );
          // Announce error message with specific voice commands
          await _speakErrorMessage(voiceCommandMessage);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Login'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Icon(
                  Icons.account_circle,
                  size: 100,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(height: 40),
                Text(
                  'Welcome Back!',
                  style: Theme.of(context).textTheme.headlineMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 40),
                TextFormField(
                  controller: _phoneController,
                  decoration: InputDecoration(
                    labelText: 'Phone Number',
                    prefixIcon: const Icon(Icons.phone),
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _isListeningPhone ? Icons.mic : Icons.mic_none,
                        color: _isListeningPhone ? Colors.red : null,
                      ),
                      onPressed: () {
                        if (_isListeningPhone) {
                          _stopListening();
                        } else {
                          _startListening();
                        }
                      },
                      tooltip: 'Voice input',
                    ),
                  ),
                  keyboardType: TextInputType.phone,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter your phone number';
                    }
                    // Remove any non-digit characters for validation
                    String digitsOnly = value.replaceAll(RegExp(r'[^0-9]'), '');
                    if (digitsOnly.length < 10) {
                      return 'Please enter a valid phone number with at least 10 digits';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 24),
                SizedBox(
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _handleLogin,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Theme.of(context).colorScheme.primary,
                      foregroundColor: Colors.white,
                    ),
                    child: _isLoading
                        ? const CircularProgressIndicator(color: Colors.white)
                        : const Text(
                            'Login',
                            style: TextStyle(fontSize: 16),
                          ),
                  ),
                ),
                const SizedBox(height: 16),
                TextButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const RegisterScreen(),
                      ),
                    );
                  },
                  child: const Text('Don\'t have an account? Register'),
                ),
                const SizedBox(height: 16),
                // Voice command button
                Center(
                  child: GestureDetector(
                    onTap: _isListeningVoiceCommand ? null : _startListeningForCommands,
                    child: Container(
                      width: 70,
                      height: 70,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          colors: _isListeningVoiceCommand
                              ? [Colors.red.shade400, Colors.red.shade700]
                              : [Colors.blue.shade400, Colors.blue.shade700],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: _isListeningVoiceCommand
                                ? Colors.red.withValues(alpha: 0.5)
                                : Colors.blue.withValues(alpha: 0.5),
                            blurRadius: 20,
                            spreadRadius: 5,
                          ),
                        ],
                      ),
                      child: Icon(
                        _isListeningVoiceCommand ? Icons.mic : Icons.mic_none,
                        color: Colors.white,
                        size: 35,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                if (_isListeningVoiceCommand)
                  const Text(
                    'Listening for commands...',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.blue,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}