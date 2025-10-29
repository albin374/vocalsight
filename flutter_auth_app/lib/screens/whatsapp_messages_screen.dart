import 'package:flutter/material.dart';
import 'package:notification_listener_service/notification_listener_service.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:provider/provider.dart';
import 'package:flutter_tts/flutter_tts.dart';
import '../services/api_service.dart';
import '../services/user_session.dart';
import '../services/notification_service.dart';
import '../models/whatsapp_message.dart';
import '../widgets/voice_assistant_button.dart';

class WhatsAppMessagesScreen extends StatefulWidget {
  const WhatsAppMessagesScreen({super.key});

  @override
  State<WhatsAppMessagesScreen> createState() => _WhatsAppMessagesScreenState();
}

class _WhatsAppMessagesScreenState extends State<WhatsAppMessagesScreen> {
  final NotificationService _notificationService = NotificationService();
  final stt.SpeechToText _speechToText = stt.SpeechToText();
  final ApiService _apiService = ApiService();
  final FlutterTts _flutterTts = FlutterTts();
  bool _hasNotificationPermission = false;
  bool _isListening = false;
  String _voiceReply = '';
  bool _hasRecordedAnalytics = false;
  bool _hasSpokenPageName = false;

  @override
  void initState() {
    super.initState();
    _initializeTts();
    _initializeService();
    _notificationService.onMessagesUpdated = () {
      if (mounted) {
        setState(() {});
      }
    };
  }

  void _initializeTts() async {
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
    await _flutterTts.speak('You are now at the WhatsApp messages');
  }

  void _recordAnalytics() async {
    // Only record once per screen session
    if (_hasRecordedAnalytics) return;
    
    final userSession = Provider.of<UserSession>(context, listen: false);
    if (userSession.currentUser != null) {
      final result = await _apiService.recordAnalytics(
        userSession.currentUser!.id,
        'WhatsApp Messages',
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

  Future<void> _initializeService() async {
    await _notificationService.initialize();
    await _checkPermissions();
    
    // Start listener if permission already granted
    if (_hasNotificationPermission) {
      await _notificationService.startListeningToNotifications();
      debugPrint('Listener started on screen init');
    }
    
    setState(() {});
  }

  Future<void> _checkPermissions() async {
    // Check notification listener permission
    final hasNotificationListenerPermission = 
        await NotificationListenerService.isPermissionGranted();
    
    setState(() {
      _hasNotificationPermission = hasNotificationListenerPermission;
    });
  }

  Future<void> _requestNotificationPermission() async {
    // Request notification listener permission
    // This will open settings and wait for user to grant permission
    await NotificationListenerService.requestPermission();
    
    // Recheck permission status
    await _checkPermissions();

    if (!mounted) return;

    if (mounted) {
      if (_hasNotificationPermission) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Notification access granted! Restarting listener...'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
        // Restart the app to ensure listener starts properly
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please restart the app for changes to take effect'),
            backgroundColor: Colors.blue,
            duration: Duration(seconds: 4),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Notification access is required. Please enable it in settings.'),
            backgroundColor: Colors.orange,
            duration: Duration(seconds: 3),
          ),
        );
      }
    }
  }

  Future<void> _openNotificationSettings() async {
    // Request permission which opens settings
    await NotificationListenerService.requestPermission();
    await _checkPermissions();
  }

  Future<void> _initializeSpeech() async {
    try {
      bool available = await _speechToText.initialize(
        onStatus: (status) {
          debugPrint('Speech status: $status');
        },
        onError: (error) {
          debugPrint('Speech error: $error');
        },
      );
      
      if (!available) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Speech recognition not available'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    } catch (e) {
      debugPrint('Error initializing speech: $e');
    }
  }

  Future<void> _startListening() async {
    if (!_speechToText.isAvailable) {
      await _initializeSpeech();
    }
    
    if (_speechToText.isAvailable) {
      setState(() {
        _isListening = true;
        _voiceReply = '';
      });
      
      await _speechToText.listen(
        onResult: (result) {
          setState(() {
            _voiceReply = result.recognizedWords;
          });
        },
        listenOptions: stt.SpeechListenOptions(
          listenMode: stt.ListenMode.confirmation,
        ),
      );
    }
  }

  Future<void> _stopListening() async {
    await _speechToText.stop();
    setState(() {
      _isListening = false;
    });
  }

