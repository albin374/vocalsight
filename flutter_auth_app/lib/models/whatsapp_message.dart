class WhatsAppMessage {
  final String senderName;
  final String message;
  final DateTime timestamp;
  final bool isRead;
  final String? groupName;

  WhatsAppMessage({
    required this.senderName,
    required this.message,
    required this.timestamp,
    this.isRead = false,
    this.groupName,
  });

  String get displayTime {
    final now = DateTime.now();
    final difference = now.difference(timestamp);

    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes} min ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours} hour${difference.inHours > 1 ? 's' : ''} ago';
    } else {
      return '${timestamp.day}/${timestamp.month}/${timestamp.year} ${timestamp.hour}:${timestamp.minute.toString().padLeft(2, '0')}';
    }
  }

  bool get isGroup => groupName != null && groupName!.isNotEmpty;

  Map<String, dynamic> toJson() {
    return {
      'senderName': senderName,
      'message': message,
      'timestamp': timestamp.toIso8601String(),
      'isRead': isRead,
      'groupName': groupName,
    };
  }

  factory WhatsAppMessage.fromJson(Map<String, dynamic> json) {
    return WhatsAppMessage(
      senderName: json['senderName'] as String,
      message: json['message'] as String,
      timestamp: DateTime.parse(json['timestamp'] as String),
      isRead: json['isRead'] as bool? ?? false,
      groupName: json['groupName'] as String?,
    );
  }
}
