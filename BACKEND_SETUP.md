# Backend Setup Guide

## 📝 Overview

This document outlines the Firestore collections and structure needed for the refactored FleetLink backend services.

---

## 🗂️ Firestore Collections

### 1. **pricing** Collection
Store dynamic truck pricing (rates can be updated without app restart)

```
Collection: pricing
├── Document: "Small Truck"
│   ├── base: 200 (₱)
│   ├── perKm: 15 (₱/km)
│   └── capacity: 1000 (kg)
│
├── Document: "Medium Truck"
│   ├── base: 400
│   ├── perKm: 25
│   └── capacity: 5000
│
└── Document: "Large Truck"
    ├── base: 800
    ├── perKm: 40
    └── capacity: 10000
```

**How to create:**
1. Go to Firebase Console → Firestore
2. Create collection: `pricing`
3. Add 3 documents with fields above

---

### 2. **trucks** Collection
Real-time truck tracking and status management

```
Collection: trucks
├── Document: "truck_001"
│   ├── type: "Small Truck" (string)
│   ├── driverId: "driver_uid" (string)
│   ├── driverName: "John Doe" (string)
│   ├── latitude: 8.9695 (number)
│   ├── longitude: 125.5249 (number)
│   ├── status: "available" | "assigned" | "in_transit" (string)
│   ├── assignedBooking: "booking_id" (string, null if available)
│   ├── assignedAt: timestamp
│   ├── lastUpdated: timestamp
│   └── currentLoad: 500 (kg)
│
├── Document: "truck_002"
│   └── ... (same fields)
│
└── Document: "truck_003"
    └── ... (same fields)
```

**Truck statuses:**
- `available` - Ready to pick up new booking
- `assigned` - Has a booking, going to pickup
- `in_transit` - Transporting cargo
- `maintenance` - Not available

---

### 3. **bookings** Collection (Enhanced)
Booking records with validation status

```
Collection: bookings
└── Document: "auto_generated_id"
    ├── userId: "user_uid" (string)
    ├── truckType: "Small Truck" (string)
    ├── pickupLocation: "Butuan City" (string)
    ├── destination: "Bayugan" (string)
    ├── schedule: timestamp (pickup time)
    ├── distanceKm: 45.5 (number)
    ├── price: 882.50 (number) ✅ VALIDATED
    ├── status: "pending_payment" | "payment_confirmed" | "truck_assigned" | "in_transit" | "completed" (string)
    ├── assignedTruck: "truck_001" (string, null if not assigned)
    ├── createdAt: timestamp
    ├── updatedAt: timestamp
    ├── assignedAt: timestamp (when truck assigned)
    └── completedAt: timestamp (when delivery done)
```

**Booking status flow:**
```
pending_payment → payment_confirmed → truck_assigned → in_transit → completed
```

**New feature:** `waiting_for_truck` status if no trucks available

---

### 4. **users** Collection (Already exists)
Enhanced with pricing data

```
Collection: users
└── Document: "user_uid"
    ├── email: "user@example.com"
    ├── fullName: "John Customer"
    ├── phone: "+63912345678"
    ├── profileImage: "cloudinary_url"
    ├── totalBookings: 5 (number)
    ├── totalSpent: 5000 (₱)
    └── averageRating: 4.5 (number)
```

---

## 🔄 Data Flow

### Booking Creation Flow:
```
1. User selects truck type, pickup, destination
   ↓
2. Frontend calls: BookingService.calculateFareFromFirestore()
   → Reads from pricing collection
   ↓
3. User confirms booking
   ↓
4. Frontend calls: BookingService.createBooking()
   → Validates booking via BookingService.validateBooking()
   → Saves to bookings collection with status: "pending_payment"
   ↓
5. Payment screen processes mock payment
   ↓
6. Frontend calls: TruckService.findNearestTruck()
   → Queries trucks collection for available trucks
   → Calculates distances
   → Returns nearest truck
   ↓
7. Frontend calls: TruckService.assignTruckToBooking()
   → Updates truck status to "assigned"
   → Updates booking with assignedTruck
   ↓
8. User sees success screen with truck details
```

---

## ✅ Validation Rules

### Booking Validation:
- ✅ User must exist in `users` collection
- ✅ Price must match calculated price (±₱50 variance allowed)
- ✅ Truck type must exist in `pricing` collection
- ✅ Distance must be > 0

### Truck Assignment:
- ✅ Only `available` trucks can be assigned
- ✅ Truck must be within 20km of pickup location
- ✅ Truck type must match booking request

