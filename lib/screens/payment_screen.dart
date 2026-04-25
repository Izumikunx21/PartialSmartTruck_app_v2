import 'package:flutter/material.dart';
import 'payment_success_screen.dart';
import '../services/booking_service.dart';
import '../services/truck_service.dart';

class PaymentScreen extends StatefulWidget {
  final String userId;
  final double price;
  final String truckType;
  final String pickupLocation;
  final String destination;
  final DateTime schedule;
  final double distanceKm;
  final double pickupLat;
  final double pickupLng;
  final double destinationLat;
  final double destinationLng;

  const PaymentScreen({
    super.key,
    required this.userId,
    required this.price,
    required this.truckType,
    required this.pickupLocation,
    required this.destination,
    required this.schedule,
    required this.distanceKm,
    required this.pickupLat,
    required this.pickupLng,
    required this.destinationLat,
    required this.destinationLng,
  });

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  bool isProcessing = false;

  Future<void> mockPayment() async {
    setState(() => isProcessing = true);

    try {
      debugPrint('💳 Starting payment process...');

      // ✅ STEP 1: CREATE BOOKING WITH VALIDATION
      debugPrint('📋 Creating booking with BookingService...');
      final bookingId = await BookingService.createBooking(
        userId: widget.userId,
        truckType: widget.truckType,
        pickupLocation: widget.pickupLocation,
        destination: widget.destination,
        schedule: widget.schedule,
        distanceKm: widget.distanceKm,
        price: widget.price,
        pickupLat: widget.pickupLat,
        pickupLng: widget.pickupLng,
        destinationLat: widget.destinationLat,
        destinationLng: widget.destinationLng,
      );
      debugPrint('✅ Booking created: $bookingId');

      // ✅ STEP 2: SIMULATE PAYMENT PROCESSING
      debugPrint('💸 Processing payment...');
      await Future.delayed(const Duration(seconds: 2));
      debugPrint('✅ Payment successful');

      // ✅ STEP 3: UPDATE BOOKING STATUS
      await BookingService.updateBookingStatus(bookingId, 'payment_confirmed');
      debugPrint('✅ Booking status updated to payment_confirmed');

      // ✅ STEP 4: FIND AND ASSIGN NEAREST TRUCK
      debugPrint('🚚 Searching for nearest truck...');
      final truckId = await TruckService.findNearestTruck(
        truckType: widget.truckType,
        pickupLat: widget.pickupLat,
        pickupLng: widget.pickupLng,
        maxDistanceKm: 20, // Search within 20km
      );

      if (truckId != null) {
        debugPrint('🚚 Found truck: $truckId');
        final assigned = await TruckService.assignTruckToBooking(
          bookingId: bookingId,
          truckId: truckId,
          pickupLat: widget.pickupLat,
          pickupLng: widget.pickupLng,
          destinationLat: widget.destinationLat,
          destinationLng: widget.destinationLng,
        );

        if (assigned) {
          await BookingService.assignTruckToBooking(bookingId, truckId);
          debugPrint('✅ Truck assigned to booking');
        }
      } else {
        debugPrint('⚠️ No trucks available, booking queued');
        await BookingService.updateBookingStatus(
          bookingId,
          'waiting_for_truck',
        );
      }

      setState(() => isProcessing = false);

      if (!mounted) return;

      // 🚀 GO TO SUCCESS SCREEN
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => PaymentSuccessScreen(
            price: widget.price,
            truckType: widget.truckType,
          ),
        ),
      );
    } catch (e) {
      setState(() => isProcessing = false);

      debugPrint('❌ Payment Error: $e');

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),

      appBar: AppBar(
        title: const Text("Payment"),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        centerTitle: true,
      ),

      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // 📦 SUMMARY CARD
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Shipment Summary",
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),

                  const SizedBox(height: 15),

                  _row("Truck Type", widget.truckType),
                  _row("Pickup", widget.pickupLocation),
                  _row("Destination", widget.destination),
                  _row("Distance", "${widget.distanceKm} km"),

                  const Divider(height: 25),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        "Total Payment",
                        style: TextStyle(fontSize: 16),
                      ),
                      Text(
                        "₱${widget.price.toStringAsFixed(2)}",
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.green,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const Spacer(),

            // 💳 PAYMENT BUTTON
            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.black,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: isProcessing ? null : mockPayment,
                child: isProcessing
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text(
                        "Pay Now",
                        style: TextStyle(color: Colors.white),
                      ),
              ),
            ),

            const SizedBox(height: 10),

            const Text(
              "Secure payment system ready for GCash / Stripe integration",
              style: TextStyle(color: Colors.grey, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(String title, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: const TextStyle(color: Colors.grey)),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
