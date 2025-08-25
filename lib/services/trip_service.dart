import 'dart:convert';
import 'dart:math';
import 'package:http/http.dart' as http;
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/trip_model.dart';
import '../services/firebase_service.dart';
import '../services/auth_user_service.dart';
import '../services/notification_service.dart';
import '../services/driver_truck_service.dart';

class TripService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  // Changed to use user subcollections for better scalability and data isolation
  static const String USERS_COLLECTION = 'users';
  static const String TRIPS_SUBCOLLECTION = 'trips';

  // OpenStreetMap Nominatim API for geocoding and distance calculation
  static const String NOMINATIM_BASE_URL =
      'https://nominatim.openstreetmap.org';
  static const String OVERPASS_API_URL =
      'https://router.project-osrm.org/route/v1/driving';

  // Create a new trip
  static Future<Map<String, dynamic>> createTrip({
    required String weight,
    required String truckType,
    required int numberOfTrucks,
    required String pickupAddress,
    required String dropoffAddress,
    String? note,
    DateTime? tripDate, // Added tripDate parameter
  }) async {
    try {
      final currentUser = AuthUserService.currentFirebaseUser;
      if (currentUser == null) {
        return {'success': false, 'message': 'User not logged in'};
      }

      // Generate trip ID
      final tripId = _generateTripId();

      // Calculate distance between pickup and dropoff addresses
      final distanceResult = await _calculateDistance(
        pickupAddress,
        dropoffAddress,
      );

      if (!distanceResult['success']) {
        return {
          'success': false,
          'message':
              'Failed to calculate distance: ${distanceResult['message']}',
        };
      }

      // Create trip model with coordinates
      final trip = TripModel(
        tripId: tripId,
        customerId: currentUser.uid,
        weight: weight,
        truckType: truckType,
        numberOfTrucks: numberOfTrucks,
        pickupAddress: pickupAddress,
        dropoffAddress: dropoffAddress,
        distance: distanceResult['distance'],
        status: 'pending', // Default status
        note: note,
        createdAt: DateTime.now(),
        tripDate: tripDate, // Pass tripDate to TripModel
        pickupLat: distanceResult['pickupLat'],
        pickupLng: distanceResult['pickupLng'],
        dropoffLat: distanceResult['dropoffLat'],
        dropoffLng: distanceResult['dropoffLng'],
      );

      // Save to user's trips subcollection for better data isolation and scalability
      await _firestore
          .collection(USERS_COLLECTION)
          .doc(currentUser.uid)
          .collection(TRIPS_SUBCOLLECTION)
          .doc(tripId)
          .set(trip.toMap());

      // Log analytics
      await FirebaseService.logEvent(
        'trip_created',
        parameters: {
          'trip_id': tripId,
          'customer_id': currentUser.uid,
          'weight': weight,
          'truck_type': truckType,
          'number_of_trucks': numberOfTrucks,
          'distance': distanceResult['distance'],
        },
      );

      // Create notification for trip creation
      await NotificationService.createNotification(
        userId: currentUser.uid,
        tripId: tripId,
        type: 'trip_created',
        title: 'Trip Request Created',
        message:
            'Your $truckType trip request has been submitted successfully and is pending assignment.',
        additionalData: {
          'truckType': truckType,
          'weight': weight,
          'distance': distanceResult['distance'],
        },
      );

      return {
        'success': true,
        'message': 'Trip request created successfully!',
        'tripId': tripId,
        'trip': trip,
      };
    } catch (e) {
      await FirebaseService.logUserAction(
        'trip_creation_failed',
        parameters: {'error': e.toString()},
      );
      return {
        'success': false,
        'message': 'Failed to create trip: ${e.toString()}',
      };
    }
  }

  // Get user's trips stream for real-time updates using subcollections
  static Stream<List<TripModel>> getUserTripsStream(String userId) {
    return _firestore
        .collection(USERS_COLLECTION)
        .doc(userId)
        .collection(TRIPS_SUBCOLLECTION)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .asyncMap((snapshot) async {
          final trips = snapshot.docs
              .map((doc) => TripModel.fromFirestore(doc))
              .toList();
          return await _enrichTripsWithDetails(trips);
        });
  }

  // Get active trips (not completed or cancelled) using subcollections
  static Stream<List<TripModel>> getActiveTripsStream(String userId) {
    return _firestore
        .collection(USERS_COLLECTION)
        .doc(userId)
        .collection(TRIPS_SUBCOLLECTION)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .asyncMap((snapshot) async {
          final trips = snapshot.docs
              .map((doc) => TripModel.fromFirestore(doc))
              .where(
                (trip) => [
                  'pending',
                  'assigned',
                  'in-progress',
                ].contains(trip.status),
              )
              .toList();
          return await _enrichTripsWithDetails(trips);
        })
        .handleError((error) {
          print('Error in getActiveTripsStream: $error');
          return <TripModel>[];
        });
  }

  // Get active trips for current user (convenience method)
  static Stream<List<TripModel>> getCurrentUserActiveTripsStream() {
    try {
      final currentUser = AuthUserService.currentFirebaseUser;
      if (currentUser == null) {
        print('No current user found for active trips');
        return Stream.value([]);
      }
      print('Getting active trips for user: ${currentUser.uid}');
      return getActiveTripsStream(currentUser.uid);
    } catch (e) {
      print('Error in getCurrentUserActiveTripsStream: $e');
      return Stream.value([]);
    }
  }

  // Get previous trips (completed and cancelled) using subcollections
  static Stream<List<TripModel>> getPreviousTripsStream(String userId) {
    return _firestore
        .collection(USERS_COLLECTION)
        .doc(userId)
        .collection(TRIPS_SUBCOLLECTION)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .asyncMap((snapshot) async {
          final trips = snapshot.docs
              .map((doc) => TripModel.fromFirestore(doc))
              .where((trip) => ['completed', 'cancelled'].contains(trip.status))
              .toList();
          return await _enrichTripsWithDetails(trips);
        })
        .handleError((error) {
          print('Error in getPreviousTripsStream: $error');
          return <TripModel>[];
        });
  }

  // Get previous trips for current user (convenience method)
  static Stream<List<TripModel>> getCurrentUserPreviousTripsStream() {
    try {
      final currentUser = AuthUserService.currentFirebaseUser;
      if (currentUser == null) {
        print('No current user found for previous trips');
        return Stream.value([]);
      }
      print('Getting previous trips for user: ${currentUser.uid}');
      return getPreviousTripsStream(currentUser.uid);
    } catch (e) {
      print('Error in getCurrentUserPreviousTripsStream: $e');
      return Stream.value([]);
    }
  }

  // Get trip by ID from user's subcollection with enriched data
  static Future<TripModel?> getTripById(String tripId, [String? userId]) async {
    try {
      // If userId not provided, use current user
      final uid = userId ?? AuthUserService.currentFirebaseUser?.uid;
      if (uid == null) return null;

      final doc = await _firestore
          .collection(USERS_COLLECTION)
          .doc(uid)
          .collection(TRIPS_SUBCOLLECTION)
          .doc(tripId)
          .get();
      if (doc.exists) {
        final trip = TripModel.fromFirestore(doc);
        return await _enrichTripWithDetails(trip);
      }
      return null;
    } catch (e) {
      print('Error getting trip: $e');
      return null;
    }
  }

  // Enrich trip with driver and truck details from collections
  static Future<TripModel> _enrichTripWithDetails(TripModel trip) async {
    try {
      Map<String, dynamic> enrichmentData = {};

      // Get driver and truck details if trip is assigned or in progress
      if (['assigned', 'in-progress', 'completed'].contains(trip.status)) {
        final details = await DriverTruckService.getAssignmentDetails(
          driverIds: trip.assignedDriverIds,
          truckIds: trip.assignedTruckIds,
        );
        enrichmentData.addAll(details);
      }

      // For completed trips, also try to fetch completion image if missing
      if (trip.status == 'completed' && trip.completionImage == null) {
        try {
          final currentUser = AuthUserService.currentFirebaseUser;
          if (currentUser != null) {
            final completionImage =
                await DriverTruckService.fetchCompletionImageFromAnySource(
                  trip.tripId,
                  currentUser.uid,
                  trip.assignedDriverIds,
                );
            if (completionImage != null) {
              enrichmentData['completionImage'] = completionImage;
            }
          }
        } catch (e) {
          print('Error fetching completion image: $e');
        }
      }

      // Apply enrichment if we have any data
      if (enrichmentData.isNotEmpty) {
        return trip.copyWith(
          driverName: enrichmentData['driverName'],
          driverPhone: enrichmentData['driverPhone'],
          driverEmail: enrichmentData['driverEmail'],
          driverLicenseNumber: enrichmentData['driverLicenseNumber'],
          truckNumber: enrichmentData['truckNumber'],
          truckPlateNumber: enrichmentData['truckPlateNumber'],
          truckModel: enrichmentData['truckModel'],
          completionImage: enrichmentData['completionImage'],
        );
      }
    } catch (e) {
      print('Error enriching trip details: $e');
    }

    return trip;
  }

  // Helper method to enrich a list of trips
  static Future<List<TripModel>> _enrichTripsWithDetails(
    List<TripModel> trips,
  ) async {
    List<TripModel> enrichedTrips = [];

    for (final trip in trips) {
      final enrichedTrip = await _enrichTripWithDetails(trip);
      enrichedTrips.add(enrichedTrip);
    }

    return enrichedTrips;
  }

  // Cancel trip (only if pending) using subcollections
  static Future<Map<String, dynamic>> cancelTrip(String tripId) async {
    try {
      final currentUser = AuthUserService.currentFirebaseUser;
      if (currentUser == null) {
        return {'success': false, 'message': 'User not logged in'};
      }

      final trip = await getTripById(tripId, currentUser.uid);
      if (trip == null) {
        return {'success': false, 'message': 'Trip not found'};
      }

      if (trip.status != TripStatus.pending) {
        return {
          'success': false,
          'message':
              'Trip cannot be cancelled. Current status: ${trip.statusDisplay}',
        };
      }

      await _firestore
          .collection(USERS_COLLECTION)
          .doc(currentUser.uid)
          .collection(TRIPS_SUBCOLLECTION)
          .doc(tripId)
          .update({
            'status': TripStatus.cancelled,
            'updatedAt': FieldValue.serverTimestamp(),
          });

      // Send cancellation notification
      await NotificationService.createNotification(
        userId: currentUser.uid,
        tripId: tripId,
        type: 'trip_cancelled',
        title: 'Trip Cancelled',
        message: 'Your trip request has been cancelled successfully.',
        additionalData: {'reason': 'Cancelled by customer'},
      );

      await FirebaseService.logEvent(
        'trip_cancelled',
        parameters: {'trip_id': tripId, 'customer_id': trip.customerId},
      );

      return {'success': true, 'message': 'Trip cancelled successfully'};
    } catch (e) {
      return {
        'success': false,
        'message': 'Failed to cancel trip: ${e.toString()}',
      };
    }
  }

  // Private helper methods
  static String _generateTripId() {
    final now = DateTime.now();
    final timestamp = now.millisecondsSinceEpoch.toString().substring(8);
    return 'TRP-$timestamp';
  }

  static Future<Map<String, dynamic>> _calculateDistance(
    String pickupAddress,
    String dropoffAddress,
  ) async {
    try {
      // Validate addresses are not empty
      if (pickupAddress.trim().isEmpty) {
        return {'success': false, 'message': 'Pickup address cannot be empty'};
      }

      if (dropoffAddress.trim().isEmpty) {
        return {
          'success': false,
          'message': 'Drop-off address cannot be empty',
        };
      }

      // Geocode pickup address
      final pickupCoords = await _geocodeAddress(pickupAddress);
      if (pickupCoords == null) {
        return {
          'success': false,
          'message':
              'Could not find pickup address coordinates. Please check the address spelling or try a more specific location.',
        };
      }

      // Geocode dropoff address
      final dropoffCoords = await _geocodeAddress(dropoffAddress);
      if (dropoffCoords == null) {
        return {
          'success': false,
          'message':
              'Could not find drop-off address coordinates. Please check the address spelling or try a more specific location.',
        };
      }

      // Calculate route distance using OSRM
      final routeDistance = await _calculateRouteDistance(
        pickupCoords,
        dropoffCoords,
      );

      // If route calculation fails, use straight-line distance as fallback
      double distance =
          routeDistance ??
          _calculateStraightLineDistance(pickupCoords, dropoffCoords);

      // Ensure minimum distance for very close locations
      if (distance < 0.1) {
        distance = 0.5; // Minimum 0.5 km
      }

      return {
        'success': true,
        'distance': distance.toStringAsFixed(1),
        'pickupLat': pickupCoords['lat'],
        'pickupLng': pickupCoords['lng'],
        'dropoffLat': dropoffCoords['lat'],
        'dropoffLng': dropoffCoords['lng'],
      };
    } catch (e) {
      print('Error calculating distance: $e');
      return {
        'success': false,
        'message':
            'Failed to calculate distance. Please check your internet connection and try again.',
      };
    }
  }

  static Future<Map<String, double>?> _geocodeAddress(String address) async {
    try {
      // Clean and format the address
      String cleanedAddress = address.trim();
      if (cleanedAddress.isEmpty) return null;

      // Try multiple search strategies for better results
      List<String> searchQueries = [
        cleanedAddress,
        '$cleanedAddress, Pakistan', // Add country context
        cleanedAddress
            .split(',')[0]
            .trim(), // Try first part if comma-separated
      ];

      for (String query in searchQueries) {
        final url = Uri.parse(
          '$NOMINATIM_BASE_URL/search?format=json&q=${Uri.encodeComponent(query)}&limit=3&countrycodes=pk&addressdetails=1',
        );

        final response = await http
            .get(
              url,
              headers: {
                'User-Agent': 'CustomerApp/1.0',
                'Accept-Language': 'en',
              },
            )
            .timeout(Duration(seconds: 10));

        if (response.statusCode == 200) {
          final data = json.decode(response.body) as List;
          if (data.isNotEmpty) {
            final result = data.first;
            final lat = double.tryParse(result['lat']);
            final lng = double.tryParse(result['lon']);

            if (lat != null && lng != null) {
              return {'lat': lat, 'lng': lng};
            }
          }
        }
      }

      return null;
    } catch (e) {
      print('Geocoding error: $e');
      return null;
    }
  }

  static Future<double?> _calculateRouteDistance(
    Map<String, double> pickup,
    Map<String, double> dropoff,
  ) async {
    try {
      final url =
          '$OVERPASS_API_URL/${pickup['lng']},${pickup['lat']};${dropoff['lng']},${dropoff['lat']}?overview=false&steps=false';
      final response = await http.get(
        Uri.parse(url),
        headers: {'User-Agent': 'CustomerApp/1.0'},
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['code'] == 'Ok' && data['routes'].isNotEmpty) {
          final distanceMeters = data['routes'][0]['distance'] as num;
          return distanceMeters / 1000.0; // Convert to kilometers
        }
      }
      return null;
    } catch (e) {
      print('Route calculation error: $e');
      return null;
    }
  }

  static double _calculateStraightLineDistance(
    Map<String, double> pickup,
    Map<String, double> dropoff,
  ) {
    const double earthRadius = 6371; // Earth's radius in kilometers

    final lat1Rad = pickup['lat']! * pi / 180;
    final lat2Rad = dropoff['lat']! * pi / 180;
    final deltaLatRad = (dropoff['lat']! - pickup['lat']!) * pi / 180;
    final deltaLngRad = (dropoff['lng']! - pickup['lng']!) * pi / 180;

    final a =
        sin(deltaLatRad / 2) * sin(deltaLatRad / 2) +
        cos(lat1Rad) *
            cos(lat2Rad) *
            sin(deltaLngRad / 2) *
            sin(deltaLngRad / 2);
    final c = 2 * atan2(sqrt(a), sqrt(1 - a));

    return earthRadius * c;
  }

  // Listen to trip changes for notifications using subcollections
  static Stream<TripModel> getTripUpdatesStream(String tripId, String userId) {
    return _firestore
        .collection(USERS_COLLECTION)
        .doc(userId)
        .collection(TRIPS_SUBCOLLECTION)
        .doc(tripId)
        .snapshots()
        .map((doc) => TripModel.fromFirestore(doc));
  }

  // Get all trips for a user using subcollections (for previous trips screen)
  static Future<List<TripModel>> getUserTrips(
    String userId, {
    int limit = 50,
  }) async {
    try {
      final querySnapshot = await _firestore
          .collection(USERS_COLLECTION)
          .doc(userId)
          .collection(TRIPS_SUBCOLLECTION)
          .orderBy('createdAt', descending: true)
          .limit(limit)
          .get();

      return querySnapshot.docs
          .map((doc) => TripModel.fromFirestore(doc))
          .toList();
    } catch (e) {
      print('Error getting user trips: $e');
      return [];
    }
  }

  // Update trip status and automatically send notifications (for admin use)
  static Future<Map<String, dynamic>> updateTripStatus({
    required String tripId,
    required String customerId,
    required String newStatus,
    String? driverId,
    String? driverName,
    String? additionalMessage,
  }) async {
    try {
      // Update the trip status
      await _firestore
          .collection(USERS_COLLECTION)
          .doc(customerId)
          .collection(TRIPS_SUBCOLLECTION)
          .doc(tripId)
          .update({
            'status': newStatus,
            'updatedAt': FieldValue.serverTimestamp(),
            if (driverId != null) 'assignedDriverId': driverId,
            if (driverName != null) 'assignedDriverName': driverName,
          });

      // Automatically send notifications based on status change (following existing pattern)
      await _sendStatusChangeNotification(
        tripId: tripId,
        customerId: customerId,
        newStatus: newStatus,
        driverId: driverId,
        driverName: driverName,
        additionalMessage: additionalMessage,
      );

      await FirebaseService.logEvent(
        'trip_status_updated',
        parameters: {
          'trip_id': tripId,
          'customer_id': customerId,
          'new_status': newStatus,
        },
      );

      return {'success': true, 'message': 'Trip status updated successfully'};
    } catch (e) {
      return {
        'success': false,
        'message': 'Failed to update trip status: ${e.toString()}',
      };
    }
  }

  // Update trip status by tripId (convenience method that finds the customer automatically)
  static Future<Map<String, dynamic>> updateTripStatusById({
    required String tripId,
    required String newStatus,
    String? driverId,
    String? driverName,
    String? additionalMessage,
    String? cancellationReason,
  }) async {
    try {
      // First, find the trip to get the customer ID
      TripModel? trip;
      String? customerId;

      // Search across all user subcollections to find the trip
      final usersSnapshot = await _firestore.collection(USERS_COLLECTION).get();

      for (final userDoc in usersSnapshot.docs) {
        final tripDoc = await _firestore
            .collection(USERS_COLLECTION)
            .doc(userDoc.id)
            .collection(TRIPS_SUBCOLLECTION)
            .doc(tripId)
            .get();

        if (tripDoc.exists) {
          trip = TripModel.fromFirestore(tripDoc);
          customerId = userDoc.id;
          break;
        }
      }

      if (trip == null || customerId == null) {
        return {'success': false, 'message': 'Trip not found'};
      }

      // Update the trip status
      Map<String, dynamic> updateData = {
        'status': newStatus,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (driverId != null) updateData['assignedDriverId'] = driverId;
      if (driverName != null) updateData['assignedDriverName'] = driverName;
      if (cancellationReason != null) {
        updateData['cancellationReason'] = cancellationReason;
      }

      await _firestore
          .collection(USERS_COLLECTION)
          .doc(customerId)
          .collection(TRIPS_SUBCOLLECTION)
          .doc(tripId)
          .update(updateData);

      // Send notifications
      await _sendStatusChangeNotification(
        tripId: tripId,
        customerId: customerId,
        newStatus: newStatus,
        driverId: driverId,
        driverName: driverName,
        additionalMessage: additionalMessage ?? cancellationReason,
      );

      await FirebaseService.logEvent(
        'trip_status_updated_by_id',
        parameters: {
          'trip_id': tripId,
          'customer_id': customerId,
          'new_status': newStatus,
        },
      );

      return {'success': true, 'message': 'Trip status updated successfully'};
    } catch (e) {
      return {
        'success': false,
        'message': 'Failed to update trip status: ${e.toString()}',
      };
    }
  }

  // Private method to send notifications automatically (extends existing pattern)
  static Future<void> _sendStatusChangeNotification({
    required String tripId,
    required String customerId,
    required String newStatus,
    String? driverId,
    String? driverName,
    String? additionalMessage,
  }) async {
    // Following the same pattern as trip creation notification
    switch (newStatus) {
      case 'assigned':
        // Notify customer about driver assignment
        await NotificationService.createNotification(
          userId: customerId,
          tripId: tripId,
          type: 'trip_assigned',
          title: 'Driver Assigned!',
          message:
              'Driver ${driverName ?? 'Unknown'} has been assigned to your trip request.',
          additionalData: {'driverId': driverId, 'driverName': driverName},
        );

        // Notify driver about new assignment (using driver subcollections)
        if (driverId != null) {
          await _createDriverNotification(
            driverId: driverId,
            tripId: tripId,
            type: 'trip_assignment',
            title: 'New Trip Assignment',
            message: 'You have been assigned to trip $tripId.',
            additionalData: {'customerId': customerId},
          );
        }
        break;

      case 'in-progress':
        await NotificationService.createNotification(
          userId: customerId,
          tripId: tripId,
          type: 'trip_started',
          title: 'Trip Started!',
          message:
              'Your driver has started the trip. You can track the progress.',
          additionalData: {'driverId': driverId},
        );
        break;

      case 'completed':
        await NotificationService.createNotification(
          userId: customerId,
          tripId: tripId,
          type: 'trip_completed',
          title: 'Trip Completed!',
          message:
              'Your trip has been completed successfully. Thank you for choosing our service!',
          additionalData: {'driverId': driverId},
        );
        break;

      case 'cancelled':
        await NotificationService.createNotification(
          userId: customerId,
          tripId: tripId,
          type: 'trip_cancelled',
          title: 'Trip Cancelled',
          message:
              additionalMessage ??
              'Your trip request has been cancelled. If you have any questions, please contact support.',
          additionalData: {'reason': additionalMessage},
        );
        break;
    }
  }

  // Helper method to create driver notifications (using driver subcollections)
  static Future<void> _createDriverNotification({
    required String driverId,
    required String tripId,
    required String type,
    required String title,
    required String message,
    Map<String, dynamic>? additionalData,
  }) async {
    try {
      final notificationId = DateTime.now().millisecondsSinceEpoch.toString();

      await _firestore
          .collection('drivers')
          .doc(driverId)
          .collection('notifications')
          .doc(notificationId)
          .set({
            'notificationId': notificationId,
            'driverId': driverId,
            'tripId': tripId,
            'title': title,
            'message': message,
            'type': type,
            'isRead': false,
            'createdAt': FieldValue.serverTimestamp(),
            'additionalData': additionalData ?? {},
          });

      await FirebaseService.logEvent(
        'driver_notification_created',
        parameters: {'driver_id': driverId, 'trip_id': tripId, 'type': type},
      );
    } catch (e) {
      print('Error creating driver notification: $e');
    }
  }

  // Test notification method (for debugging)
  static Future<Map<String, dynamic>> sendTestNotification({
    required String tripId,
    String? customMessage,
  }) async {
    try {
      final currentUser = AuthUserService.currentFirebaseUser;
      if (currentUser == null) {
        return {'success': false, 'message': 'User not logged in'};
      }

      await NotificationService.createNotification(
        userId: currentUser.uid,
        tripId: tripId,
        type: 'trip_updated',
        title: 'Test Notification',
        message: customMessage ?? 'This is a test notification for your trip.',
        additionalData: {'test': true},
      );

      return {
        'success': true,
        'message': 'Test notification sent successfully',
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Failed to send test notification: ${e.toString()}',
      };
    }
  }
}
