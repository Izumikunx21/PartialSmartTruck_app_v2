import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../helpers/driver_simulator.dart';
import '../services/driver_gps_service.dart';
import 'login_screen.dart';

class DriverDashboard extends StatefulWidget {
  const DriverDashboard({super.key});

  @override
  State<DriverDashboard> createState() => _DriverDashboardState();
}

class _DriverDashboardState extends State<DriverDashboard> {
  String? selectedTruckId;
  bool gpsActive = false;
  bool isOnline = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),

      appBar: AppBar(
        title: const Text("Driver Fleet Center 🚚"),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        actions: [
          Switch(
            value: isOnline,
            onChanged: (val) => setState(() => isOnline = val),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
              if (!mounted) return;

              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                (route) => false,
              );
            },
          ),
        ],
      ),

      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('bookings')
            .where('assignedTruck', isEqualTo: selectedTruckId)
            .snapshots(),
        builder: (context, snapshot) {
          final bookings = snapshot.data?.docs ?? [];

          int active = 0;
          int completed = 0;
          int inTransit = 0;

          Map<String, dynamic>? activeTrip;

          for (var doc in bookings) {
            final data = doc.data() as Map<String, dynamic>;
            final status = data['status'];

            if (status == 'in_transit') {
              inTransit++;
              activeTrip = data;
            } else if (status == 'completed') {
              completed++;
            } else {
              active++;
            }
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // 🟢 DRIVER OVERVIEW (Same style as customer HomeScreen)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.black,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isOnline
                            ? "Welcome Driver 🟢 Online"
                            : "Driver Offline 🔴",
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        "Active: $active | In Transit: $inTransit | Completed: $completed",
                        style: const TextStyle(color: Colors.white70),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // 📊 STAT OVERVIEW (like HomeScreen)
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    "Overview",
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),

                const SizedBox(height: 10),

                Row(
                  children: [
                    _statCard("Active Jobs", active, Colors.orange),
                    const SizedBox(width: 10),
                    _statCard("Completed", completed, Colors.green),
                  ],
                ),

                const SizedBox(height: 10),

                Row(
                  children: [
                    _statCard("In Transit", inTransit, Colors.blue),
                    const SizedBox(width: 10),
                    _statCard(
                      "Availability",
                      isOnline ? 1 : 0,
                      isOnline ? Colors.green : Colors.red,
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // 🚛 ACTIVE TRIP (Fleet style card)
                if (activeTrip != null)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.blue.shade200),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          "🚚 Active Trip",
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          "📍 ${activeTrip['pickupLocation']} → ${activeTrip['destination']}",
                        ),
                        Text("💰 ₱${activeTrip['price']}"),
                        const Text(
                          "Status: In Transit",
                          style: TextStyle(
                            color: Colors.blue,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),

                const SizedBox(height: 16),

                // 🚛 TRUCK SELECT
                StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('trucks')
                      .snapshots(),
                  builder: (context, snapshot) {
                    final trucks = snapshot.data?.docs ?? [];

                    return DropdownButton<String>(
                      isExpanded: true,
                      hint: const Text("Select Truck"),
                      value: selectedTruckId,
                      items: trucks.map((t) {
                        final d = t.data() as Map<String, dynamic>;
                        return DropdownMenuItem(
                          value: t.id,
                          child: Text("${d['driverName']} (${t.id})"),
                        );
                      }).toList(),
                      onChanged: (val) => setState(() => selectedTruckId = val),
                    );
                  },
                ),

                const SizedBox(height: 16),

                // 📦 JOB QUEUE (Fleet cards like customer UI)
                if (selectedTruckId == null)
                  const Text("Select a truck to view jobs")
                else
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: bookings.length,
                    itemBuilder: (context, i) {
                      final data = bookings[i].data() as Map<String, dynamic>;
                      final id = bookings[i].id;

                      return _jobCard(id, data);
                    },
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  // 📊 STAT CARD (same style as HomeScreen)
  Widget _statCard(String title, int value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            Text(
              value.toString(),
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            const SizedBox(height: 4),
            Text(title),
          ],
        ),
      ),
    );
  }

  // 📦 JOB CARD (clean fleet style)
  Widget _jobCard(String id, Map<String, dynamic> booking) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: ListTile(
        title: Text(
          "${booking['pickupLocation']} → ${booking['destination']}",
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text("💰 ₱${booking['price']} | ${booking['status']}"),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.navigation, color: Colors.green),
              onPressed: () => _startGPS(id, booking),
            ),
            IconButton(
              icon: const Icon(Icons.play_arrow, color: Colors.blue),
              onPressed: () => _simulate(id, booking),
            ),
          ],
        ),
      ),
    );
  }

  // 📍 GPS
  Future<void> _startGPS(String id, Map<String, dynamic> booking) async {
    await FirebaseFirestore.instance.collection('bookings').doc(id).update({
      'status': 'in_transit',
    });

    setState(() => gpsActive = true);

    await DriverGPSService.startRealTimeTracking(
      truckId: selectedTruckId!,
      updateIntervalSeconds: 10,
    );
  }

  // 🎬 SIMULATION
  Future<void> _simulate(String id, Map<String, dynamic> booking) async {
    await FirebaseFirestore.instance.collection('bookings').doc(id).update({
      'status': 'in_transit',
    });

    await DriverSimulator.startSimulatedMovement(
      truckId: selectedTruckId!,
      pickupLat: (booking['pickupLat'] as num).toDouble(),
      pickupLng: (booking['pickupLng'] as num).toDouble(),
      destinationLat: (booking['destinationLat'] as num).toDouble(),
      destinationLng: (booking['destinationLng'] as num).toDouble(),
    );
  }
}
