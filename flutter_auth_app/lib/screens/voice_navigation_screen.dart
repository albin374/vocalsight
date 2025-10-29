import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:flutter_tts/flutter_tts.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geocoding/geocoding.dart';
import '../widgets/voice_assistant_button.dart';

class VoiceNavigationScreen extends StatefulWidget {
  const VoiceNavigationScreen({super.key});

  @override
  State<VoiceNavigationScreen> createState() => _VoiceNavigationScreenState();
}

class _VoiceNavigationScreenState extends State<VoiceNavigationScreen> {
  final stt.SpeechToText _speech = stt.SpeechToText();
  final FlutterTts _flutterTts = FlutterTts();
  
  bool _isListening = false;
  bool _isLoading = false;
  bool _hasSpokenPageName = false;
  String _destination = '';
  Position? _currentLocation;
  String _currentAddress = '';
  String _statusMessage = 'Tap the microphone to speak your destination';
  
  GoogleMapController? _mapController;
  Set<Marker> _markers = {};

  @override
  void initState() {
    super.initState();
    _initializeTts();
    _initializeSpeech();
    _getCurrentLocation();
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
    await _flutterTts.speak('You are now at the voice navigation');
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

  Future<void> _getCurrentLocation() async {
    setState(() {
      _isLoading = true;
      _statusMessage = 'Getting your current location...';
    });

    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        await _speak('Location services are disabled. Please enable location.');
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

      if (permission == LocationPermission.deniedForever) {
        await _speak('Location permissions are permanently denied');
        setState(() {
          _statusMessage = 'Location permissions permanently denied';
          _isLoading = false;
        });
        return;
      }

      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      // Get address from coordinates
      String address = await _getAddressFromCoordinates(position);

      setState(() {
        _currentLocation = position;
        _currentAddress = address;
        _statusMessage = 'Location acquired. Tap microphone to speak destination.';
        _isLoading = false;
        
        // Update map marker
        _markers = {
          Marker(
            markerId: const MarkerId('current_location'),
            position: LatLng(position.latitude, position.longitude),
            infoWindow: InfoWindow(
              title: 'My Location',
              snippet: address,
            ),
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

      await _speak('Current location acquired. You are at $address. Please tell your destination.');
    } catch (e) {
      setState(() {
        _statusMessage = 'Error: ${e.toString()}';
        _isLoading = false;
      });
      await _speak('Error getting location');
    }
  }

  Future<String> _getAddressFromCoordinates(Position position) async {
    try {
      List<Placemark> placemarks = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );

      if (placemarks.isNotEmpty) {
        Placemark place = placemarks[0];
        return '${place.street}, ${place.locality}, ${place.administrativeArea}, ${place.country}';
      }
    } catch (e) {
      debugPrint('Error getting address: $e');
    }
    return 'Address not available';
  }

  Future<void> _speak(String text) async {
    await _flutterTts.speak(text);
  }

  void _startListening() async {
    if (_currentLocation == null) {
      await _speak('Please wait, getting your location');
      return;
    }

    if (!_speech.isAvailable) {
      await _speak('Speech recognition not available');
      return;
    }

    setState(() {
      _isListening = true;
      _statusMessage = 'Listening... Speak your destination';
    });

    await _speak('Where do you want to go?');

    await _speech.listen(
      onResult: (result) {
        setState(() {
          _destination = result.recognizedWords;
        });

        if (result.finalResult) {
          _stopListening();
          _calculateDistance();
        }
      },
      listenFor: const Duration(seconds: 10),
      pauseFor: const Duration(seconds: 5),
    );
  }

  void _stopListening() {
    _speech.stop();
    setState(() {
      _isListening = false;
    });
  }

  Future<void> _calculateDistance() async {
    if (_destination.isEmpty || _currentLocation == null) {
      await _speak('Invalid destination');
      return;
    }

    setState(() {
      _isLoading = true;
      _statusMessage = 'Calculating distance to $_destination...';
    });

    await _speak('Calculating distance to $_destination');

    // Note: For accurate distance, you would need to geocode the destination
    // This is a simplified version
    // In production, use Google Geocoding API to get destination coordinates
    
    // For demo purposes, we'll show a message
    setState(() {
      _statusMessage = 'Ready to navigate to $_destination';
      _isLoading = false;
    });

    await _speak('Ready to navigate to $_destination. Tap Start Navigation to begin.');
  }

  Future<void> _startNavigation() async {
    if (_currentLocation == null || _destination.isEmpty) {
      await _speak('Please specify a destination first');
      return;
    }

    await _speak('Starting navigation to $_destination');

    // Launch Google Maps with directions
    final String googleMapsUrl = 
        'https://www.google.com/maps/dir/?api=1&origin=${_currentLocation!.latitude},${_currentLocation!.longitude}&destination=$_destination&travelmode=driving';

    final Uri url = Uri.parse(googleMapsUrl);
    
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } else {
      await _speak('Could not open Google Maps');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open Google Maps')),
        );
      }
    }
  }

  @override
  void dispose() {
    _speech.stop();
    _flutterTts.stop();
    _mapController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Voice Navigation'),
        backgroundColor: Colors.orange,
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                const SizedBox(height: 10),
                Icon(
                  Icons.navigation,
                  size: 80,
                  color: Colors.orange,
                ),
                const SizedBox(height: 20),
                
                Text(
                  'Voice Navigation',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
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
                              _currentAddress.isNotEmpty 
                                ? _currentAddress 
                                : 'Lat: ${_currentLocation!.latitude.toStringAsFixed(4)}\n'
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
                  color: Colors.orange.shade50,
                  child: Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: Column(
                      children: [
                        Text(
                          _statusMessage,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 14),
                        ),
                        if (_destination.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          const Divider(),
                          const SizedBox(height: 12),
                          ListTile(
                            leading: const Icon(Icons.place, color: Colors.red),
                            title: const Text('Destination'),
                            subtitle: Text(_destination),
                          ),
                        ],
                      ],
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
                      backgroundColor: _isListening ? Colors.red : Colors.orange,
                      child: Icon(
                        _isListening ? Icons.mic : Icons.mic_none,
                        size: 60,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _isListening ? 'Listening...' : 'Tap to speak',
                    style: const TextStyle(fontSize: 16),
                  ),
                  const SizedBox(height: 20),
                  
                  if (_destination.isNotEmpty)
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton.icon(
                        onPressed: _startNavigation,
                        icon: const Icon(Icons.navigation),
                        label: const Text('Start Navigation'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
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
          const VoiceAssistantButton(currentScreen: 'navigation'),
        ],
      ),
    );
  }
}
