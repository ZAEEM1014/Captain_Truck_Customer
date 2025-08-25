# Admin Project Migration Reference

## 🔄 Architecture Change Summary
- **OLD**: Single collections `trips/` and `notifications/`  
- **NEW**: User subcollections `users/{userId}/trips/` and `users/{userId}/notifications/`

## 📋 Key Query Conversions Needed

### 1. Get All Trips (Dashboard)
```dart
// OLD
.collection('trips').snapshots()

// NEW  
.collectionGroup('trips').snapshots()
```

### 2. Get Trips by Status
```dart
// OLD
.collection('trips').where('status', isEqualTo: status)

// NEW
.collectionGroup('trips').where('status', isEqualTo: status)
```

### 3. Update Trip Status
```dart
// OLD
.collection('trips').doc(tripId).update(data)

// NEW
.collection('users').doc(customerId).collection('trips').doc(tripId).update(data)
```

### 4. Send Notification to Customer
```dart
// OLD
.collection('notifications').add({'userId': customerId, ...})

// NEW  
.collection('users').doc(customerId).collection('notifications').add({...})
```

## 🔧 Firebase Requirements
1. **Create Index**: Collection Group 'trips' with fields: status (asc), createdAt (desc)
2. **Update Rules**: Allow admin access to collection groups
3. **Migration**: Move existing data to new structure OR start fresh

## 🎯 What Changes in Admin Project
- **Query methods only** - UI stays exactly the same
- **Data access layer** - convert to subcollection architecture  
- **Assignment logic** - update to find trips in user subcollections
- **Notification sending** - direct to user subcollections

## 💡 Remember
- Keep all designs/UI identical
- Only change Firebase queries and data access
- Test with fresh data or migrate existing data first

---
**When opening admin project, show this reference and ask for subcollection architecture migration**
