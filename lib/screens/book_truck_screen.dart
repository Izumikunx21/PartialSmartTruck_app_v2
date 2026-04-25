import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'payment_screen.dart';
import 'package:intl/intl.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../services/booking_service.dart';
import '../services/route_service.dart';

class BookTruckScreen extends StatefulWidget {
  const BookTruckScreen({super.key});

  @override
  State<BookTruckScreen> createState() => _BookTruckScreenState();
}

class _BookTruckScreenState extends State<BookTruckScreen> {
  // Location tracking
  LatLng? currentLocation;
  String? locationError;

  // Text controllers for address input
  final TextEditingController pickupController = TextEditingController();
  final TextEditingController destinationController = TextEditingController();

  // Loading states
  bool isGeocodingPickup = false;
  bool isGeocodingDestination = false;
  bool isRouteFetching = false;

  DateTime? selectedDateTime;
  String selectedTruck = "Small Truck";
  SavedLocation? selectedPickup;
  SavedLocation? selectedDestination;

  final MapController mapController = MapController();

  // 🛣️ Route tracking for highway visualization
  RoutePoint? currentRoute;

  // 💰 Cached pricing from Firestore
  final Map<String, double> cachedPricing = {
    "Small Truck": 200,
    "Medium Truck": 400,
    "Large Truck": 800,
  };
  final Map<String, double> cachedPerKm = {
    "Small Truck": 15,
    "Medium Truck": 25,
    "Large Truck": 40,
  };

  @override
  void dispose() {
    pickupController.dispose();
    destinationController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    getLocation();
    loadPricingFromFirestore(); // Load dynamic pricing
  }

  // 💰 Load pricing from Firestore (dynamic rates)
  Future<void> loadPricingFromFirestore() async {
    try {
      debugPrint('💰 Loading pricing from Firestore...');
      for (var truckType in ["Small Truck", "Medium Truck", "Large Truck"]) {
        await BookingService.calculateFareFromFirestore(
          truckType,
          1.0, // 1km to get per-km rate
        );
        // This is just to load and cache - price will be calculated on demand
      }
      debugPrint('✅ Pricing loaded');
    } catch (e) {
      debugPrint('❌ Error loading pricing: $e');
      // Falls back to hardcoded pricing
    }
  }

