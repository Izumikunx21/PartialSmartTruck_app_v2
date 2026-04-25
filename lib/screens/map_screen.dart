import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geolocator/geolocator.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/route_service.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  LatLng? currentLocation;
  String? errorMessage;

  /// 🚚 Truck positions (from trucks collection)
  final Map<String, LatLng> truckPositions = {};

  /// 📦 Booking data (from bookings collection)
  final Map<String, Map<String, dynamic>> bookingData = {};

  /// 🛣️ OSRM routes cache (bookingId -> RoutePoint)
  final Map<String, RoutePoint?> bookingRoutes = {};

  /// 🔄 Route fetching states
  final Set<String> routeFetchingInProgress = {};

  /// 🧪 Test data state
  bool hasTestData = false;

  @override
  void initState() {
    super.initState();
    getLocation();
  }

  Future<void> getLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        setState(() => errorMessage = "Location services disabled");
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.deniedForever ||
          permission == LocationPermission.denied) {
        setState(() => errorMessage = "Location permission denied");
        return;
      }

      Position position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      setState(() {
        currentLocation = LatLng(position.latitude, position.longitude);
        errorMessage = null;
      });
    } catch (e) {
      setState(() => errorMessage = e.toString());
    }
  }

  /// � Get BOOKINGS stream (route data source)
  Stream<QuerySnapshot> getBookingsStream() {
    return FirebaseFirestore.instance
        .collection('bookings')
        .where('status', whereIn: ['truck_assigned', 'in_transit', 'completed'])
        .snapshots();
  }

  /// 🚚 Get TRUCKS stream (location data source)
  Stream<QuerySnapshot> getTrucksStream() {
    return FirebaseFirestore.instance.collection('trucks').snapshots();
  }

  /// 🛣️ Fetch OSRM route for booking
  Future<void> _fetchBookingRoute(
    String bookingId,
    double pickupLat,
    double pickupLng,
    double destinationLat,
    double destinationLng,
  ) async {
    // Skip if already fetching or route already cached
    if (routeFetchingInProgress.contains(bookingId) ||
        bookingRoutes.containsKey(bookingId)) {
      return;
    }

    routeFetchingInProgress.add(bookingId);

    try {
      debugPrint('🛣️ Fetching OSRM route for booking $bookingId');

      final route = await RouteService.getRoute(
        pickupLat,
        pickupLng,
        destinationLat,
        destinationLng,
      );

      if (mounted) {
        setState(() {
          bookingRoutes[bookingId] = route;
          routeFetchingInProgress.remove(bookingId);
        });

        if (route != null) {
          debugPrint(
            '✅ Route for booking $bookingId: ${RouteService.formatDistance(route.distance)}',
          );
        }
      }
    } catch (e) {
      debugPrint('❌ Error fetching route for booking $bookingId: $e');
      if (mounted) {
        setState(() {
          routeFetchingInProgress.remove(bookingId);
        });
      }
    }
  }

  /// 🔢 safe number parser
  double safeDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    return double.tryParse(value.toString()) ?? 0.0;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: currentLocation == null
          ? const Center(child: CircularProgressIndicator())
          : StreamBuilder<QuerySnapshot>(
              stream: getTrucksStream(),
              builder: (context, truckSnapshot) {
                // ✅ UPDATE TRUCK POSITIONS
                if (truckSnapshot.hasData) {
                  for (var doc in truckSnapshot.data!.docs) {
                    final data = doc.data() as Map<String, dynamic>;
                    final truckId = doc.id;

                    final lat = safeDouble(data['latitude'] ?? data['lat']);
                    final lng = safeDouble(data['longitude'] ?? data['lng']);

                    if (lat != 0 && lng != 0) {
                      truckPositions[truckId] = LatLng(lat, lng);
                    }
                  }
                }

                // ✅ NOW LISTEN TO BOOKINGS FOR ROUTE DATA
                return StreamBuilder<QuerySnapshot>(
                  stream: getBookingsStream(),
                  builder: (context, bookingSnapshot) {
                    final List<Marker> markers = [];
                    final List<Polyline> routes = [];

                    // 📦 PROCESS BOOKINGS (ROUTE DATA)
                    if (bookingSnapshot.hasData) {
                      for (var doc in bookingSnapshot.data!.docs) {
                        final booking = doc.data() as Map<String, dynamic>;
                        final bookingId = doc.id;

                        // Store booking data
                        bookingData[bookingId] = booking;

                        // 📍 GET ROUTE COORDINATES FROM BOOKING
                        final pickupLat = safeDouble(booking['pickupLat']);
                        final pickupLng = safeDouble(booking['pickupLng']);
                        final destinationLat = safeDouble(
                          booking['destinationLat'],
                        );
                        final destinationLng = safeDouble(
                          booking['destinationLng'],
                        );

                        debugPrint(
                          '📦 Booking $bookingId → pickup:($pickupLat,$pickupLng) dest:($destinationLat,$destinationLng)',
                        );

                        // ✅ FETCH OSRM ROUTE IF VALID
                        if (pickupLat != 0 &&
                            pickupLng != 0 &&
                            destinationLat != 0 &&
                            destinationLng != 0) {
                          _fetchBookingRoute(
                            bookingId,
                            pickupLat,
                            pickupLng,
                            destinationLat,
                            destinationLng,
                          );

                          // ✅ ADD ORANGE OSRM ROUTE IF AVAILABLE
                          if (bookingRoutes[bookingId] != null) {
                            routes.add(
                              Polyline(
                                points: bookingRoutes[bookingId]!.points,
                                strokeWidth: 5,
                                color: Colors.orange,
                              ),
                            );
                            debugPrint(
                              '✅ Added OSRM route for booking $bookingId',
                            );
                          } else {
                            debugPrint(
                              '⏳ Route still fetching for booking $bookingId',
                            );
                          }
                        }

                        // 🚚 GET TRUCK MARKER FROM ASSIGNED TRUCK
                        final assignedTruckId = booking['assignedTruck'];
                        if (assignedTruckId != null &&
                            truckPositions.containsKey(assignedTruckId)) {
                          final truckLocation =
                              truckPositions[assignedTruckId]!;

                          // Get truck data for driver name
                          QueryDocumentSnapshot? truckDoc;
                          try {
                            truckDoc = truckSnapshot.data?.docs.firstWhere(
                              (doc) => doc.id == assignedTruckId,
                            );
                          } catch (e) {
                            // Document not found
                            truckDoc = null;
                          }

                          final truckData =
                              truckDoc?.data() as Map<String, dynamic>?;

                          markers.add(
                            Marker(
                              point: truckLocation,
                              width: 55,
                              height: 55,
                              child: Column(
                                children: [
                                  const Icon(
                                    Icons.local_shipping,
                                    color: Colors.red,
                                    size: 28,
                                  ),
                                  Text(
                                    truckData?['driverName'] ?? 'Truck',
                                    style: const TextStyle(fontSize: 10),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          );

                          debugPrint(
                            '🚚 Added marker for truck $assignedTruckId',
                          );
                        }
                      }
                    }

                    return FlutterMap(
                      options: MapOptions(
                        initialCenter: currentLocation!,
                        initialZoom: 13,
                        minZoom: 9,
                        maxZoom: 18,
                      ),
                      children: [
                        /// 🗺️ MAP TILES
                        TileLayer(
                          urlTemplate:
                              'https://{s}.basemaps.cartocdn.com/light_all/{z}/{x}/{y}.png',
                          subdomains: const ['a', 'b', 'c', 'd'],
                          maxZoom: 19,
                        ),

                        /// 🛣 OSRM ROUTES
                        PolylineLayer(polylines: routes),

                        /// 🚚 TRUCK MARKERS
                        MarkerLayer(markers: markers),

                        /// 📍 USER LOCATION
                        MarkerLayer(
                          markers: [
                            Marker(
                              point: currentLocation!,
                              width: 60,
                              height: 60,
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  Container(
                                    width: 60,
                                    height: 60,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: Colors.blue.withOpacity(0.15),
                                    ),
                                  ),
                                  Container(
                                    width: 28,
                                    height: 28,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: Colors.blue.withOpacity(0.4),
                                      border: Border.all(
                                        color: Colors.blue,
                                        width: 2,
                                      ),
                                    ),
                                  ),
                                  const Icon(
                                    Icons.my_location,
                                    color: Colors.blue,
                                    size: 14,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    );
                  },
                );
              },
            ),
    );
  }
}
