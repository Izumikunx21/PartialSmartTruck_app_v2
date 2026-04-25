import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class GeocodedAddress {
  final String name;
  final double latitude;
  final double longitude;
  final String address;

  GeocodedAddress({
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.address,
  });
}

class GeocodingService {
  // 🔑 Replace with your ORS API key
  static const String _apiKey =
      'eyJvcmciOiI1YjNjZTM1OTc4NTExMTAwMDFjZjYyNDgiLCJpZCI6IjFmNjA1YTYyNzc5ZDQ1YTA5OTJjNTkyOWVjZWI3NGY2IiwiaCI6Im11cm11cjY0In0=';

  static const String _baseUrl =
      'https://api.openrouteservice.org/geocode/search';

  /// 🔍 Search addresses (Autocomplete-style)
  static Future<List<GeocodedAddress>> searchAddresses(String query) async {
    if (query.isEmpty) return [];

    try {
      debugPrint('🔍 ORS Searching: "$query"');

      final uri = Uri.parse(
        '$_baseUrl?api_key=$_apiKey&text=$query&boundary.country=PH&size=8',
      );

      final response = await http.get(uri);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final List features = data['features'] ?? [];

        if (features.isEmpty) {
          debugPrint('⚠️ No results');
          return [];
        }

        final results = features.map((feature) {
          final props = feature['properties'];
          final coords = feature['geometry']['coordinates'];

          return GeocodedAddress(
            name: props['name'] ?? props['label'] ?? 'Unknown',
            latitude: coords[1].toDouble(),
            longitude: coords[0].toDouble(),
            address: props['label'] ?? 'No address',
          );
        }).toList();

        debugPrint('✅ ORS Found ${results.length} results');
        return results;
      } else {
        debugPrint('❌ ORS HTTP Error: ${response.statusCode}');
        return [];
      }
    } catch (e) {
      debugPrint('❌ ORS Search error: $e');
      return [];
    }
  }

  /// 📍 Get single best match
  static Future<GeocodedAddress?> geocodeAddress(String address) async {
    if (address.isEmpty) return null;

    try {
      final results = await searchAddresses(address);
      return results.isNotEmpty ? results.first : null;
    } catch (e) {
      debugPrint('❌ ORS Geocode error: $e');
      return null;
    }
  }

  /// 🔄 Reverse geocode (coords → address)
  static Future<GeocodedAddress?> reverseGeocode(
    double latitude,
    double longitude,
  ) async {
    try {
      debugPrint('🔍 ORS Reverse: $latitude, $longitude');

      final uri = Uri.parse(
        'https://api.openrouteservice.org/geocode/reverse'
        '?api_key=$_apiKey&point.lon=$longitude&point.lat=$latitude',
      );

      final response = await http.get(uri);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final List features = data['features'] ?? [];

        if (features.isEmpty) return null;

        final feature = features.first;
        final props = feature['properties'];
        final coords = feature['geometry']['coordinates'];

        return GeocodedAddress(
          name: props['name'] ?? props['label'] ?? 'Unknown',
          latitude: coords[1].toDouble(),
          longitude: coords[0].toDouble(),
          address: props['label'] ?? 'No address',
        );
      } else {
        debugPrint('❌ ORS Reverse HTTP Error');
        return null;
      }
    } catch (e) {
      debugPrint('❌ ORS Reverse error: $e');
      return null;
    }
  }
}
