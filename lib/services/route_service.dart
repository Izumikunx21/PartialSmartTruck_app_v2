import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:latlong2/latlong.dart';

class RoutePoint {
  final double distance; // in meters
  final int duration; // in seconds
  final List<LatLng> points; // polyline coordinates

  RoutePoint({
    required this.distance,
    required this.duration,
    required this.points,
  });
}

class RouteService {
  // Using OSRM (Open Source Routing Machine) - Free routing for highways
  static const String _osrmBaseUrl = 'https://router.project-osrm.org/route/v1';

  /// Fetch route between two points using OSRM API
  /// Returns actual highway route with polyline coordinates
  static Future<RoutePoint?> getRoute(
    double pickupLat,
    double pickupLng,
    double destinationLat,
    double destinationLng,
  ) async {
    try {
      // OSRM expects: lng,lat (opposite of LatLng)
      final String coordinates =
          '$pickupLng,$pickupLat;$destinationLng,$destinationLat';

      final Uri uri = Uri.parse(
        '$_osrmBaseUrl/driving/$coordinates?overview=full&geometries=geojson',
      );

      debugPrint('🛣️ Fetching route from OSRM: $uri');

      final response = await http
          .get(uri, headers: {'User-Agent': 'FleetLink/1.0'})
          .timeout(
            const Duration(seconds: 15),
            onTimeout: () {
              throw Exception('Route request timeout');
            },
          );

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(response.body);

        // Check if route was found
        if (data['code'] != 'Ok' || (data['routes'] as List).isEmpty) {
          debugPrint('❌ OSRM Error: ${data['code']}');
          return null;
        }

        final route = data['routes'][0];
        final int distance = (route['distance'] as num).toInt(); // meters
        final int duration = (route['duration'] as num).toInt(); // seconds

        // Decode polyline from GeoJSON
        final List<dynamic> geometry = route['geometry']['coordinates'];
        final List<LatLng> points = geometry
            .map((coord) => LatLng(coord[1].toDouble(), coord[0].toDouble()))
            .toList();

        debugPrint(
          '✅ Route found: ${(distance / 1000).toStringAsFixed(2)}km, ${(duration / 60).toStringAsFixed(0)}min, ${points.length} points',
        );

        return RoutePoint(
          distance: distance.toDouble(),
          duration: duration,
          points: points,
        );
      } else {
        debugPrint('❌ OSRM HTTP Error: ${response.statusCode}');
        return null;
      }
    } catch (e) {
      debugPrint('❌ Error fetching route: $e');
      return null;
    }
  }

  /// Format distance to human-readable format
  static String formatDistance(double meters) {
    if (meters < 1000) {
      return '${meters.toStringAsFixed(0)}m';
    }
    return '${(meters / 1000).toStringAsFixed(2)}km';
  }

  /// Format duration to human-readable format
  static String formatDuration(int seconds) {
    final minutes = seconds ~/ 60;
    final hours = minutes ~/ 60;
    final remainingMinutes = minutes % 60;

    if (hours > 0) {
      return '${hours}h ${remainingMinutes}m';
    }
    return '${minutes}m';
  }

  /// Calculate fare based on actual route distance and truck type
  static double calculateRoutefare(String truckType, double distanceMeters) {
    const Map<String, Map<String, double>> pricing = {
      "Small Truck": {"base": 200, "perKm": 15},
      "Medium Truck": {"base": 400, "perKm": 25},
      "Large Truck": {"base": 800, "perKm": 40},
    };

    if (!pricing.containsKey(truckType)) {
      return 0;
    }

    final distanceKm = distanceMeters / 1000;
    final basePrice = pricing[truckType]!['base']!;
    final perKmPrice = pricing[truckType]!['perKm']!;

    return basePrice + (distanceKm * perKmPrice);
  }
}
