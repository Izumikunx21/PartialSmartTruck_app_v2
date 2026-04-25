import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

/// 👤 User role management service
class UserRoleService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  /// 🔍 Get user role from Firestore
  static Future<String?> getUserRole(String uid) async {
    try {
      debugPrint('[UserRoleService] Fetching role for UID: $uid');
      final doc = await _firestore.collection('users').doc(uid).get();

      if (!doc.exists) {
        debugPrint('[UserRoleService] User document NOT FOUND for $uid');
        return null;
      }

      final data = doc.data();
      debugPrint('[UserRoleService] User document data: $data');

      final role = data?['role'] as String?;
      debugPrint('[UserRoleService] Role found: $role');
      return role;
    } catch (e) {
      debugPrint('[UserRoleService] ERROR getting user role: $e');
      return null;
    }
  }

  /// ✅ Create user with role during signup
  static Future<void> createUserWithRole({
    required String uid,
    required String email,
    required String name,
    required String role, // "driver" or "customer"
  }) async {
    try {
      await _firestore.collection('users').doc(uid).set({
        'uid': uid,
        'email': email,
        'name': name,
        'role': role, // "driver" or "customer"
        'driverStatus':
            'none', // none | pending | approved | rejected (Fleet Standard)
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      debugPrint('✅ User created with role: $role (driverStatus: none)');
    } catch (e) {
      debugPrint('❌ Error creating user: $e');
      rethrow;
    }
  }

  /// 🔄 Update user role
  static Future<void> updateUserRole({
    required String uid,
    required String newRole,
  }) async {
    try {
      await _firestore.collection('users').doc(uid).update({
        'role': newRole,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      debugPrint('✅ User role updated to: $newRole');
    } catch (e) {
      debugPrint('❌ Error updating user role: $e');
      rethrow;
    }
  }

  /// 🧑‍💼 Get current user role
  static Future<String?> getCurrentUserRole() async {
    final user = _auth.currentUser;
    if (user == null) {
      return null;
    }
    return getUserRole(user.uid);
  }

  /// 📊 Check if user is driver
  static Future<bool> isDriver() async {
    final role = await getCurrentUserRole();
    return role == 'driver';
  }

  /// 📊 Check if user is customer
  static Future<bool> isCustomer() async {
    final role = await getCurrentUserRole();
    return role == 'customer';
  }

  /// 🚚 Get driver status (none | pending | approved | rejected)
  static Future<String?> getDriverStatus(String uid) async {
    try {
      debugPrint('[UserRoleService] Fetching driver status for UID: $uid');
      final doc = await _firestore.collection('users').doc(uid).get();
      if (!doc.exists) {
        debugPrint(
          '[UserRoleService] User document NOT FOUND for driver status',
        );
        return null;
      }

      final status = doc.data()?['driverStatus'] as String? ?? 'none';
      debugPrint('[UserRoleService] Driver status: $status');
      return status;
    } catch (e) {
      debugPrint('[UserRoleService] ERROR getting driver status: $e');
      return null;
    }
  }

  /// 🚚 Get current user driver status
  static Future<String?> getCurrentUserDriverStatus() async {
    final user = _auth.currentUser;
    if (user == null) return null;
    return getDriverStatus(user.uid);
  }

  /// 📝 Submit driver application (pending approval)
  static Future<void> applyAsDriver({
    required String uid,
    required String licenseUrl,
    required String vehicleType,
    required String vehicleRegistration,
    required String phone,
  }) async {
    try {
      // Create application document
      await _firestore.collection('driver_applications').doc(uid).set({
        'uid': uid,
        'licenseUrl': licenseUrl,
        'vehicleType': vehicleType,
        'vehicleRegistration': vehicleRegistration,
        'phone': phone,
        'status': 'pending', // pending | approved | rejected
        'createdAt': FieldValue.serverTimestamp(),
        'reviewedAt': null,
      });

      // Update user driverStatus to 'pending'
      await _firestore.collection('users').doc(uid).update({
        'driverStatus': 'pending',
        'updatedAt': FieldValue.serverTimestamp(),
      });

      debugPrint('✅ Driver application submitted (status: pending)');
    } catch (e) {
      debugPrint('❌ Error submitting driver application: $e');
      rethrow;
    }
  }

  /// ✅ Check if driver is approved (for admin use)
  static Future<bool> isApprovedDriver() async {
    final user = _auth.currentUser;
    if (user == null) return false;

    try {
      final doc = await _firestore.collection('users').doc(user.uid).get();
      if (!doc.exists) return false;

      final status = doc.data()?['driverStatus'] as String? ?? 'none';
      return status == 'approved';
    } catch (e) {
      debugPrint('❌ Error checking driver approval: $e');
      return false;
    }
  }
}
