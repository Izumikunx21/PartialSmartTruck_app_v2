import 'package:fleetlink_app/screens/main_screen.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/user_role_service.dart';
import 'driver_dashboard.dart';
import 'driver_approval_pending_screen.dart';

/// 🏠 Automatically routes user to correct home screen based on role + driverStatus
class HomeRouter extends StatefulWidget {
  const HomeRouter({super.key});

  @override
  State<HomeRouter> createState() => _HomeRouterState();
}

class _HomeRouterState extends State<HomeRouter> {
  late Future<Map<String, String?>> _userStatusFuture;

  @override
  void initState() {
    super.initState();
    _userStatusFuture = _getUserStatus();
  }

  /// 🔍 Get both role and driverStatus
  Future<Map<String, String?>> _getUserStatus() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return {'role': null, 'driverStatus': null};

    debugPrint('=== HOME ROUTER DEBUG ===');
    debugPrint('UID: ${user.uid}');

    final role = await UserRoleService.getUserRole(user.uid);
    debugPrint('Role: $role');

    final driverStatus = role == 'driver'
        ? await UserRoleService.getDriverStatus(user.uid)
        : 'none';

    debugPrint('DriverStatus: $driverStatus');
    debugPrint('=== END HOME ROUTER DEBUG ===');

    return {'role': role, 'driverStatus': driverStatus};
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, String?>>(
      future: _userStatusFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasError) {
          return Scaffold(
            body: Center(child: Text('Error: ${snapshot.error}')),
          );
        }

        final role = snapshot.data?['role'];
        final driverStatus = snapshot.data?['driverStatus'];

        debugPrint('=== ROUTE DECISION ===');
        debugPrint('Role: $role, DriverStatus: $driverStatus');

        // 👤 CUSTOMER (instant access)
        if (role == 'customer') {
          debugPrint('ROUTING: Customer Home');
          debugPrint('=== END ROUTE DECISION ===');
          return const MainScreen();
        }

        // 🚚 DRIVER (with approval check)
        if (role == 'driver') {
          if (driverStatus == 'approved') {
            debugPrint('ROUTING: Driver Dashboard (APPROVED)');
            debugPrint('=== END ROUTE DECISION ===');
            return const DriverDashboard();
          } else if (driverStatus == 'pending') {
            debugPrint('ROUTING: Driver Approval Pending (PENDING)');
            debugPrint('=== END ROUTE DECISION ===');
            return const DriverApprovalPendingScreen();
          } else if (driverStatus == 'rejected') {
            debugPrint('ROUTING: Driver Approval Pending (REJECTED)');
            debugPrint('=== END ROUTE DECISION ===');
            return DriverApprovalPendingScreen(
              rejectionReason:
                  'Your driver application was rejected. Please try again.',
            );
          }
        }

        // ❌ UNKNOWN ROLE
        return Scaffold(
          body: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text('Unknown role'),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () {
                    FirebaseAuth.instance.signOut();
                  },
                  child: const Text('Logout'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