---

## 📊 Sample Data (Firebase Console)

### Create Pricing:
```json
// Document: pricing/Small Truck
{
  "base": 200,
  "perKm": 15,
  "capacity": 1000
}

// Document: pricing/Medium Truck
{
  "base": 400,
  "perKm": 25,
  "capacity": 5000
}

// Document: pricing/Large Truck
{
  "base": 800,
  "perKm": 40,
  "capacity": 10000
}
```

### Create Sample Trucks:
```json
// Document: trucks/truck_001
{
  "type": "Small Truck",
  "driverId": "driver_uid_1",
  "driverName": "Juan Dela Cruz",
  "latitude": 8.9695,
  "longitude": 125.5249,
  "status": "available",
  "assignedBooking": null,
  "currentLoad": 0,
  "lastUpdated": timestamp
}

// Document: trucks/truck_002
{
  "type": "Medium Truck",
  "driverId": "driver_uid_2",
  "driverName": "Maria Santos",
  "latitude": 8.8292,
  "longitude": 124.5633,
  "status": "available",
  "assignedBooking": null,
  "currentLoad": 0,
  "lastUpdated": timestamp
}
```

---

## 🔐 Firestore Security Rules

```
rules_version = '2';

service cloud.firestore {
  match /databases/{database}/documents {
    
    // Pricing is public (read-only)
    match /pricing/{document=**} {
      allow read: if true;
      allow write: if false;
    }
    
    // Users can only read/write their own profile
    match /users/{userId} {
      allow read, write: if request.auth.uid == userId;
    }
    
    // Bookings - users can read/write their own
    match /bookings/{bookingId} {
      allow read: if request.auth.uid == resource.data.userId;
      allow create: if request.auth.uid == request.resource.data.userId;
      allow update: if request.auth.uid == resource.data.userId;
    }
    
    // Trucks - drivers can read/write their own, admin can manage
    match /trucks/{truckId} {
      allow read: if true;
      allow write: if request.auth.uid == resource.data.driverId;
    }
  }
}
```

---

## 🚀 Quick Setup Steps

1. **Create `pricing` collection:**
   - Document ID: "Small Truck" with {base: 200, perKm: 15, capacity: 1000}
   - Document ID: "Medium Truck" with {base: 400, perKm: 25, capacity: 5000}
   - Document ID: "Large Truck" with {base: 800, perKm: 40, capacity: 10000}

2. **Create sample `trucks`:**
   - At least 1-2 trucks per type with "available" status
   - Set realistic latitude/longitude in Agusan del Sur

3. **Update security rules:**
   - Copy rules from above into Firebase Console → Firestore → Rules

4. **Update BookTruckScreen:**
   - Use `BookingService.calculateFareFromFirestore()` instead of hardcoded pricing

5. **Test workflow:**
   - Create booking → PaymentScreen processes → Truck assigned → Success

---

## 📱 Frontend Functions

### BookingService Functions:
```dart
// Get dynamic pricing from Firestore
calculateFareFromFirestore(truckType, distanceKm)

// Validate booking before saving
validateBooking({userId, truckType, price, distanceKm})

// Create booking with validation
createBooking({userId, truckType, pickupLocation, destination, ...})

// Update booking status
updateBookingStatus(bookingId, status)

// Assign truck to booking
assignTruckToBooking(bookingId, truckId)
```

### TruckService Functions:
```dart
// Find nearest available truck
findNearestTruck({truckType, pickupLat, pickupLng, maxDistanceKm})

// Assign truck to booking
assignTruckToBooking({bookingId, truckId})

// Release truck back to available
releaseTruck(truckId)

// Update truck location (for real-time tracking)
updateTruckLocation({truckId, latitude, longitude})

// Get truck details
getTruckDetails(truckId)

// Get all available trucks of a type
getAvailableTrucks(truckType)
```

---

## 🔧 Next Steps (After Frontend Stable)

1. **Add Google Maps API** for real distance calculation
2. **Create Cloud Functions** for pricing and assignment logic
3. **Add real payment gateway** (Stripe/GCash)
4. **Implement driver tracking** (real-time location updates)
5. **Add notifications** (booking confirmed, truck arriving, etc.)

---

## 📞 Support

For issues:
1. Check browser console for errors
2. Check Firebase Firestore for data
3. Check Firestore Rules for permission errors
4. Enable Firestore Debug logging in Flutter
