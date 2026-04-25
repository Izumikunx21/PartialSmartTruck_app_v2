import 'package:cloud_firestore/cloud_firestore.dart';

class BookingModel {
  final String id;
  final String userId;

  final String pickupLocation;
  final double pickupLat;
  final double pickupLng;

  final String destination;
  final double destinationLat;
  final double destinationLng;

  final String truckType;

  final double distanceKm;
  final double price;

  final DateTime schedule;

  final String status;

  BookingModel({
    required this.id,
    required this.userId,
    required this.pickupLocation,
    required this.pickupLat,
    required this.pickupLng,
    required this.destination,
    required this.destinationLat,
    required this.destinationLng,
    required this.truckType,
    required this.distanceKm,
    required this.price,
    required this.schedule,
    required this.status,
  });

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,

      'pickupLocation': pickupLocation,
      'pickupLat': pickupLat,
      'pickupLng': pickupLng,

      'destination': destination,
      'destinationLat': destinationLat,
      'destinationLng': destinationLng,

      'truckType': truckType,
      'distanceKm': distanceKm,
      'price': price,

      'schedule': Timestamp.fromDate(schedule),

      'status': status,
      'createdAt': Timestamp.now(),
    };
  }

  factory BookingModel.fromMap(String id, Map<String, dynamic> map) {
    return BookingModel(
      id: id,
      userId: map['userId'] ?? '',

      pickupLocation: map['pickupLocation'] ?? '',
      pickupLat: (map['pickupLat'] ?? 0).toDouble(),
      pickupLng: (map['pickupLng'] ?? 0).toDouble(),

      destination: map['destination'] ?? '',
      destinationLat: (map['destinationLat'] ?? 0).toDouble(),
      destinationLng: (map['destinationLng'] ?? 0).toDouble(),

      truckType: map['truckType'] ?? '',
      distanceKm: (map['distanceKm'] ?? 0).toDouble(),
      price: (map['price'] ?? 0).toDouble(),

      schedule: (map['schedule'] as Timestamp).toDate(),

      status: map['status'] ?? 'pending',
    );
  }
}
