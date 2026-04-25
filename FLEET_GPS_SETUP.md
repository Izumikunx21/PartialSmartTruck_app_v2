"""
FLEET GPS MANAGEMENT SYSTEM - SETUP GUIDE
==========================================

This guide explains how to integrate the fleet GPS system into your FleetLink app.

FILE STRUCTURE CREATED:
=======================
✅ lib/models/location_model.dart         - Location data models
✅ lib/services/fleet_location_service.dart - GPS tracking & Firebase integration
✅ lib/services/geofencing_service.dart   - Geofence management
✅ lib/screens/fleet_map_screen.dart      - Fleet manager view
✅ lib/screens/route_history_screen.dart  - Route playback

DEPENDENCIES ADDED:
===================
✅ workmanager: ^0.5.1  (for background location tracking)

SETUP STEPS:
============

1. UPDATE main.dart
   - Initialize FleetLocationService on app startup
   - Initialize background tracking

2. UPDATE book_truck_screen.dart
   - Start location tracking when driver goes online
   - Stop location tracking when driver goes offline

3. CREATE Firebase Firestore Collections
   - drivers
   - location_history
   - geofences
   - geofence_events

4. UPDATE User Model
   - Add role field (driver/fleet_manager)
   - Add currentLocation field
   - Add isOnline field

5. ADD ANDROID PERMISSIONS
   - Location permissions (already done)
   - Background execution permissions

6. ADD iOS PERMISSIONS
   - Location permissions in Info.plist
   - Background modes

IMPLEMENTATION DETAILS:
=======================

A. MAIN.DART MODIFICATIONS
---------------------------

Add this at the top of main():

```dart
import 'package:workmanager/workmanager.dart';
import 'lib/services/fleet_location_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  
  // Initialize background tracking
  await FleetLocationService.initializeBackgroundTracking();
  
  runApp(const MyApp());
}
```

B. BOOK_TRUCK_SCREEN.DART MODIFICATIONS
----------------------------------------

In your book truck screen, add this when driver starts a trip:

```dart
import 'lib/services/fleet_location_service.dart';

// When driver accepts a booking
final locationService = FleetLocationService();

// Start location tracking
await locationService.startLocationTracking();

// Set driver online
await locationService.setDriverStatus(true);

// When driver completes trip
await locationService.stopLocationTracking();
await locationService.setDriverStatus(false);
```

C. FIREBASE FIRESTORE SCHEMA
-----------------------------

Create these collections in Firebase:

1. drivers (collection)
   - uid (doc ID)
   - name: string
   - email: string
   - phone: string
   - role: 'driver' | 'fleet_manager'
   - currentLocation: {
       latitude: number,
       longitude: number
     }
   - speed: number
   - lastUpdate: timestamp
   - isOnline: boolean
   - lastStatusUpdate: timestamp

2. location_history (collection)
   - auto-generated doc ID
   - driverId: string (reference to drivers.uid)
   - latitude: number
   - longitude: number
   - accuracy: number
   - speed: number
   - altitude: number
   - timestamp: timestamp
   - address: string

3. geofences (collection)
   - id: string (doc ID)
   - name: string
   - latitude: number
   - longitude: number
   - radiusMeters: number
   - type: 'pickup' | 'dropoff' | 'parking' | 'customer'
   - createdAt: timestamp

4. geofence_events (collection)
   - eventId: string (doc ID)
   - driverId: string (reference to drivers.uid)
   - geofenceId: string (reference to geofences.id)
   - eventType: 'enter' | 'exit'
   - timestamp: timestamp
   - latitude: number
   - longitude: number

D. ANDROID PERMISSIONS (AndroidManifest.xml)
--------------------------------------------

Already have:
- android.permission.ACCESS_FINE_LOCATION
- android.permission.ACCESS_COARSE_LOCATION

Add these for background tracking:
- android.permission.SCHEDULE_EXACT_ALARM
- android.permission.POST_NOTIFICATIONS

In android/app/src/main/AndroidManifest.xml, add:

```xml
<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />
<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION" />
<uses-permission android:name="android.permission.ACCESS_BACKGROUND_LOCATION" />
<uses-permission android:name="android.permission.SCHEDULE_EXACT_ALARM" />
<uses-permission android:name="android.permission.POST_NOTIFICATIONS" />

<application ...>
  <!-- Your app config -->
  
  <!-- For workmanager background tasks -->
  <service android:name="be.tramckrijck.workmanager.WorkmanagerService" />
</application>
```

E. iOS CONFIGURATION (Info.plist)
---------------------------------

In ios/Runner/Info.plist, add:

```xml
<key>NSLocationWhenInUseUsageDescription</key>
<string>We need your location to track your deliveries</string>
<key>NSLocationAlwaysAndWhenInUseUsageDescription</key>
<string>We need your location to track your deliveries even when the app is closed</string>
<key>NSLocationAlwaysUsageDescription</key>
<string>We need your location to track your deliveries</string>

<key>UIBackgroundModes</key>
<array>
  <string>location</string>
  <string>processing</string>
</array>
```

F. USER ROLES SETUP
-------------------

In your user_model.dart, add:

```dart
enum UserRole { driver, fleetManager }

class User {
  final String uid;
  final String name;
  final String email;
  final UserRole role;  // Add this
  
  // ... other fields
}
```

FEATURES PROVIDED:
==================

1. ✅ Real-time location tracking
   - Tracks driver location every 1 minute
   - Saves to Firebase Firestore
   - Works in background

2. ✅ Fleet map viewing
   - See all active drivers on a map
   - View driver details (speed, last update)
   - Toggle geofences on map
   - Click driver to view details

3. ✅ Route history & playback
   - View driver's route for selected time period
   - Playback route with timeline slider
   - View location details at each point
   - Filter by time range (1h, 6h, 24h, 7d)

4. ✅ Geofencing
   - Create custom geofences (pickup, dropoff, parking, customer)
   - Get alerts when drivers enter/exit zones
   - View geofence history
   - Real-time geofence event stream

5. ✅ Driver status management
   - Set driver online/offline
   - Track last status update
   - Display driver availability

USAGE EXAMPLES:
===============

1. Start tracking when driver logs in:

```dart
final locationService = FleetLocationService();
await locationService.startLocationTracking();
await locationService.setDriverStatus(true);
```

2. Create a geofence:

```dart
final geofencingService = GeofencingService();
await geofencingService.createGeofence(
  name: 'Customer Office',
  latitude: 37.7749,
  longitude: -122.4194,
  radiusMeters: 100,
  type: 'customer',
);
```

3. Check geofence violations:

```dart
final events = await geofencingService.checkGeofenceTransitions(
  latitude: 37.7750,
  longitude: -122.4195,
  previousGeofenceIds: ['geofence1', 'geofence2'],
);

for (final event in events) {
  if (event.eventType == 'enter') {
    // Show notification: Driver entered zone
  } else if (event.eventType == 'exit') {
    // Show notification: Driver left zone
  }
}
```

4. View fleet on map:

```dart
// In main navigation, add:
FleetMapScreen()  // For fleet managers

// In driver routes screen, tap driver to see history:
RouteHistoryScreen(
  driverId: driverId,
  driverName: driverName,
)
```

TROUBLESHOOTING:
================

Issue: Background location not updating
- Check that android.permission.ACCESS_BACKGROUND_LOCATION is granted
- On Android 12+, require POST_NOTIFICATIONS permission
- Workmanager may not fire on very low-end devices

Issue: Geofences not triggering
- Verify geofence coordinates are correct
- Check radiusMeters is reasonable (> 50 meters)
- Ensure location tracking is active

Issue: Map not showing markers
- Verify Firestore has drivers collection with currentLocation field
- Check CartoDB tile URL is loading correctly
- Verify latitude/longitude are valid coordinates

NEXT STEPS:
===========

1. Update pubspec.yaml with workmanager (already done)
2. Modify main.dart to initialize background tracking
3. Create Firestore collections in Firebase console
4. Update user model with role field
5. Add Android/iOS permissions
6. Integrate screens into your app navigation
7. Test on physical device (background permissions behave differently on emulator)

BENEFITS:
=========

✅ Real-time driver tracking for fleet managers
✅ Automatic background location updates
✅ Route history for compliance and optimization
✅ Geofence alerts for delivery zones
✅ Driver online/offline status
✅ Speed and location accuracy data
✅ Scalable Firebase backend

Let me know if you need help with any specific implementation!
"""
