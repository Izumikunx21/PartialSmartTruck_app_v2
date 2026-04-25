import 'package:flutter/material.dart';
import '../services/user_role_service.dart';
import 'home_router.dart';

class RoleSelectionScreen extends StatefulWidget {
  final String uid;
  final String email;
  final String name;

  const RoleSelectionScreen({
    super.key,
    required this.uid,
    required this.email,
    required this.name,
  });

  @override
  State<RoleSelectionScreen> createState() => _RoleSelectionScreenState();
}

class _RoleSelectionScreenState extends State<RoleSelectionScreen> {
  bool isProcessing = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // 🎯 HEADER
                const Icon(Icons.person_outline, size: 80, color: Colors.blue),
                const SizedBox(height: 24),
                const Text(
                  'Welcome to FleetLink!',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text(
                  'Hi ${widget.name}, what would you like to do?',
                  style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 48),

                // 🚚 DRIVER OPTION
                GestureDetector(
                  onTap: isProcessing ? null : () => _selectRole('driver'),
                  child: Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.blue, width: 2),
                      borderRadius: BorderRadius.circular(12),
                      color: Colors.blue.withOpacity(0.05),
                    ),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.local_shipping,
                          size: 64,
                          color: Colors.blue,
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          '🚚 I\'m a Driver',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Receive delivery orders\nTrack routes & earn',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // 👤 CUSTOMER OPTION
                GestureDetector(
                  onTap: isProcessing ? null : () => _selectRole('customer'),
                  child: Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.green, width: 2),
                      borderRadius: BorderRadius.circular(12),
                      color: Colors.green.withOpacity(0.05),
                    ),
                    child: Column(
                      children: [
                        const Icon(Icons.person, size: 64, color: Colors.green),
                        const SizedBox(height: 16),
                        const Text(
                          '👤 I\'m a Customer',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Book trucks for delivery\nTrack your shipments',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 48),

                // ℹ️ INFO TEXT
                Text(
                  'You can change your role anytime in settings',
                  style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// 📝 Select role and save to Firestore
  Future<void> _selectRole(String role) async {
    setState(() => isProcessing = true);

    try {
      debugPrint('👤 Selecting role: $role');

      // Save role to Firestore
      await UserRoleService.createUserWithRole(
        uid: widget.uid,
        email: widget.email,
        name: widget.name,
        role: role,
      );

      debugPrint('✅ Role saved: $role');

      if (!mounted) return;

      // Navigate to HomeRouter (which auto-routes to correct dashboard)
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const HomeRouter()),
      );
    } catch (e) {
      debugPrint('❌ Error selecting role: $e');

      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
      }

      setState(() => isProcessing = false);
    }
  }
}
