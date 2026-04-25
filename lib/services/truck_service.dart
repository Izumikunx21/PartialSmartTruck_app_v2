import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

class TruckService {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;

  // 🔍 Find nearest available truck
  static Future<String?> findNearestTruck({
    required String truckType,
    required double pickupLat,
    required double pickupLng,
    required double maxDistanceKm,
  }) async {
    try {
      debugPrint('🔍 Finding nearest $truckType truck...');

      final snapshot = await _db
          .collection('trucks')
          .where('type', isEqualTo: truckType)
          .where('status', isEqualTo: 'available')
          .get();

      if (snapshot.docs.isEmpty) return null;

      String? nearestId;
      double minDistance = double.infinity;

      for (var doc in snapshot.docs) {
        final data = doc.data();

        final lat = (data['latitude'] ?? 0).toDouble();
        final lng = (data['longitude'] ?? 0).toDouble();

        if (lat == 0 || lng == 0) continue;

        final distanceKm =
            Geolocator.distanceBetween(pickupLat, pickupLng, lat, lng) / 1000;

        if (distanceKm > maxDistanceKm) continue;

        if (distanceKm < minDistance) {
          minDistance = distanceKm;
          nearestId = doc.id;
        }
      }

      return nearestId;
    } catch (e) {
      debugPrint('❌ findNearestTruck error: $e');
      return null;
    }
  }

  // 🚚 ASSIGN TRUCK (FIXED: booking owns route)
  static Future<bool> assignTruckToBooking({
    required String bookingId,
    required String truckId,
    required double pickupLat,
    required double pickupLng,
    required double destinationLat,
    required double destinationLng,
  }) async {
    try {
      debugPrint('🔄 Assigning truck $truckId to booking $bookingId');

      final batch = _db.batch();

      // 🚚 update truck
      final truckRef = _db.collection('trucks').doc(truckId);
      batch.update(truckRef, {
        'status': 'assigned',
        'assignedBookingId': bookingId,
      });

      // 📦 update booking (THIS IS WHERE ROUTE BELONGS)
      final bookingRef = _db.collection('bookings').doc(bookingId);
      batch.update(bookingRef, {
        'assignedTruckId': truckId,
        'status': 'assigned',

        // ✅ ROUTE DATA MOVED HERE (IMPORTANT FIX)
        'pickupLat': pickupLat,
        'pickupLng': pickupLng,
        'destinationLat': destinationLat,
        'destinationLng': destinationLng,
      });

      await batch.commit();

      debugPrint('✅ Assignment successful');
      return true;
    } catch (e) {
      debugPrint('❌ assignTruckToBooking error: $e');
      return false;
    }
  }

  // 🚚 Release truck
  static Future<bool> releaseTruck(String truckId) async {
    try {
      await _db.collection('trucks').doc(truckId).update({
        'status': 'available',
        'assignedBookingId': null,
      });

      return true;
    } catch (e) {
      debugPrint('❌ releaseTruck error: $e');
      return false;
    }
  }

  // 📍 Update live truck location (GPS tracking)
  static Future<void> updateTruckLocation({
    required String truckId,
    required double latitude,
    required double longitude,
  }) async {
    try {
      await _db.collection('trucks').doc(truckId).update({
        'latitude': latitude,
        'longitude': longitude,
        'lastUpdated': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('❌ updateTruckLocation error: $e');
    }
  }

  // 📊 Get truck details
  static Future<Map<String, dynamic>?> getTruckDetails(String truckId) async {
    try {
      final doc = await _db.collection('trucks').doc(truckId).get();
      return doc.data();
    } catch (e) {
      return null;
    }
  }

  // 📋 Get available trucks
  static Future<List<Map<String, dynamic>>> getAvailableTrucks(
    String truckType,
  ) async {
    try {
      final snapshot = await _db
          .collection('trucks')
          .where('type', isEqualTo: truckType)
          .where('status', isEqualTo: 'available')
          .get();

      return snapshot.docs.map((e) => e.data()).toList();
    } catch (e) {
      return [];
    }
  }
}
