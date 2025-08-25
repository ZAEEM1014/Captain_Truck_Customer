# Recommended Firestore Structure

## Single Collections (Admin Managed)
```
drivers/
├── driverId1
│   ├── name: "John Doe"
│   ├── phone: "+1234567890"
│   ├── available: true
│   ├── currentTripId: "trip123"
│   └── rating: 4.8

trucks/
├── truckId1
│   ├── model: "Freightliner Cascadia"
│   ├── capacity: "25 tons"
│   ├── available: true
│   └── currentTripId: "trip123"

adminUsers/
├── adminId1
│   ├── email: "admin@company.com"
│   ├── role: "super_admin"
│   └── permissions: ["manage_trips", "assign_drivers"]
```

## User Subcollections (Customer Data)
```
users/
├── customerId1/
│   ├── profile data (name, phone, etc.)
│   ├── trips/
│   │   ├── tripId1
│   │   │   ├── weight: "2500"
│   │   │   ├── status: "pending"
│   │   │   ├── pickupAddress: "123 Main St"
│   │   │   └── assignedDriverId: null
│   │   └── tripId2
│   └── notifications/
│       ├── notifId1
│       └── notifId2
│
└── customerId2/
    ├── trips/
    └── notifications/
```

## Optional: Driver Subcollections (For History)
```
drivers/
├── driverId1/
│   ├── profile data
│   ├── completedTrips/ (subcollection)
│   │   ├── tripId1 (reference + completion data)
│   │   └── tripId2
│   └── earnings/ (subcollection)
│       ├── month1
│       └── month2
```

## Collection Group Queries Available
- `collectionGroup('trips')` - All trips across all users
- `collectionGroup('notifications')` - All notifications
- `collectionGroup('completedTrips')` - All completed trips by all drivers