  Future<void> getLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (!mounted) return;
        setState(() => locationError = "Location services disabled");
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.deniedForever ||
          permission == LocationPermission.denied) {
        if (!mounted) return;
        setState(() => locationError = "Location permission denied");
        return;
      }

      Position position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 0,
          timeLimit: Duration(seconds: 30),
        ),
      );

      if (!mounted) return;

      setState(() {
        currentLocation = LatLng(position.latitude, position.longitude);
        locationError = null;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => locationError = "Error: ${e.toString()}");
    }
  }

  final Map<String, Map<String, dynamic>> truckPricing = {
    "Small Truck": {"base": 200, "perKm": 15},
    "Medium Truck": {"base": 400, "perKm": 25},
    "Large Truck": {"base": 800, "perKm": 40},
  };

  // 📏 Calculate distance in km (using actual route distance when available)
  double calculateDistanceKm() {
    if (selectedPickup == null || selectedDestination == null) {
      return 0.0;
    }

    // 🛣️ Use actual route distance if available, otherwise use straight line
    if (currentRoute != null) {
      return currentRoute!.distance / 1000;
    }

    return BookingService.calculateDistanceKm(
      selectedPickup!.latitude,
      selectedPickup!.longitude,
      selectedDestination!.latitude,
      selectedDestination!.longitude,
    );
  }

  // 💰 Calculate total price
  double calculatePrice() {
    return BookingService.calculateFare(selectedTruck, calculateDistanceKm());
  }

  Future<void> pickDateTime() async {
    final date = await showDatePicker(
      context: context,
      firstDate: DateTime.now(),
      lastDate: DateTime(2030),
      initialDate: DateTime.now(),
    );

    if (date == null) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );

    if (time == null) return;

    setState(() {
      selectedDateTime = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
    });
  }

  // 🗺️ Check if coordinates are within Agusan del Sur bounds
  bool isWithinAgusanDelSur(double lat, double lng) {
    return lat >= 7.8 && lat <= 9.2 && lng >= 124.8 && lng <= 126.2;
  }

  // 🌍 Geocode address using Nominatim API
  Future<void> geocodeAddress(String address, bool isPickup) async {
    if (address.isEmpty) return;

    try {
      if (!mounted) return;
      setState(() {
        if (isPickup) {
          isGeocodingPickup = true;
        } else {
          isGeocodingDestination = true;
        }
      });

      // Nominatim API call
      final Uri uri = Uri.https('nominatim.openstreetmap.org', '/search', {
        'q': address,
        'format': 'json',
        'limit': '1',
      });

      final response = await http
          .get(uri, headers: {'User-Agent': 'FleetLink/1.0'})
          .timeout(
            const Duration(seconds: 10),
            onTimeout: () {
              throw Exception('Geocoding timeout - check your internet');
            },
          );

      if (!mounted) return;

      if (response.statusCode == 200) {
        final List<dynamic> results = jsonDecode(response.body);

        if (results.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Address not found: $address')),
          );
          setState(() {
            if (isPickup) {
              isGeocodingPickup = false;
            } else {
              isGeocodingDestination = false;
            }
          });
          return;
        }

        final location = results.first;
        final double lat = double.parse(location['lat']);
        final double lng = double.parse(location['lon']);

        // ❌ Reject if outside Agusan del Sur
        if (!isWithinAgusanDelSur(lat, lng)) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Location must be within Agusan del Sur only'),
              backgroundColor: Colors.red,
            ),
          );

          setState(() {
            if (isPickup) {
              isGeocodingPickup = false;
            } else {
              isGeocodingDestination = false;
            }
          });

          return;
        }

        final newLocation = SavedLocation(
          name: address,
          latitude: lat,
          longitude: lng,
          address: location['display_name'] ?? address,
        );

        setState(() {
          if (isPickup) {
            selectedPickup = newLocation;
            isGeocodingPickup = false;
          } else {
            selectedDestination = newLocation;
            isGeocodingDestination = false;
          }
        });

        // 🗺️ Fit map to route and 🛣️ fetch actual highway route
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _fitMapToRoute();
          _fetchAndUpdateRoute();
        });
      } else {
        throw Exception('Geocoding failed: ${response.statusCode}');
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error: ${e.toString()}')));

      setState(() {
        if (isPickup) {
          isGeocodingPickup = false;
        } else {
          isGeocodingDestination = false;
        }
      });
    }
  }

  // �️ Fetch actual highway route using OSRM API
  Future<void> _fetchAndUpdateRoute() async {
    if (selectedPickup == null || selectedDestination == null) {
      setState(() => currentRoute = null);
      return;
    }

    setState(() => isRouteFetching = true);

    try {
      debugPrint(
        '🛣️ Fetching route from ${selectedPickup!.name} to ${selectedDestination!.name}',
      );

      final route = await RouteService.getRoute(
        selectedPickup!.latitude,
        selectedPickup!.longitude,
        selectedDestination!.latitude,
        selectedDestination!.longitude,
      );

      if (!mounted) return;

      setState(() {
        currentRoute = route;
        isRouteFetching = false;
      });

      if (route != null) {
        debugPrint(
          '✅ Route fetched: ${RouteService.formatDistance(route.distance)}',
        );
      } else {
        debugPrint('⚠️ Route not found');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Could not find route. Using direct distance.'),
              backgroundColor: Colors.orange,
            ),
          );
        }
      }
    } catch (e) {
      debugPrint('❌ Route fetch error: $e');
      if (mounted) {
        setState(() => isRouteFetching = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Route error: ${e.toString()}'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    }
  }

  // �🗺️ Fit map to show both pickup and destination with bounds
  void _fitMapToRoute() {
    if (selectedPickup == null || selectedDestination == null) return;

    final bounds = LatLngBounds(
      LatLng(selectedPickup!.latitude, selectedPickup!.longitude),
      LatLng(selectedDestination!.latitude, selectedDestination!.longitude),
    );

    mapController.fitCamera(
      CameraFit.bounds(bounds: bounds, padding: const EdgeInsets.all(50)),
    );
  }

  String formatDateTime(DateTime dt) =>
      DateFormat('EEE, MMM d • hh:mm a').format(dt);

  void proceedToPayment() async {
    if (selectedPickup == null ||
        selectedDestination == null ||
        selectedDateTime == null ||
        calculateDistanceKm() == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please complete all fields and set locations"),
        ),
      );
      return;
    }

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("User not logged in")));
      return;
    }

    // � GO TO PAYMENT (will save booking after successful payment)
    try {
      // 💰 Get price from Firestore (not hardcoded)
      final distanceKm = calculateDistanceKm();
      final price = await BookingService.calculateFareFromFirestore(
        selectedTruck,
        distanceKm,
      );

      debugPrint('💳 Proceeding to payment with price: ₱$price');

      if (!mounted) return;

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => PaymentScreen(
            userId: user.uid,
            pickupLocation: selectedPickup!.name,
            destination: selectedDestination!.name,
            truckType: selectedTruck,
            schedule: selectedDateTime!,
            distanceKm: distanceKm,
            price: price,
            pickupLat: selectedPickup!.latitude,
            pickupLng: selectedPickup!.longitude,
            destinationLat: selectedDestination!.latitude,
            destinationLng: selectedDestination!.longitude,
          ),
        ),
      );
    } catch (e) {
      debugPrint('❌ Error calculating price: $e');
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error calculating price: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),

      // 💰 Sticky bottom button
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: SizedBox(
            height: 55,
            child: ElevatedButton(
              onPressed: proceedToPayment,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.black,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Text(
                selectedPickup == null || selectedDestination == null
                    ? "Confirm Booking"
                    : "Confirm • ₱${calculatePrice().toStringAsFixed(0)}",
                style: const TextStyle(fontSize: 16, color: Colors.white),
              ),
            ),
          ),
        ),
      ),

      appBar: AppBar(
        title: const Text("Book Truck"),
        centerTitle: true,
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
      ),

      body: SingleChildScrollView(
        child: Column(
          children: [
            // 🗺️ REAL MAP WITH MARKERS & ROUTE
            SizedBox(
              height: 380,
              child: currentLocation == null
                  ? const Center(child: CircularProgressIndicator())
                  : FlutterMap(
                      mapController: mapController,
                      options: MapOptions(
                        initialCenter: currentLocation!,
                        initialZoom: 15,
                        minZoom: 8,
                        maxZoom: 17,
                      ),
                      children: [
                        // 🗺️ CARTODB POSITRON (no blocking)
                        TileLayer(
                          urlTemplate:
                              'https://{s}.basemaps.cartocdn.com/light_all/{z}/{x}/{y}.png',
                          subdomains: const ['a', 'b', 'c', 'd'],
                          maxZoom: 19,
                        ),

                        // 📍 MARKERS & ROUTE - Using actual highway polyline
                        if (selectedPickup != null &&
                            selectedDestination != null)
                          PolylineLayer(
                            polylines: [
                              Polyline(
                                points:
                                    currentRoute?.points ??
                                    [
                                      LatLng(
                                        selectedPickup!.latitude,
                                        selectedPickup!.longitude,
                                      ),
                                      LatLng(
                                        selectedDestination!.latitude,
                                        selectedDestination!.longitude,
                                      ),
                                    ],
                                strokeWidth: 4,
                                color: Colors.blue,
                              ),
                            ],
                          ),

                        // 📌 MARKERS
                        MarkerLayer(
                          markers: [
                            if (selectedPickup != null)
                              Marker(
                                point: LatLng(
                                  selectedPickup!.latitude,
                                  selectedPickup!.longitude,
                                ),
                                width: 40,
                                height: 40,
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: Colors.green,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.white,
                                      width: 2,
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.location_on,
                                    color: Colors.white,
                                    size: 20,
                                  ),
                                ),
                              ),
                            if (selectedDestination != null)
                              Marker(
                                point: LatLng(
                                  selectedDestination!.latitude,
                                  selectedDestination!.longitude,
                                ),
                                width: 40,
                                height: 40,
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: Colors.red,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: Colors.white,
                                      width: 2,
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.flag,
                                    color: Colors.white,
                                    size: 20,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
            ),

            const SizedBox(height: 16),

            // 📍 PICKUP & DESTINATION FORM (below map)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _card(
                child: Column(
                  children: [
                    // 📍 PICKUP LOCATION TEXT FIELD
                    TextFormField(
                      controller: pickupController,
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.location_on),
                        hintText: 'Enter pickup (Agusan del Sur only)',
                        border: InputBorder.none,
                        isDense: true,
                        suffixIcon: isGeocodingPickup
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: Padding(
                                  padding: EdgeInsets.all(12.0),
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                ),
                              )
                            : null,
                      ),
                      onChanged: (value) {},
                      onFieldSubmitted: (value) {
                        if (value.isNotEmpty) {
                          geocodeAddress(value, true);
                        }
                      },
                    ),
                    if (selectedPickup != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 8.0),
                        child: Text(
                          '✓ ${selectedPickup!.name}',
                          style: const TextStyle(
                            color: Colors.green,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    const Divider(),
                    // 🎯 DESTINATION TEXT FIELD
                    TextFormField(
                      controller: destinationController,
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.flag),
                        hintText: 'Enter destination (Agusan del Sur only)',
                        border: InputBorder.none,
                        isDense: true,
                        suffixIcon: isGeocodingDestination
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: Padding(
                                  padding: EdgeInsets.all(12.0),
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                ),
                              )
                            : null,
                      ),
                      onChanged: (value) {},
                      onFieldSubmitted: (value) {
                        if (value.isNotEmpty) {
                          geocodeAddress(value, false);
                        }
                      },
                    ),
                    if (selectedDestination != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 8.0),
                        child: Text(
                          '✓ ${selectedDestination!.name}',
                          style: const TextStyle(
                            color: Colors.green,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // 📅 DATE TIME
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: GestureDetector(
                onTap: pickDateTime,
                child: _card(
                  child: Row(
                    children: [
                      const Icon(Icons.calendar_month),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          selectedDateTime == null
                              ? "Schedule pickup time"
                              : formatDateTime(selectedDateTime!),
                        ),
                      ),
                      const Icon(Icons.arrow_forward_ios, size: 14),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 16),

            // 🚚 TRUCK SELECTION
            SizedBox(
              height: 120,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: truckPricing.entries.map((entry) {
                  final isSelected = selectedTruck == entry.key;

                  return GestureDetector(
                    onTap: () => setState(() => selectedTruck = entry.key),
                    child: Container(
                      width: 160,
                      margin: const EdgeInsets.only(right: 12),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: isSelected ? Colors.black : Colors.white,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.local_shipping,
                            color: isSelected ? Colors.white : Colors.black,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            entry.key,
                            style: TextStyle(
                              color: isSelected ? Colors.white : Colors.black,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            "₱${entry.value['base']}",
                            style: TextStyle(
                              fontSize: 12,
                              color: isSelected ? Colors.white70 : Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),

            const SizedBox(height: 12),

            // 💰 PRICE DISPLAY WITH BREAKDOWN
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _card(
                color: Colors.blue.shade50,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          "Distance & Pricing",
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        Text(
                          "${calculateDistanceKm().toStringAsFixed(2)} km",
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                    // 🛣️ Show route information when available
                    if (currentRoute != null) ...[
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            "Est. Duration",
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade600,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                          Text(
                            RouteService.formatDuration(currentRoute!.duration),
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade700,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ] else if (isRouteFetching) ...[
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            "Est. Duration",
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade600,
                            ),
                          ),
                          SizedBox(
                            width: 12,
                            height: 12,
                            child: CircularProgressIndicator(
                              strokeWidth: 1.5,
                              valueColor: AlwaysStoppedAnimation(
                                Colors.grey.shade500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          "${selectedTruck} Base",
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey.shade700,
                          ),
                        ),
                        Text(
                          "₱${truckPricing[selectedTruck]!['base']}",
                          style: TextStyle(color: Colors.grey.shade700),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          "Distance (${truckPricing[selectedTruck]!['perKm']}/km)",
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.grey.shade700,
                          ),
                        ),
                        Text(
                          "₱${(calculateDistanceKm() * truckPricing[selectedTruck]!['perKm']).toStringAsFixed(2)}",
                          style: TextStyle(color: Colors.grey.shade700),
                        ),
                      ],
                    ),
                    const Divider(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          "Total",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                        Text(
                          "₱${calculatePrice().toStringAsFixed(2)}",
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: Colors.green,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 100),
          ],
        ),
      ),
    );
  }

  Widget _card({required Widget child, Color? color}) {
    return Container(
      padding: const EdgeInsets.all(14),
      width: double.infinity,
      decoration: BoxDecoration(
        color: color ?? Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: child,
    );
  }
}
