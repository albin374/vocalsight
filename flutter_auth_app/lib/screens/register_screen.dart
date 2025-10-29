import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:flutter_tts/flutter_tts.dart';
import '../services/api_service.dart';
import '../services/voice_assistant_service.dart';
import 'home_screen.dart';
import 'login_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _apiService = ApiService();
  bool _isLoading = false;
  bool _hasSpokenWelcome = false;
  
  // Speech to text
  late stt.SpeechToText _speech;
  bool _isListeningUsername = false;
  bool _isListeningPhone = false;
  bool _isListeningVoiceRegister = false;
  bool _isListeningVoiceCommand = false;
  bool _speechAvailable = false;

  // Text to speech for error announcements
  final FlutterTts _flutterTts = FlutterTts();
  final VoiceAssistantService _voiceService = VoiceAssistantService();
  
  // Voice registration flow state
  bool _isVoiceRegistration = false;
  int _voiceRegistrationStep = 0; // 0 = not started, 1 = username, 2 = phone

  @override
  void initState() {
    super.initState();
    _speech = stt.SpeechToText();
    _initSpeech();
    _initTts();
    _voiceService.initialize();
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

  void _initTts() async {
    await _flutterTts.setLanguage("en-US");
    await _flutterTts.setSpeechRate(0.4);
    await _flutterTts.setVolume(1.0);
    await _flutterTts.setPitch(1.0);
  }

  Future<void> _speakWelcomeMessage() async {
    String welcomeMessage = 'You are now on the registration page of VocalSight. ';
    welcomeMessage += 'Please follow the commands. ';
    welcomeMessage += 'If you don\'t have an account, tap the button in the bottom center and say "register". ';
    welcomeMessage += 'Or if you have an account, say "login" to go to the login page.';
    
    await _flutterTts.speak(welcomeMessage);
  }

  void _initSpeech() async {
    _speechAvailable = await _speech.initialize(
      onStatus: (status) {},
      onError: (error) {},
    );
    setState(() {});
  }

  Future<void> _speakErrorMessage(String message) async {
    await _flutterTts.speak(message);
  }

  void _startListening(bool isUsername) async {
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
      if (isUsername) {
        _isListeningUsername = true;
      } else {
        _isListeningPhone = true;
      }
    });

    await _speech.listen(
      onResult: (result) {
        if (mounted) {
          setState(() {
            String recognizedText = result.recognizedWords;
            
            if (isUsername) {
              // For username, use the text as-is but remove spaces
              _usernameController.text = recognizedText.replaceAll(' ', '_').toLowerCase();
            } else {
              // For phone number, extract only digits
              String digitsOnly = recognizedText.replaceAll(RegExp(r'[^0-9]'), '');
              // Handle phone number validation
              if (digitsOnly.length > 10) {
                // If more than 10 digits, take the last 10
                digitsOnly = digitsOnly.substring(digitsOnly.length - 10);
              }
              _phoneController.text = digitsOnly;
            }
          });
          
          // If final result, stop listening
          if (result.finalResult) {
            _stopListening(isUsername);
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
      if (mounted && (isUsername ? _isListeningUsername : _isListeningPhone)) {
        _stopListening(isUsername);
      }
    });
  }

  void _stopListening(bool isUsername) {
    _speech.stop();
    setState(() {
      if (isUsername) {
        _isListeningUsername = false;
      } else {
        _isListeningPhone = false;
      }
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
    await _speakErrorMessage('Please say "login" to go to the login page or "register" to start registration');

    // Start listening for commands after speaking is complete
    await _speech.listen(
      onResult: (result) async {
        if (mounted && result.finalResult) {
          String command = result.recognizedWords.toLowerCase();
          
          if (command.contains('login')) {
            _speech.stop();
            await _speakErrorMessage('Going to login page');
            if (mounted) {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (context) => const LoginScreen()),
              );
            }
          } else if (command.contains('register')) {
            _speech.stop();
            await _speakErrorMessage('Starting registration process. Please tell your username');
            _startVoiceRegistration();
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

  // Start voice registration flow
  Future<void> _startVoiceRegistration() async {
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
      _isVoiceRegistration = true;
      _voiceRegistrationStep = 1;
      _isListeningVoiceRegister = true;
    });

    // Speak instruction for username
    await _speakErrorMessage('Please tell your username');

    // Listen for username
    await _speech.listen(
      onResult: (result) async {
        if (mounted && result.finalResult) {
          String username = result.recognizedWords.replaceAll(' ', '_').toLowerCase();
          _usernameController.text = username;
          
          setState(() {
            _voiceRegistrationStep = 2;
          });
          
          // Speak instruction for phone number
          await _speakErrorMessage('Please tell your phone number');
          
          // Stop current listening and start listening for phone number
          _speech.stop();
          
          // Listen for phone number
          await _speech.listen(
            onResult: (phoneResult) async {
              if (mounted && phoneResult.finalResult) {
                String phoneNumber = phoneResult.recognizedWords.replaceAll(RegExp(r'[^0-9]'), '');
                // Validate phone number length
                if (phoneNumber.length < 10) {
                  await _speakErrorMessage('Phone number must be at least 10 digits. Please try again.');
                  _speech.stop();
                  setState(() {
                    _isVoiceRegistration = false;
                    _voiceRegistrationStep = 0;
                    _isListeningVoiceRegister = false;
                  });
                  return;
                }
                // Take only last 10 digits if more than 10
                if (phoneNumber.length > 10) {
                  phoneNumber = phoneNumber.substring(phoneNumber.length - 10);
                }
                _phoneController.text = phoneNumber;
                
                setState(() {
                  _voiceRegistrationStep = 3;
                  _isListeningVoiceRegister = false;
                });
                
                // Stop listening
                _speech.stop();
                
                // Automatically register
                await _handleRegister();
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
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _phoneController.dispose();
    _speech.stop();
    _flutterTts.stop();
    _voiceService.dispose();
    super.dispose();
  }

  Future<void> _handleRegister() async {
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
      });

      // Prepend +91 to the phone number before sending to API
      String fullPhoneNumber = '+91${_phoneController.text}';

      final result = await _apiService.register(
        _usernameController.text,
        fullPhoneNumber, // Send the full phone number with +91 prefix
      );

      setState(() {
        _isLoading = false;
        _isVoiceRegistration = false;
        _voiceRegistrationStep = 0;
        _isListeningVoiceRegister = false;
      });

      if (result['success']) {
        String successMessage = result['data']['message'];
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(successMessage),
              backgroundColor: Colors.green,
            ),
          );
          // Announce success message
          await _speakErrorMessage('Welcome ${result['data']['username']}! $successMessage');
        }
        
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => HomeScreen(
                username: result['data']['username'],
                phoneNumber: result['data']['phone_number'],
              ),
            ),
          );
        }
      } else {
        String errorMessage = result['message'];
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(errorMessage),
              backgroundColor: Colors.red,
            ),
          );
          // Announce error message
          await _speakErrorMessage(errorMessage);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Register'),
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
                  Icons.person_add,
                  size: 100,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(height: 40),
                Text(
                  'Create Account',
                  style: Theme.of(context).textTheme.headlineMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 40),
                TextFormField(
                  controller: _usernameController,
                  decoration: InputDecoration(
                    labelText: 'Username',
                    prefixIcon: const Icon(Icons.person),
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _isListeningUsername ? Icons.mic : Icons.mic_none,
                        color: _isListeningUsername ? Colors.red : null,
                      ),
                      onPressed: () {
                        if (_isListeningUsername) {
                          _stopListening(true);
                        } else {
                          _startListening(true);
                        }
                      },
                      tooltip: 'Voice input',
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter a username';
                    }
                    if (value.length < 3) {
                      return 'Username must be at least 3 characters';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 24),
                TextFormField(
                  controller: _phoneController,
                  decoration: InputDecoration(
                    labelText: 'Phone Number',
                    hintText: 'Enter 10 digit number',
                    prefixText: '+91 ',
                    prefixIcon: const Icon(Icons.phone),
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _isListeningPhone ? Icons.mic : Icons.mic_none,
                        color: _isListeningPhone ? Colors.red : null,
                      ),
                      onPressed: () {
                        if (_isListeningPhone) {
                          _stopListening(false);
                        } else {
                          _startListening(false);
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
                    if (digitsOnly.length != 10) {
                      return 'Phone number must be exactly 10 digits';
                    }
                    // Check if entered more than 10 digits
                    if (value.length > 10 && RegExp(r'^[0-9]+$').hasMatch(value)) {
                      return 'Phone number cannot exceed 10 digits';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),
                const SizedBox(height: 24),
                SizedBox(
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _handleRegister,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Theme.of(context).colorScheme.primary,
                      foregroundColor: Colors.white,
                    ),
                    child: _isLoading
                        ? const CircularProgressIndicator(color: Colors.white)
                        : const Text(
                            'Register',
                            style: TextStyle(fontSize: 16),
                          ),
                  ),
                ),
                const SizedBox(height: 16),
                TextButton(
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  child: const Text('Already have an account? Login'),
                ),
                const SizedBox(height: 16),
                // Voice command button - moved below the login link
                Center(
                  child: GestureDetector(
                    onTap: _isListeningVoiceCommand || _isVoiceRegistration ? null : _startListeningForCommands,
                    child: Container(
                      width: 70,
                      height: 70,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          colors: _isListeningVoiceCommand || _isListeningVoiceRegister
                              ? [Colors.red.shade400, Colors.red.shade700]
                              : [Colors.blue.shade400, Colors.blue.shade700],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: _isListeningVoiceCommand || _isListeningVoiceRegister
                                ? Colors.red.withValues(alpha: 0.5)
                                : Colors.blue.withValues(alpha: 0.5),
                            blurRadius: 20,
                            spreadRadius: 5,
                          ),
                        ],
                      ),
                      child: Icon(
                        _isListeningVoiceCommand || _isListeningVoiceRegister ? Icons.mic : Icons.mic_none,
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
                  )
                else if (_isVoiceRegistration)
                  Text(
                    _voiceRegistrationStep == 1 
                        ? 'Listening for username...' 
                        : _voiceRegistrationStep == 2 
                            ? 'Listening for phone number...' 
                            : 'Registering...',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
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