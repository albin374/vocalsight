import 'dart:convert';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:notification_listener_service/notification_listener_service.dart';
import '../models/whatsapp_message.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();
  final FlutterTts _flutterTts = FlutterTts();
  
  final List<WhatsAppMessage> _messages = [];
  Function()? onMessagesUpdated;
  StreamSubscription? _notificationSubscription;

  List<WhatsAppMessage> get messages => _messages;
  List<WhatsAppMessage> get unreadMessages =>
      _messages.where((m) => !m.isRead).toList();

  Future<void> initialize() async {
    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const InitializationSettings settings =
        InitializationSettings(android: androidSettings);

    await _notificationsPlugin.initialize(
      settings,
      onDidReceiveNotificationResponse: _onNotificationTap,
    );

    // Initialize TTS
    await _flutterTts.setLanguage("en-US");
    await _flutterTts.setSpeechRate(0.5);
    await _flutterTts.setVolume(1.0);
    await _flutterTts.setPitch(1.0);

    // Load saved messages
    await _loadMessages();
    
    // Don't start listening automatically - wait for permission check
    debugPrint('NotificationService initialized (listener not started yet)');
  }

  Future<void> _loadMessages() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final messagesJson = prefs.getStringList('whatsapp_messages') ?? [];
      
      _messages.clear();
      for (final json in messagesJson) {
        final message = WhatsAppMessage.fromJson(jsonDecode(json));
        _messages.add(message);
      }
      
      _messages.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      onMessagesUpdated?.call();
    } catch (e) {
      // Error loading messages - silently fail
    }
  }

  Future<void> _saveMessages() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final messagesJson = _messages
          .map((m) => jsonEncode(m.toJson()))
          .toList();
      await prefs.setStringList('whatsapp_messages', messagesJson);
    } catch (e) {
      // Error saving messages - silently fail
    }
  }

  // Simulated method to add WhatsApp message
  // In real app, this would be called by notification listener
  Future<void> addWhatsAppMessage({
    required String senderName,
    required String message,
    String? groupName,
  }) async {
    debugPrint('\n>>> addWhatsAppMessage called <<<');
    debugPrint('Sender: $senderName');
    debugPrint('Message: $message');
    debugPrint('Group: $groupName');
    
    final whatsappMessage = WhatsAppMessage(
      senderName: senderName,
      message: message,
      timestamp: DateTime.now(),
      isRead: false,
      groupName: groupName,
    );

    _messages.insert(0, whatsappMessage);
    debugPrint('Message inserted at index 0');
    debugPrint('Total messages now: ${_messages.length}');
    
    await _saveMessages();
    debugPrint('Messages saved to storage');
    
    // Announce new message
    await _announceMessage(whatsappMessage);
    debugPrint('TTS announcement triggered');
    
    // Notify UI
    debugPrint('Calling onMessagesUpdated callback...');
    onMessagesUpdated?.call();
    debugPrint('UI update callback completed\n');
  }

  // Real notification listener implementation
  Future<void> startListeningToNotifications() async {
    try {
      // Stop existing listener first
      await stopListeningToNotifications();
      
      // Check if permission is granted
      final hasPermission = await NotificationListenerService.isPermissionGranted();
      
      debugPrint('=== Notification Listener Status ===');
      debugPrint('Permission granted: $hasPermission');
      
      if (!hasPermission) {
        debugPrint('Notification listener permission not granted');
        return;
      }

      // Start the notification listener
      debugPrint('Starting notification listener stream...');
      _notificationSubscription = NotificationListenerService.notificationsStream.listen(
        (event) {
          debugPrint('Notification received: ${event.packageName}');
          _handleNotification(event);
        },
        onError: (error) {
          debugPrint('Notification listener error: $error');
        },
        onDone: () {
          debugPrint('Notification listener stream closed');
        },
      );
      
      debugPrint('Notification listener started successfully');
      debugPrint('Listening for WhatsApp notifications...');
    } catch (e) {
      debugPrint('Error starting notification listener: $e');
    }
  }

  void _handleNotification(dynamic event) {
    try {
      debugPrint('========================================');
      debugPrint('NOTIFICATION RECEIVED!');
      debugPrint('========================================');
      
      // Filter only WhatsApp notifications
      final packageName = event.packageName?.toLowerCase() ?? '';
      
      debugPrint('Package name: $packageName');
      
      if (!packageName.contains('whatsapp')) {
        debugPrint('❌ Ignoring non-WhatsApp notification from: $packageName');
        return;
      }

      debugPrint('✅ WhatsApp notification detected!');
      
      // Extract notification details
      final title = event.title ?? '';
      final content = event.content ?? '';
      
      debugPrint('Title: "$title"');
      debugPrint('Content: "$content"');
      
      if (title.isEmpty && content.isEmpty) {
        debugPrint('⚠️ Both title and content are empty, ignoring');
        return;
      }

      // Use title or content as fallback
      String senderName = title.isNotEmpty ? title : 'Unknown';
      String message = content.isNotEmpty ? content : title;
      String? groupName;

      // Check if it's a group message (format: "GroupName: SenderName")
      if (title.contains(':')) {
        final parts = title.split(':');
        if (parts.length >= 2) {
          groupName = parts[0].trim();
          senderName = parts[1].trim();
          debugPrint('📱 Group message detected: $groupName');
        }
      }

      debugPrint('👤 Sender: $senderName');
      debugPrint('💬 Message: $message');
      debugPrint('Adding to list...');
      
      // Add the message
      addWhatsAppMessage(
        senderName: senderName,
        message: message,
        groupName: groupName,
      );
      
      debugPrint('✅ Message added successfully!');
      debugPrint('========================================');
      
    } catch (e, stackTrace) {
      debugPrint('❌ ERROR handling notification: $e');
      debugPrint('Stack trace: $stackTrace');
    }
  }

  Future<void> stopListeningToNotifications() async {
    await _notificationSubscription?.cancel();
    _notificationSubscription = null;
  }

  Future<void> _announceMessage(WhatsAppMessage message) async {
    final announcement = 'New message from ${message.senderName}';
    
    await _flutterTts.speak(announcement);
  }

  Future<void> markAsRead(int index) async {
    if (index >= 0 && index < _messages.length) {
      _messages[index] = WhatsAppMessage(
        senderName: _messages[index].senderName,
        message: _messages[index].message,
        timestamp: _messages[index].timestamp,
        isRead: true,
        groupName: _messages[index].groupName,
      );
      await _saveMessages();
      onMessagesUpdated?.call();
    }
  }

  Future<void> markAllAsRead() async {
    for (int i = 0; i < _messages.length; i++) {
      _messages[i] = WhatsAppMessage(
        senderName: _messages[i].senderName,
        message: _messages[i].message,
        timestamp: _messages[i].timestamp,
        isRead: true,
        groupName: _messages[i].groupName,
      );
    }
    await _saveMessages();
    onMessagesUpdated?.call();
  }

  Future<void> deleteMessage(int index) async {
    if (index >= 0 && index < _messages.length) {
      _messages.removeAt(index);
      await _saveMessages();
      onMessagesUpdated?.call();
    }
  }

  Future<void> clearAllMessages() async {
    _messages.clear();
    await _saveMessages();
    onMessagesUpdated?.call();
  }

  void _onNotificationTap(NotificationResponse response) {
    // Handle notification tap - silently process
  }

  Future<void> requestPermissions() async {
    final AndroidFlutterLocalNotificationsPlugin? androidImplementation =
        _notificationsPlugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();

    await androidImplementation?.requestNotificationsPermission();
  }
}
