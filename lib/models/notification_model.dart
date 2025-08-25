import 'package:cloud_firestore/cloud_firestore.dart';

class NotificationModel {
  final String notificationId;
  final String userId; // Customer or driver ID
  final String tripId;
  final String
  type; // trip_assigned, trip_started, trip_completed, trip_cancelled, etc.
  final String title;
  final String message;
  final bool isRead;
  final DateTime createdAt;
  final Map<String, dynamic>?
  additionalData; // Extra data like driver info, etc.

  NotificationModel({
    required this.notificationId,
    required this.userId,
    required this.tripId,
    required this.type,
    required this.title,
    required this.message,
    required this.isRead,
    required this.createdAt,
    this.additionalData,
  });

  // Create from Firestore document
  factory NotificationModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return NotificationModel(
      notificationId: doc.id,
      userId: data['userId'] ?? '',
      tripId: data['tripId'] ?? '',
      type: data['type'] ?? '',
      title: data['title'] ?? '',
      message: data['message'] ?? '',
      isRead: data['isRead'] ?? false,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      additionalData: data['additionalData'] as Map<String, dynamic>?,
    );
  }

  // Create from Map
  factory NotificationModel.fromMap(Map<String, dynamic> data) {
    return NotificationModel(
      notificationId: data['notificationId'] ?? '',
      userId: data['userId'] ?? '',
      tripId: data['tripId'] ?? '',
      type: data['type'] ?? '',
      title: data['title'] ?? '',
      message: data['message'] ?? '',
      isRead: data['isRead'] ?? false,
      createdAt: data['createdAt'] is Timestamp
          ? (data['createdAt'] as Timestamp).toDate()
          : DateTime.parse(data['createdAt']),
      additionalData: data['additionalData'] as Map<String, dynamic>?,
    );
  }

  // Convert to Map for Firestore
  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'tripId': tripId,
      'type': type,
      'title': title,
      'message': message,
      'isRead': isRead,
      'createdAt': FieldValue.serverTimestamp(),
      'additionalData': additionalData,
    };
  }

  // Create a copy with updated fields
  NotificationModel copyWith({
    String? notificationId,
    String? userId,
    String? tripId,
    String? type,
    String? title,
    String? message,
    bool? isRead,
    DateTime? createdAt,
    Map<String, dynamic>? additionalData,
  }) {
    return NotificationModel(
      notificationId: notificationId ?? this.notificationId,
      userId: userId ?? this.userId,
      tripId: tripId ?? this.tripId,
      type: type ?? this.type,
      title: title ?? this.title,
      message: message ?? this.message,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt ?? this.createdAt,
      additionalData: additionalData ?? this.additionalData,
    );
  }

  // Helper methods
  String get timeAgo {
    final now = DateTime.now();
    final difference = now.difference(createdAt);

    if (difference.inDays > 7) {
      return '${(difference.inDays / 7).floor()}w ago';
    } else if (difference.inDays > 0) {
      return '${difference.inDays}d ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours}h ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes}m ago';
    } else {
      return 'Just now';
    }
  }

  @override
  String toString() {
    return 'NotificationModel(id: $notificationId, type: $type, title: $title, isRead: $isRead)';
  }
}

// Notification type constants
class NotificationType {
  static const String tripCreated = 'trip_created';
  static const String tripAssigned = 'trip_assigned';
  static const String tripStarted = 'trip_started';
  static const String tripCompleted = 'trip_completed';
  static const String tripCancelled = 'trip_cancelled';
  static const String driverAssigned = 'driver_assigned';
  static const String imageUploaded = 'image_uploaded';
  static const String tripUpdated = 'trip_updated';

  static List<String> get allTypes => [
    tripCreated,
    tripAssigned,
    tripStarted,
    tripCompleted,
    tripCancelled,
    driverAssigned,
    imageUploaded,
    tripUpdated,
  ];
}
