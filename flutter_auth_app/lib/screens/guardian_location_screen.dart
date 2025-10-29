import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:flutter_tts/flutter_tts.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../widgets/voice_assistant_button.dart';

class GuardianLocationScreen extends StatefulWidget {
  const GuardianLocationScreen({super.key});

  @override
  State<GuardianLocationScreen> createState() => _GuardianLocationScreenState();
}

class _GuardianLocationScreenState extends State<GuardianLocationScreen> {
  final stt.SpeechToText _speech = stt.SpeechToText();
  final FlutterTts _flutterTts = FlutterTts();
  final TextEditingController _guardianController = TextEditingController();
  
  bool _isListening = false;
  bool _isListeningForNumber = false;
  bool _isLoading = false;
  bool _hasSpokenPageName = false;
  Position? _currentLocation;
  String _statusMessage = 'Set your guardian\'s phone number';
  String _guardianNumber = '';
  final String _countryCode = '+91'; // Fixed country code for India
  GoogleMapController? _mapController;
  Set<Marker> _markers = {};

  @override
  void initState() {
    super.initState();
    _initializeTts();
    _initializeSpeech();
    _loadGuardianNumber();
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

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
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
    await _flutterTts.speak('You are now at the guardian location');
  }

  Future<void> _loadGuardianNumber() async {
    final prefs = await SharedPreferences.getInstance();
    final savedNumber = prefs.getString('guardian_number') ?? '';
    setState(() {
      _guardianNumber = savedNumber;
      // Remove country code for display if present
      if (savedNumber.startsWith(_countryCode)) {
        _guardianController.text = savedNumber.substring(_countryCode.length);
      } else {
        _guardianController.text = savedNumber;
      }
      if (savedNumber.isNotEmpty) {
        _statusMessage = 'Guardian number saved. Say "send" to share location.';
      }
    });
  }

