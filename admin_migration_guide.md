# Admin Panel Migration Guide

## Current Admin Queries Need Updates

### 1. Get All Trips (Admin View)
```dart
// OLD - Single collection
Stream<List<Trip>> getAllTrips() {
  return FirebaseFirestore.instance
    .collection('trips')
    .orderBy('createdAt', descending: true)
    .snapshots()
    .map((snapshot) => snapshot.docs.map((doc) => Trip.fromFirestore(doc)).toList());
}

// NEW - Collection Group Query (Recommended)
Stream<List<Trip>> getAllTrips() {
  return FirebaseFirestore.instance
    .collectionGroup('trips') // Queries ALL subcollections named 'trips'
    .orderBy('createdAt', descending: true)
    .snapshots()
    .map((snapshot) => snapshot.docs.map((doc) => Trip.fromFirestore(doc)).toList());
}
```

### 2. Get Trips by Status (Admin Dashboard)
```dart
// OLD
Stream<List<Trip>> getTripsByStatus(String status) {
  return FirebaseFirestore.instance
    .collection('trips')
    .where('status', isEqualTo: status)
    .snapshots();
}

// NEW - Collection Group Query
Stream<List<Trip>> getTripsByStatus(String status) {
  return FirebaseFirestore.instance
    .collectionGroup('trips')
    .where('status', isEqualTo: status)
    .snapshots();
}
```

### 3. Update Trip Status (Admin Action)
```dart
// OLD - Simple document update
Future<void> updateTripStatus(String tripId, String status) {
  return FirebaseFirestore.instance
    .collection('trips')
    .doc(tripId)
    .update({'status': status});
}

// NEW - Need to find the trip first, then update
Future<void> updateTripStatus(String tripId, String status) async {
  // Option 1: If you know the customerId
  if (customerId != null) {
    return FirebaseFirestore.instance
      .collection('users')
      .doc(customerId)
      .collection('trips')
      .doc(tripId)
      .update({'status': status});
  }
  
  // Option 2: Find trip using collection group query
  final tripQuery = await FirebaseFirestore.instance
    .collectionGroup('trips')
    .where('tripId', isEqualTo: tripId)
    .limit(1)
    .get();
    
  if (tripQuery.docs.isNotEmpty) {
    await tripQuery.docs.first.reference.update({'status': status});
  }
}
```

### 4. Create Notification for Customer (Admin Action)
```dart
// OLD
Future<void> notifyCustomer(String customerId, String message) {
  return FirebaseFirestore.instance
    .collection('notifications')
    .add({
      'userId': customerId,
      'message': message,
      'isRead': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
}

// NEW - Direct subcollection
Future<void> notifyCustomer(String customerId, String message) {
  return FirebaseFirestore.instance
    .collection('users')
    .doc(customerId)
    .collection('notifications')
    .add({
      'message': message,
      'isRead': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
}
```

## Required Firestore Rules Updates

```javascript
// OLD Rules
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /trips/{tripId} {
      allow read, write: if request.auth != null;
    }
  }
}

// NEW Rules
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /users/{userId}/trips/{tripId} {
      // Customers can only access their own trips
      allow read, write: if request.auth != null && request.auth.uid == userId;
    }
    
    // Admin access to all trips using collection group
    match /{path=**}/trips/{tripId} {
      allow read, write: if request.auth != null && 
        get(/databases/$(database)/documents/users/$(request.auth.uid)).data.role == 'admin';
    }
  }
}
```

## Firebase Indexes Required

You'll need to create these indexes in Firebase Console:

1. **Collection Group Index for trips:**
   - Collection ID: `trips`
   - Fields: `status` (Ascending), `createdAt` (Descending)

2. **Collection Group Index for notifications:**
   - Collection ID: `notifications` 
   - Fields: `isRead` (Ascending), `createdAt` (Descending)
