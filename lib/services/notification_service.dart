import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/notification_model.dart';
import '../services/auth_user_service.dart';
import '../services/firebase_service.dart';

class NotificationService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  // Using user subcollections for better data isolation and scalability
  static const String USERS_COLLECTION = 'users';
  static const String NOTIFICATIONS_SUBCOLLECTION = 'notifications';

  // Get real-time stream of notifications for current user using subcollections
  static Stream<List<NotificationModel>> getUserNotificationsStream() {
    final currentUser = AuthUserService.currentFirebaseUser;
    if (currentUser == null) {
      return Stream.value([]);
    }

    return _firestore
        .collection(USERS_COLLECTION)
        .doc(currentUser.uid)
        .collection(NOTIFICATIONS_SUBCOLLECTION)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .handleError((error) {
          print('Error in getUserNotificationsStream: $error');
          return [];
        })
        .map((snapshot) {
          try {
            return snapshot.docs
                .map((doc) => NotificationModel.fromFirestore(doc))
                .toList();
          } catch (e) {
            print('Error parsing notifications: $e');
            return <NotificationModel>[];
          }
        });
  }

  // Get unread notifications count using subcollections
  static Stream<int> getUnreadNotificationsCountStream() {
    final currentUser = AuthUserService.currentFirebaseUser;
    if (currentUser == null) {
      return Stream.value(0);
    }

    return _firestore
        .collection(USERS_COLLECTION)
        .doc(currentUser.uid)
        .collection(NOTIFICATIONS_SUBCOLLECTION)
        .where('isRead', isEqualTo: false)
        .snapshots()
        .map((snapshot) => snapshot.docs.length);
  }

  // Mark notification as read using subcollections
  static Future<bool> markNotificationAsRead(String notificationId) async {
    try {
      final currentUser = AuthUserService.currentFirebaseUser;
      if (currentUser == null) return false;

      await _firestore
          .collection(USERS_COLLECTION)
          .doc(currentUser.uid)
          .collection(NOTIFICATIONS_SUBCOLLECTION)
          .doc(notificationId)
          .update({'isRead': true});

      await FirebaseService.logUserAction(
        'notification_read',
        parameters: {'notification_id': notificationId},
      );

      return true;
    } catch (e) {
      print('Error marking notification as read: $e');
      return false;
    }
  }

  // Mark all notifications as read for current user using subcollections
  static Future<bool> markAllNotificationsAsRead() async {
    try {
      final currentUser = AuthUserService.currentFirebaseUser;
      if (currentUser == null) return false;

      final batch = _firestore.batch();
      final unreadNotifications = await _firestore
          .collection(USERS_COLLECTION)
          .doc(currentUser.uid)
          .collection(NOTIFICATIONS_SUBCOLLECTION)
          .where('isRead', isEqualTo: false)
          .get();

      for (final doc in unreadNotifications.docs) {
        batch.update(doc.reference, {'isRead': true});
      }

      await batch.commit();

      await FirebaseService.logUserAction(
        'all_notifications_read',
        parameters: {'count': unreadNotifications.docs.length},
      );

      return true;
    } catch (e) {
      print('Error marking all notifications as read: $e');
      return false;
    }
  }

  // Clear all notifications for current user using subcollections
  static Future<bool> clearAllNotifications() async {
    try {
      final currentUser = AuthUserService.currentFirebaseUser;
      if (currentUser == null) return false;

      final batch = _firestore.batch();
      final userNotifications = await _firestore
          .collection(USERS_COLLECTION)
          .doc(currentUser.uid)
          .collection(NOTIFICATIONS_SUBCOLLECTION)
          .get();

      for (final doc in userNotifications.docs) {
        batch.delete(doc.reference);
      }

      await batch.commit();

      await FirebaseService.logUserAction(
        'all_notifications_cleared',
        parameters: {'count': userNotifications.docs.length},
      );

      return true;
    } catch (e) {
      print('Error clearing all notifications: $e');
      return false;
    }
  }

  // Delete notification using subcollections
  static Future<bool> deleteNotification(String notificationId) async {
    try {
      final currentUser = AuthUserService.currentFirebaseUser;
      if (currentUser == null) return false;

      await _firestore
          .collection(USERS_COLLECTION)
          .doc(currentUser.uid)
          .collection(NOTIFICATIONS_SUBCOLLECTION)
          .doc(notificationId)
          .delete();

      await FirebaseService.logUserAction(
        'notification_deleted',
        parameters: {'notification_id': notificationId},
      );

      return true;
    } catch (e) {
      print('Error deleting notification: $e');
      return false;
    }
  }

  // Create notification (used by admin/system)
  static Future<bool> createNotification({
    required String userId,
    required String tripId,
    required String type,
    required String title,
    required String message,
    Map<String, dynamic>? additionalData,
  }) async {
    try {
      final notificationId = DateTime.now().millisecondsSinceEpoch.toString();

      final notification = NotificationModel(
        notificationId: notificationId,
        userId: userId,
        tripId: tripId,
        type: type,
        title: title,
        message: message,
        isRead: false,
        createdAt: DateTime.now(),
        additionalData: additionalData,
      );

      await _firestore
          .collection(USERS_COLLECTION)
          .doc(userId)
          .collection(NOTIFICATIONS_SUBCOLLECTION)
          .doc(notificationId)
          .set(notification.toMap());

      await FirebaseService.logEvent(
        'notification_created',
        parameters: {'user_id': userId, 'trip_id': tripId, 'type': type},
      );

      return true;
    } catch (e) {
      print('Error creating notification: $e');
      return false;
    }
  }

  // Helper methods for creating specific notification types
  static Future<bool> createTripAssignedNotification({
    required String customerId,
    required String tripId,
    required String driverName,
    required String truckType,
  }) async {
    return await createNotification(
      userId: customerId,
      tripId: tripId,
      type: NotificationType.tripAssigned,
      title: 'Trip Assigned',
      message: 'Your $truckType trip has been assigned to driver $driverName',
      additionalData: {'driverName': driverName, 'truckType': truckType},
    );
  }

  static Future<bool> createTripStartedNotification({
    required String customerId,
    required String tripId,
    required String driverName,
  }) async {
    return await createNotification(
      userId: customerId,
      tripId: tripId,
      type: NotificationType.tripStarted,
      title: 'Trip Started',
      message: 'Your trip has been started by driver $driverName',
      additionalData: {'driverName': driverName},
    );
  }

  static Future<bool> createTripCompletedNotification({
    required String customerId,
    required String tripId,
    required String driverName,
  }) async {
    return await createNotification(
      userId: customerId,
      tripId: tripId,
      type: NotificationType.tripCompleted,
      title: 'Trip Completed',
      message: 'Your trip has been completed by driver $driverName',
      additionalData: {'driverName': driverName},
    );
  }

  static Future<bool> createTripCancelledNotification({
    required String customerId,
    required String tripId,
    required String reason,
  }) async {
    return await createNotification(
      userId: customerId,
      tripId: tripId,
      type: NotificationType.tripCancelled,
      title: 'Trip Cancelled',
      message: 'Your trip has been cancelled. Reason: $reason',
      additionalData: {'reason': reason},
    );
  }

  static Future<bool> createImageUploadedNotification({
    required String customerId,
    required String tripId,
    required String imageType, // 'pickup', 'delivery', etc.
  }) async {
    return await createNotification(
      userId: customerId,
      tripId: tripId,
      type: NotificationType.imageUploaded,
      title: 'Image Uploaded',
      message: 'New $imageType image has been uploaded for your trip',
      additionalData: {'imageType': imageType},
    );
  }
}