  Future<void> _saveGuardianNumber() async {
    final numberOnly = _guardianController.text.replaceAll(RegExp(r'[^0-9]'), '');
    
    if (numberOnly.length != 10) {
      await _speak('Please enter a valid 10 digit phone number');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please enter a valid 10 digit phone number')),
        );
      }
      return;
    }
    
    final fullNumber = _countryCode + numberOnly;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('guardian_number', fullNumber);
    setState(() {
      _guardianNumber = fullNumber;
      _statusMessage = 'Guardian number saved!';
    });
    await _speak('Guardian number saved');
  }

  Future<void> _speak(String text) async {
    await _flutterTts.speak(text);
  }

  Future<void> _getCurrentLocation() async {
    setState(() {
      _isLoading = true;
      _statusMessage = 'Getting your current location...';
    });

    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        await _speak('Location services are disabled');
        setState(() {
          _statusMessage = 'Location services are disabled';
          _isLoading = false;
        });
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          await _speak('Location permission denied');
          setState(() {
            _statusMessage = 'Location permission denied';
            _isLoading = false;
          });
          return;
        }
      }

      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      setState(() {
        _currentLocation = position;
        _statusMessage = 'Location acquired. Say "send" to share with guardian.';
        _isLoading = false;
        
        // Update map marker
        _markers = {
          Marker(
            markerId: const MarkerId('current_location'),
            position: LatLng(position.latitude, position.longitude),
            infoWindow: const InfoWindow(title: 'My Location'),
          ),
        };
        
        // Move camera to current location
        if (_mapController != null) {
          _mapController!.animateCamera(
            CameraUpdate.newCameraPosition(
              CameraPosition(
                target: LatLng(position.latitude, position.longitude),
                zoom: 15,
              ),
            ),
          );
        }
      });

      await _speak('Location acquired. Say send to share with your guardian.');
    } catch (e) {
      setState(() {
        _statusMessage = 'Error: ${e.toString()}';
        _isLoading = false;
      });
      await _speak('Error getting location');
    }
  }

  void _startListening() async {
    if (_guardianNumber.isEmpty) {
      await _speak('Please set guardian number first');
      return;
    }

    if (!_speech.isAvailable) {
      await _speak('Speech recognition not available');
      return;
    }

    setState(() {
      _isListening = true;
      _statusMessage = 'Listening... Say "send" to share location';
    });

    await _speak('Say send to share your location');

    await _speech.listen(
      onResult: (result) {
        final words = result.recognizedWords.toLowerCase();
        
        if (words.contains('send')) {
          _stopListening();
          _sendLocationToGuardian();
        }
      },
      listenFor: const Duration(seconds: 10),
      pauseFor: const Duration(seconds: 3),
    );

    Future.delayed(const Duration(seconds: 10), () {
      if (mounted && _isListening) {
        _stopListening();
      }
    });
  }

  void _stopListening() {
    _speech.stop();
    setState(() {
      _isListening = false;
    });
  }

  Future<void> _sendLocationToGuardian() async {
    if (_guardianNumber.isEmpty) {
      await _speak('Please set guardian number first');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please set guardian number first')),
        );
      }
      return;
    }

    if (_currentLocation == null) {
      await _speak('Getting your location first');
      await _getCurrentLocation();
      if (_currentLocation == null) return;
    }

    setState(() {
      _isLoading = true;
      _statusMessage = 'Sending location to guardian...';
    });

    await _speak('Sending your location to guardian');

    final String locationUrl = 
        'https://www.google.com/maps?q=${_currentLocation!.latitude},${_currentLocation!.longitude}';
    
    final String message = 
        'Emergency! My current location is: $locationUrl';

    // WhatsApp URL scheme
    final String whatsappUrl = 
        'https://wa.me/$_guardianNumber?text=${Uri.encodeComponent(message)}';

    final Uri url = Uri.parse(whatsappUrl);
    
    try {
      if (await canLaunchUrl(url)) {
        await launchUrl(url, mode: LaunchMode.externalApplication);
        setState(() {
          _statusMessage = 'Location sent to guardian!';
          _isLoading = false;
        });
        await _speak('Location sent to your guardian successfully');
      } else {
        throw 'Could not launch WhatsApp';
      }
    } catch (e) {
      setState(() {
        _statusMessage = 'Error sending location';
        _isLoading = false;
      });
      await _speak('Could not send location. Please check WhatsApp is installed');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open WhatsApp')),
        );
      }
    }
  }

  void _startListeningForNumber() async {
    if (!_speech.isAvailable) {
      await _speak('Speech recognition not available');
      return;
    }

    setState(() {
      _isListeningForNumber = true;
      _statusMessage = 'Listening for phone number... Say 10 digits';
    });

    await _speak('Please say the 10 digit phone number');

    await _speech.listen(
      onResult: (result) {
        final words = result.recognizedWords.toLowerCase();
        // Remove all non-digits
        final digits = words.replaceAll(RegExp(r'[^0-9]'), '');
        
        if (digits.length >= 10) {
          final phoneNumber = digits.substring(0, 10);
          _guardianController.text = phoneNumber;
          _stopListeningForNumber();
          _speak('Phone number received: $phoneNumber');
        }
      },
      listenFor: const Duration(seconds: 15),
      pauseFor: const Duration(seconds: 3),
    );

    Future.delayed(const Duration(seconds: 15), () {
      if (mounted && _isListeningForNumber) {
        _stopListeningForNumber();
      }
    });
  }

  void _stopListeningForNumber() {
    _speech.stop();
    setState(() {
      _isListeningForNumber = false;
      if (_guardianController.text.isEmpty) {
        _statusMessage = 'No number detected. Please try again.';
      }
    });
  }

  @override
  void dispose() {
    _speech.stop();
    _flutterTts.stop();
    _guardianController.dispose();
    _mapController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Guardian Location'),
        backgroundColor: Colors.red,
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                const SizedBox(height: 10),
                Icon(
                  Icons.emergency_share,
                  size: 80,
                  color: Colors.red,
                ),
                const SizedBox(height: 20),
                
                Text(
                  'Share Location with Guardian',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                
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
                              'Guardian Phone Number (+91)',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            IconButton(
                              onPressed: _isListeningForNumber 
                                  ? _stopListeningForNumber 
                                  : _startListeningForNumber,
                              icon: Icon(
                                _isListeningForNumber ? Icons.mic : Icons.mic_none,
                                color: _isListeningForNumber ? Colors.red : Colors.grey,
                              ),
                              tooltip: 'Speak phone number',
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 16,
                              ),
                              decoration: BoxDecoration(
                                border: Border.all(color: Colors.grey),
                                borderRadius: const BorderRadius.only(
                                  topLeft: Radius.circular(4),
                                  bottomLeft: Radius.circular(4),
                                ),
                              ),
                              child: const Text(
                                '+91',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            Expanded(
                              child: TextField(
                                controller: _guardianController,
                                decoration: const InputDecoration(
                                  hintText: '10 digit number',
                                  prefixIcon: Icon(Icons.phone),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.only(
                                      topRight: Radius.circular(4),
                                      bottomRight: Radius.circular(4),
                                    ),
                                  ),
                                ),
                                keyboardType: TextInputType.phone,
                                maxLength: 10,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: _saveGuardianNumber,
                            child: const Text('Save Guardian Number'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                
                if (_currentLocation != null) ...[
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12.0),
                      child: Column(
                        children: [
                          ListTile(
                            leading: const Icon(Icons.my_location, color: Colors.green),
                            title: const Text('Current Location'),
                            subtitle: Text(
                              'Lat: ${_currentLocation!.latitude.toStringAsFixed(4)}\n'
                              'Lng: ${_currentLocation!.longitude.toStringAsFixed(4)}',
                            ),
                          ),
                          const SizedBox(height: 8),
                          SizedBox(
                            height: 200,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: GoogleMap(
                                initialCameraPosition: CameraPosition(
                                  target: LatLng(
                                    _currentLocation!.latitude,
                                    _currentLocation!.longitude,
                                  ),
                                  zoom: 15,
                                ),
                                markers: _markers,
                                onMapCreated: (controller) {
                                  _mapController = controller;
                                },
                                myLocationEnabled: true,
                                myLocationButtonEnabled: true,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                
                Card(
                  color: Colors.red.shade50,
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
                
                if (_isLoading)
                  const CircularProgressIndicator()
                else ...[
                  SizedBox(
                    width: 140,
                    height: 140,
                    child: FloatingActionButton(
                      onPressed: _isListening ? _stopListening : _startListening,
                      backgroundColor: _isListening ? Colors.orange : Colors.red,
                      child: Icon(
                        _isListening ? Icons.mic : Icons.mic_none,
                        size: 60,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _isListening ? 'Listening... Say "send"' : 'Tap to speak',
                    style: const TextStyle(fontSize: 16),
                  ),
                  const SizedBox(height: 20),
                  
                  if (_guardianNumber.isNotEmpty)
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton.icon(
                        onPressed: _sendLocationToGuardian,
                        icon: const Icon(Icons.send),
                        label: const Text('Send Location Now'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                          foregroundColor: Colors.white,
                          textStyle: const TextStyle(fontSize: 18),
                        ),
                      ),
                    ),
                  const SizedBox(height: 20),
                ],
              ],
            ),
          ),
          const VoiceAssistantButton(currentScreen: 'guardian'),
        ],
      ),
    );
  }
}
