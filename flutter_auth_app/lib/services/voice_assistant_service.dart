import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:flutter_tts/flutter_tts.dart';

class VoiceAssistantService {
  final stt.SpeechToText _speech = stt.SpeechToText();
  final FlutterTts _flutterTts = FlutterTts();
  bool _isInitialized = false;

  Future<void> initialize() async {
    if (_isInitialized) return;
    
    await _flutterTts.setLanguage("en-US");
    await _flutterTts.setSpeechRate(0.5);
    await _flutterTts.setVolume(1.0);
    await _flutterTts.setPitch(1.0);

    await _speech.initialize(
      onStatus: (status) => debugPrint('Voice Assistant status: $status'),
      onError: (error) => debugPrint('Voice Assistant error: $error'),
    );

    _isInitialized = true;
  }

  Future<void> speak(String text) async {
    await _flutterTts.speak(text);
  }

  Future<String?> listen() async {
    if (!_speech.isAvailable) {
      await initialize();
    }

    if (!_speech.isAvailable) {
      return null;
    }

    String recognizedText = '';
    
    await _speech.listen(
      onResult: (result) {
        recognizedText = result.recognizedWords;
      },
      listenFor: const Duration(seconds: 6), // Increased listening time
      pauseFor: const Duration(seconds: 3),
    );

    // Wait for listening to complete
    await Future.delayed(const Duration(seconds: 7)); // Increased delay
    await _speech.stop();

    return recognizedText.isNotEmpty ? recognizedText : null;
  }

  void dispose() {
    _speech.stop();
    _flutterTts.stop();
  }

  // Parse voice commands
  VoiceCommand? parseCommand(String text) {
    final lowerText = text.toLowerCase();

    // Help command
    if (lowerText.contains('help') || 
        lowerText.contains('how to use') ||
        lowerText.contains('instructions') ||
        lowerText.contains('guide')) {
      return VoiceCommand(
        action: VoiceAction.help,
        parameter: null,
      );
    }

    // Login/Registration commands
    if (lowerText.contains('go to login') || 
        lowerText.contains('login page') ||
        lowerText.contains('back to login')) {
      return VoiceCommand(
        action: VoiceAction.goToLogin,
        parameter: null,
      );
    }

    if (lowerText.contains('go to register') || 
        lowerText.contains('register page') ||
        lowerText.contains('registration page') ||
        lowerText.contains('back to register') ||
        lowerText.contains('sign up')) {
      return VoiceCommand(
        action: VoiceAction.goToRegister,
        parameter: null,
      );
    }

    // Navigation commands
    if (lowerText.contains('open camera') || 
        lowerText.contains('open qr') || 
        lowerText.contains('qr scanner') ||
        lowerText.contains('scan qr') ||
        lowerText.contains('ocr scanner')) {
      return VoiceCommand(
        action: VoiceAction.openQRScanner,
        parameter: null,
      );
    }

    if (lowerText.contains('open whatsapp') || 
        lowerText.contains('whatsapp messages') ||
        lowerText.contains('show messages') ||
        lowerText.contains('messages') ||
        lowerText.contains('whatsapp')) { // Added more keywords
      return VoiceCommand(
        action: VoiceAction.openWhatsApp,
        parameter: null,
      );
    }

    if (lowerText.contains('open navigation') || 
        lowerText.contains('voice navigation') ||
        lowerText.contains('navigate') ||
        lowerText.contains('navigation') ||
        lowerText.contains('open navigator')) { // Added more keywords
      return VoiceCommand(
        action: VoiceAction.openNavigation,
        parameter: null,
      );
    }

    if (lowerText.contains('send location') || 
        lowerText.contains('guardian') ||
        lowerText.contains('alert guardian') ||
        lowerText.contains('emergency') ||
        lowerText.contains('guardian alert') ||
        lowerText.contains('send alert')) { // Added more keywords
      return VoiceCommand(
        action: VoiceAction.sendLocation,
        parameter: null,
      );
    }

    if (lowerText.contains('send email') || 
        lowerText.contains('compose email') ||
        lowerText.contains('email') ||
        lowerText.contains('write email')) { // Added more keywords
      return VoiceCommand(
        action: VoiceAction.sendEmail,
        parameter: null,
      );
    }

    if (lowerText.contains('object detection') || 
        lowerText.contains('detect object') ||
        lowerText.contains('identify object') ||
        lowerText.contains('object') ||
        lowerText.contains('open object')) { // Added more keywords
      return VoiceCommand(
        action: VoiceAction.objectDetection,
        parameter: null,
      );
    }

    if (lowerText.contains('youtube') || 
        lowerText.contains('open youtube') ||
        lowerText.contains('search youtube') ||
        lowerText.contains('open you tube')) { // Added more keywords
      return VoiceCommand(
        action: VoiceAction.openYouTube,
        parameter: null,
      );
    }

    if (lowerText.contains('news') || 
        lowerText.contains('latest news') ||
        lowerText.contains('read news') ||
        lowerText.contains('open news')) { // Added more keywords
      return VoiceCommand(
        action: VoiceAction.openNews,
        parameter: null,
      );
    }

    if (lowerText.contains('yolo') || 
        lowerText.contains('yolo detection') ||
        lowerText.contains('advanced detection') ||
        lowerText.contains('open yolo')) { // Added more keywords
      return VoiceCommand(
        action: VoiceAction.openYoloDetection,
        parameter: null,
      );
    }

    if (lowerText.contains('go home') || 
        lowerText.contains('home screen') ||
        lowerText.contains('main screen') ||
        lowerText.contains('home')) { // Added more keywords
      return VoiceCommand(
        action: VoiceAction.goHome,
        parameter: null,
      );
    }

    if (lowerText.contains('go back') || 
        lowerText.contains('back') ||
        lowerText.contains('go to previous')) { // Added more keywords
      return VoiceCommand(
        action: VoiceAction.goBack,
        parameter: null,
      );
    }

    return null;
  }
}

class VoiceCommand {
  final VoiceAction action;
  final String? parameter;

  VoiceCommand({
    required this.action,
    this.parameter,
  });
}

enum VoiceAction {
  help,
  goToLogin,
  goToRegister,
  openQRScanner,
  openWhatsApp,
  openNavigation,
  sendLocation,
  sendEmail,
  objectDetection,
  openYouTube,
  openNews,
  openYoloDetection,
  goHome,
  goBack,
}