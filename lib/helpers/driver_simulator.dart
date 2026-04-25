import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'dart:async';

/// 🚗 Simulates driver movement for testing
class DriverSimulator {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static Timer? _simulationTimer;
  static bool _isRunning = false;

  /// 🎬 Start simulating truck movement from pickup to destination
  static Future<void> startSimulatedMovement({
    required String truckId,
    required double pickupLat,
    required double pickupLng,
    required double destinationLat,
    required double destinationLng,
    int intervalSeconds = 2, // Update every 2 seconds
  }) async {
    if (_isRunning) {
      debugPrint('⚠️ Simulation already running');
      return;
    }

    _isRunning = true;
    int step = 0;
    const totalSteps = 20; // Will move in 20 steps

    debugPrint('🎬 Starting driver simulation for truck $truckId');

    _simulationTimer = Timer.periodic(Duration(seconds: intervalSeconds), (
      timer,
    ) async {
      try {
        // Calculate current position (linear interpolation)
        final progress = step / totalSteps;
        final currentLat = pickupLat + (destinationLat - pickupLat) * progress;
        final currentLng = pickupLng + (destinationLng - pickupLng) * progress;

        // Update truck location
        await _firestore.collection('trucks').doc(truckId).update({
          'latitude': currentLat,
          'longitude': currentLng,
          'lastUpdated': FieldValue.serverTimestamp(),
        });

        debugPrint(
          '📍 Truck moved to: $currentLat, $currentLng (${(progress * 100).toStringAsFixed(0)}%)',
        );

        step++;

        // Stop when destination reached
        if (step > totalSteps) {
          stopSimulatedMovement();
          debugPrint('✅ Truck reached destination!');
        }
      } catch (e) {
        debugPrint('❌ Error updating truck location: $e');
      }
    });
  }

  /// ⏹️ Stop the simulation
  static void stopSimulatedMovement() {
    _simulationTimer?.cancel();
    _isRunning = false;
    debugPrint('⏹️ Driver simulation stopped');
  }

  /// ✅ Is simulation running?
  static bool get isRunning => _isRunning;
}
