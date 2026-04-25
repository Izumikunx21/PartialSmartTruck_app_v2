import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class ShipmentDetailsScreen extends StatelessWidget {
  final String bookingId;

  const ShipmentDetailsScreen({super.key, required this.bookingId});

  Stream<DocumentSnapshot> getBookingStream() {
    return FirebaseFirestore.instance
        .collection('bookings')
        .doc(bookingId)
        .snapshots();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),

      appBar: AppBar(
        title: const Text("Shipment Details"),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        elevation: 0,
      ),

      body: StreamBuilder<DocumentSnapshot>(
        stream: getBookingStream(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || !snapshot.data!.exists) {
            return const Center(child: Text("Shipment not found"));
          }

          final data = snapshot.data!.data() as Map<String, dynamic>;
          final status = data['status'] ?? 'pending';

          final timestamp = data['createdAt'];
          String formattedDate = "N/A";

          if (timestamp != null && timestamp is Timestamp) {
            formattedDate = DateFormat(
              'MMM d, yyyy • hh:mm a',
            ).format(timestamp.toDate());
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 📦 HEADER
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.black,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Shipment #${bookingId.substring(0, 6)}",
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        "Truck: ${data['truckType'] ?? 'N/A'}",
                        style: const TextStyle(color: Colors.white70),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // 📍 ROUTE
                _infoCard(
                  title: "Route",
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _row("Pickup", data['pickupLocation'] ?? ''),
                      const SizedBox(height: 6),
                      _row("Destination", data['destination'] ?? ''),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // 🚦 STATUS TIMELINE (IMPROVED)
                _infoCard(
                  title: "Shipment Progress",
                  child: Column(
                    children: [
                      _timelineStep("Dispatching", status, "pending"),
                      _timelineStep("Assigned", status, "assigned"),
                      _timelineStep("In Transit", status, "in_transit"),
                      _timelineStep("Completed", status, "completed"),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // 👨‍✈️ DRIVER
                _infoCard(
                  title: "Driver",
                  child: (data['driverName'] != null)
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              data['driverName'],
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text("Plate: ${data['truckPlate'] ?? 'N/A'}"),
                          ],
                        )
                      : const Text(
                          "No driver assigned yet",
                          style: TextStyle(color: Colors.grey),
                        ),
                ),

                const SizedBox(height: 16),

                // 📅 DATE
                _infoCard(title: "Created At", child: Text(formattedDate)),
              ],
            ),
          );
        },
      ),
    );
  }

  // 🧩 CARD
  Widget _infoCard({required String title, required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }

  // 📍 ROW
  Widget _row(String label, String value) {
    return Row(
      children: [
        Text("$label: ", style: const TextStyle(fontWeight: FontWeight.bold)),
        Expanded(child: Text(value)),
      ],
    );
  }

  // 🚦 IMPROVED TIMELINE (SMART ACTIVE HIGHLIGHT)
  Widget _timelineStep(String label, String current, String step) {
    bool isActive = current == step;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(
            isActive ? Icons.check_circle : Icons.radio_button_unchecked,
            color: isActive ? Colors.green : Colors.grey,
          ),
          const SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(
              color: isActive ? Colors.black : Colors.grey,
              fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }
}