  @override
  void dispose() {
    _speechToText.stop();
    _flutterTts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final messages = _notificationService.messages;
    final unreadCount = _notificationService.unreadMessages.length;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('WhatsApp Messages'),
            if (unreadCount > 0)
              Text(
                '$unreadCount unread',
                style: const TextStyle(fontSize: 12),
              ),
          ],
        ),
        backgroundColor: const Color(0xFF075E54),
        actions: [
          // Debug: Restart Listener Button
          if (_hasNotificationPermission)
            IconButton(
              icon: const Icon(Icons.refresh),
              tooltip: 'Restart Listener',
              onPressed: () {
                // Capture the ScaffoldMessenger before the async operation
                final scaffoldMessenger = ScaffoldMessenger.of(context);
                _notificationService.startListeningToNotifications().then((_) {
                  if (!mounted) return;
                  scaffoldMessenger.showSnackBar(
                    const SnackBar(
                      content: Text('Listener restarted. Check debug logs.'),
                      duration: Duration(seconds: 2),
                    ),
                  );
                });
              },
            ),
          if (messages.isNotEmpty)
            PopupMenuButton<String>(
              onSelected: (value) async {
                if (value == 'mark_all_read') {
                  await _notificationService.markAllAsRead();
                } else if (value == 'clear_all') {
                  if (!mounted) return;
                  showDialog(
                    context: context,
                    builder: (dialogContext) => AlertDialog(
                      title: const Text('Clear All Messages'),
                      content: const Text(
                        'Are you sure you want to delete all messages?',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(dialogContext),
                          child: const Text('Cancel'),
                        ),
                        ElevatedButton(
                          onPressed: () async {
                            await _notificationService.clearAllMessages();
                            if (dialogContext.mounted) {
                              Navigator.pop(dialogContext);
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red,
                          ),
                          child: const Text('Clear All'),
                        ),
                      ],
                    ),
                  );
                }
              },
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'mark_all_read',
                  child: Text('Mark all as read'),
                ),
                const PopupMenuItem(
                  value: 'clear_all',
                  child: Text('Clear all messages'),
                ),
              ],
            ),
        ],
      ),
      // Add floating action button for voice messaging
      floatingActionButton: _hasNotificationPermission
          ? FloatingActionButton(
              onPressed: _startVoiceMessage,
              backgroundColor: const Color(0xFF25D366),
              child: const Icon(Icons.mic, color: Colors.white),
            )
          : null,
      body: Stack(
        children: [
          Column(
            children: [
              // Permission Status Card
              if (!_hasNotificationPermission)
                Card(
                  margin: const EdgeInsets.all(16),
                  color: Colors.orange.shade50,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        const Icon(Icons.warning, color: Colors.orange, size: 48),
                        const SizedBox(height: 12),
                        const Text(
                          'Notification Permission Required',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'To read WhatsApp messages, please grant notification access.',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            ElevatedButton.icon(
                              onPressed: _requestNotificationPermission,
                              icon: const Icon(Icons.check),
                              label: const Text('Grant Permission'),
                            ),
                            TextButton.icon(
                              onPressed: _openNotificationSettings,
                              icon: const Icon(Icons.settings),
                              label: const Text('Settings'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

              // Info Card
              Card(
                margin: const EdgeInsets.all(16),
                color: _hasNotificationPermission ? Colors.green.shade50 : Colors.blue.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Icon(
                        _hasNotificationPermission ? Icons.check_circle : Icons.info_outline, 
                        color: _hasNotificationPermission ? Colors.green : Colors.blue, 
                        size: 32,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _hasNotificationPermission 
                            ? 'Live WhatsApp Listener Active'
                            : 'Real WhatsApp Integration',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _hasNotificationPermission
                            ? 'Listening for WhatsApp notifications. Send yourself a test message!'
                            : 'Grant notification access to listen to real WhatsApp messages and have them read aloud automatically.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ),

              // Messages List
              Expanded(
                child: messages.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.chat_bubble_outline,
                              size: 80,
                              color: Colors.grey.shade400,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'No messages yet',
                              style: TextStyle(
                                fontSize: 18,
                                color: Colors.grey.shade600,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Messages will appear here',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey.shade500,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Tap + to add a test message',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey.shade500,
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        itemCount: messages.length,
                        itemBuilder: (context, index) {
                          final message = messages[index];
                          return _buildMessageCard(message, index);
                        },
                      ),
              ),
            ],
          ),
          const VoiceAssistantButton(currentScreen: 'whatsapp'),
        ],
      ),
    );
  }

  // Add voice messaging functionality
  Future<void> _startVoiceMessage() async {
    if (!_speechToText.isAvailable) {
      await _initializeSpeech();
    }
    
    if (_speechToText.isAvailable) {
      setState(() {
        _isListening = true;
        _voiceReply = '';
      });
      
      await _speechToText.listen(
        onResult: (result) async {
          setState(() {
            _voiceReply = result.recognizedWords;
          });
          
          // If we have a complete result, send it as a message
          if (result.finalResult && _voiceReply.isNotEmpty) {
            await _sendVoiceMessage(_voiceReply);
          }
        },
        listenFor: const Duration(seconds: 5),
        pauseFor: const Duration(seconds: 2),
        localeId: 'en_US',
      );
      
      // Show a dialog to indicate we're listening
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Listening... Speak your message'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Speech recognition not available'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _sendVoiceMessage(String message) async {
    // Stop listening first
    await _stopListening();
    
    // In a real implementation, this would send the message to WhatsApp
    // For now, we'll just show a notification that the message was "sent"
    // and add it to our message list
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Message prepared: "$message"'),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 3),
        ),
      );
      
      // Add the message to our list as if it was sent
      await _notificationService.addWhatsAppMessage(
        senderName: 'You (Voice)',
        message: message,
        groupName: null,
      );
    }
  }

  Widget _buildMessageCard(WhatsAppMessage message, int index) {
    return Dismissible(
      key: Key('message_$index'),
      background: Container(
        color: Colors.red,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      direction: DismissDirection.endToStart,
      onDismissed: (direction) {
        _notificationService.deleteMessage(index);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Message deleted')),
          );
        }
      },
      child: Card(
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        color: message.isRead ? Colors.white : Colors.green.shade50,
        elevation: message.isRead ? 1 : 3,
        child: ListTile(
          leading: CircleAvatar(
            backgroundColor: message.isGroup
                ? const Color(0xFF075E54)
                : const Color(0xFF25D366),
            child: Icon(
              message.isGroup ? Icons.group : Icons.person,
              color: Colors.white,
            ),
          ),
          title: Row(
            children: [
              Expanded(
                child: Text(
                  message.isGroup
                      ? '${message.groupName} • ${message.senderName}'
                      : message.senderName,
                  style: TextStyle(
                    fontWeight:
                        message.isRead ? FontWeight.normal : FontWeight.bold,
                  ),
                ),
              ),
              if (!message.isRead)
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: const BoxDecoration(
                    color: Color(0xFF25D366),
                    shape: BoxShape.circle,
                  ),
                  child: const Text(
                    '!',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 4),
              Text(
                message.message,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Text(
                message.displayTime,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade600,
                ),
              ),
            ],
          ),
          onTap: () {
            _showMessageDetail(message, index);
          },
        ),
      ),
    );
  }

  void _showMessageDetail(WhatsAppMessage message, int index) {
    _voiceReply = ''; // Reset voice reply
    
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Row(
            children: [
              CircleAvatar(
                backgroundColor: message.isGroup
                    ? const Color(0xFF075E54)
                    : const Color(0xFF25D366),
                child: Icon(
                  message.isGroup ? Icons.group : Icons.person,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      message.senderName,
                      style: const TextStyle(fontSize: 18),
                    ),
                    if (message.isGroup)
                      Text(
                        message.groupName!,
                        style: const TextStyle(fontSize: 12),
                      ),
                  ],
                ),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Message:',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  message.message,
                  style: const TextStyle(fontSize: 16),
                ),
                const SizedBox(height: 16),
                Text(
                  'Received: ${message.displayTime}',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade600,
                  ),
                ),
                const Divider(height: 32),
                const Text(
                  'Voice Reply (Demo):',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          _voiceReply.isEmpty 
                              ? 'Tap microphone to speak...'
                              : _voiceReply,
                          style: TextStyle(
                            fontSize: 14,
                            color: _voiceReply.isEmpty 
                                ? Colors.grey.shade600
                                : Colors.black,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: Icon(
                          _isListening ? Icons.mic : Icons.mic_none,
                          color: _isListening ? Colors.red : Colors.blue,
                        ),
                        onPressed: () async {
                          if (_isListening) {
                            await _stopListening();
                          } else {
                            await _startListening();
                          }
                          setDialogState(() {});
                        },
                      ),
                    ],
                  ),
                ),
                if (_voiceReply.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Note: This is a demo. The reply is not actually sent to WhatsApp.',
                    style: TextStyle(
                      fontSize: 10,
                      color: Colors.orange.shade700,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            if (!message.isRead)
              TextButton(
                onPressed: () {
                  _notificationService.markAsRead(index);
                  Navigator.pop(context);
                },
                child: const Text('Mark as Read'),
              ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        ),
      ),
    );
  }
}