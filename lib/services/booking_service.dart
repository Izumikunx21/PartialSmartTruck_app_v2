import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';

class SavedLocation {
  final String name;
  final double latitude;
  final double longitude;
  final String address;

  SavedLocation({
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.address,
  });
}

class BookingService {
  //  Truck pricing
  static const Map<String, Map<String, dynamic>> truckPricing = {
    "Small Truck": {"base": 200, "perKm": 15},
    "Medium Truck": {"base": 400, "perKm": 25},
    "Large Truck": {"base": 800, "perKm": 40},
  };

  // 📏 Calculate distance between two coordinates (in km)
  static double calculateDistanceKm(
    double pickupLat,
    double pickupLng,
    double destinationLat,
    double destinationLng,
  ) {
    if (pickupLat == 0 ||
        pickupLng == 0 ||
        destinationLat == 0 ||
        destinationLng == 0) {
      return 0.0;
    }

    // Using Geolocator's built-in distance calculation
    final distanceInMeters = Geolocator.distanceBetween(
      pickupLat,
      pickupLng,
      destinationLat,
      destinationLng,
    );

    return distanceInMeters / 1000; // Convert to km
  }

  // 💰 DYNAMIC: Get pricing from Firestore
  static Future<double> calculateFareFromFirestore(
    String truckType,
    double distanceKm,
  ) async {
    try {
      final pricingDoc = await FirebaseFirestore.instance
          .collection('pricing')
          .doc(truckType)
          .get();

      if (!pricingDoc.exists) {
        // Fallback to hardcoded if not in Firestore
        return calculateFare(truckType, distanceKm);
      }

      final pricing = pricingDoc.data()!;
      final base = (pricing['base'] ?? 200).toDouble();
      final perKm = (pricing['perKm'] ?? 15).toDouble();

      return base + (distanceKm * perKm);
    } catch (e) {
      // Fallback to hardcoded pricing on error
      return calculateFare(truckType, distanceKm);
    }
  }

  // ✅ VALIDATE BOOKING - Check if fare is correct
  static Future<bool> validateBooking({
    required String userId,
    required String truckType,
    required double calculatedPrice,
    required double distanceKm,
  }) async {
    try {
      // ✅ Check user exists
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .get();

      if (!userDoc.exists) {
        throw Exception('User does not exist');
      }

      // ✅ Get expected price from Firestore
      final expectedPrice = await calculateFareFromFirestore(
        truckType,
        distanceKm,
      );

      // ✅ Allow ±₱50 variance (network delays, rounding)
      final variance = (calculatedPrice - expectedPrice).abs();
      if (variance > 50) {
        throw Exception(
          'Price mismatch: Expected ₱${expectedPrice.toStringAsFixed(2)}, '
          'got ₱${calculatedPrice.toStringAsFixed(2)}',
        );
      }

      return true;
    } catch (e) {
      throw Exception('Booking validation failed: $e');
    }
  }

  // � FALLBACK: Calculate fare from hardcoded pricing
  static double calculateFare(String truckType, double distanceKm) {
    final pricing = truckPricing[truckType] ?? truckPricing['Small Truck']!;
    return pricing['base'] + (distanceKm * pricing['perKm']);
  }

  // �💾 CREATE BOOKING - Validated and saved to Firestore
  static Future<String> createBooking({
    required String userId,
    required String truckType,
    required String pickupLocation,
    required String destination,
    required DateTime schedule,
    required double distanceKm,
    required double price,
    required double pickupLat,
    required double pickupLng,
    required double destinationLat,
    required double destinationLng,
  }) async {
    try {
      // ✅ Validate before saving
      final isValid = await validateBooking(
        userId: userId,
        truckType: truckType,
        calculatedPrice: price,
        distanceKm: distanceKm,
      );

      if (!isValid) {
        throw Exception('Booking validation failed');
      }

      // ✅ Create booking in Firestore
      final docRef = await FirebaseFirestore.instance
          .collection('bookings')
          .add({
            'userId': userId,
            'truckType': truckType,
            'pickupLocation': pickupLocation,
            'destination': destination,
            'pickupLat': pickupLat,
            'pickupLng': pickupLng,
            'destinationLat': destinationLat,
            'destinationLng': destinationLng,
            'schedule': schedule,
            'distanceKm': distanceKm,
            'price': price,
            'status': 'pending_payment',
            'assignedTruck': null,
            'createdAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          });

      return docRef.id;
    } catch (e) {
      throw Exception('Failed to create booking: $e');
    }
  }

  // ✅ UPDATE BOOKING STATUS
  static Future<void> updateBookingStatus(
    String bookingId,
    String newStatus,
  ) async {
    try {
      await FirebaseFirestore.instance
          .collection('bookings')
          .doc(bookingId)
          .update({
            'status': newStatus,
            'updatedAt': FieldValue.serverTimestamp(),
          });
    } catch (e) {
      throw Exception('Failed to update booking: $e');
    }
  }

  // ✅ ASSIGN TRUCK TO BOOKING
  static Future<void> assignTruckToBooking(
    String bookingId,
    String truckId,
  ) async {
    try {
      await FirebaseFirestore.instance
          .collection('bookings')
          .doc(bookingId)
          .update({
            'assignedTruck': truckId,
            'assignedAt': FieldValue.serverTimestamp(),
            'status': 'truck_assigned',
          });
    } catch (e) {
      throw Exception('Failed to assign truck: $e');
    }
  }
}
