import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter/foundation.dart';
import 'dart:async';

/// 🚗 Real GPS tracking service for drivers
/// Updates truck location continuously in Firestore
class DriverGPSService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static Timer? _trackingTimer;
  static bool _isTracking = false;

  /// 🎯 Start real-time GPS tracking
  /// Continuously updates truck location in Firestore every X seconds
  static Future<void> startRealTimeTracking({
    required String truckId,
    int updateIntervalSeconds = 10, // Update every 10 seconds
  }) async {
    // Check permissions
    bool hasPermission = await _checkLocationPermission();
    if (!hasPermission) {
      debugPrint('❌ Location permission denied');
      return;
    }

    if (_isTracking) {
      debugPrint('⚠️ Tracking already running');
      return;
    }

    _isTracking = true;
    debugPrint(
      '📍 Starting real GPS tracking for truck $truckId (update every ${updateIntervalSeconds}s)',
    );

    // Initial update
    await _updateTruckLocation(truckId);

    // Continuous updates
    _trackingTimer = Timer.periodic(Duration(seconds: updateIntervalSeconds), (
      _,
    ) async {
      await _updateTruckLocation(truckId);
    });
  }

  /// 📍 Update truck location once
  static Future<void> _updateTruckLocation(String truckId) async {
    try {
      // Get current position
      Position position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 5, // Only update if moved 5+ meters
          timeLimit: Duration(seconds: 5),
        ),
      );

      // Update in Firestore
      await _firestore.collection('trucks').doc(truckId).update({
        'latitude': position.latitude,
        'longitude': position.longitude,
        'lastUpdated': FieldValue.serverTimestamp(),
        'accuracy': position.accuracy,
        'speed': position.speed, // For analytics
      });

      debugPrint(
        '📍 Truck $truckId location: ${position.latitude}, ${position.longitude}',
      );
    } catch (e) {
      debugPrint('❌ Error updating location: $e');
    }
  }

  /// ✅ Stop real-time tracking
  static void stopRealTimeTracking() {
    _trackingTimer?.cancel();
    _isTracking = false;
    debugPrint('⏹️ GPS tracking stopped');
  }

  /// 🔍 Check location permission
  static Future<bool> _checkLocationPermission() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      debugPrint('❌ Location services disabled');
      return false;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.deniedForever ||
        permission == LocationPermission.denied) {
      debugPrint('❌ Location permission denied');
      return false;
    }

    return true;
  }

  /// 📊 Is tracking active?
  static bool get isTracking => _isTracking;

  /// 🛑 Emergency stop tracking (power save mode)
  static Future<void> emergencyStop() async {
    stopRealTimeTracking();
    debugPrint('🛑 Emergency stop - tracking disabled');
  }
}
