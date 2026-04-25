import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/user_role_service.dart';

/// 📝 Driver application screen (customers apply to become drivers)
class DriverApplicationScreen extends StatefulWidget {
  const DriverApplicationScreen({super.key});

  @override
  State<DriverApplicationScreen> createState() =>
      _DriverApplicationScreenState();
}

class _DriverApplicationScreenState extends State<DriverApplicationScreen> {
  final licenseUrlController = TextEditingController();
  final vehicleTypeController = TextEditingController();
  final vehicleRegistrationController = TextEditingController();
  final phoneController = TextEditingController();

  bool isLoading = false;
  bool licenseError = false;
  bool vehicleTypeError = false;
  bool vehicleRegistrationError = false;
  bool phoneError = false;

  void _submitApplication() async {
    setState(() {
      licenseError = licenseUrlController.text.trim().isEmpty;
      vehicleTypeError = vehicleTypeController.text.trim().isEmpty;
      vehicleRegistrationError = vehicleRegistrationController.text
          .trim()
          .isEmpty;
      phoneError = phoneController.text.trim().isEmpty;
    });

    if (licenseError ||
        vehicleTypeError ||
        vehicleRegistrationError ||
        phoneError) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Please fill all fields')));
      return;
    }

    setState(() => isLoading = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception('User not authenticated');

      // 📝 Submit driver application
      await UserRoleService.applyAsDriver(
        uid: user.uid,
        licenseUrl: licenseUrlController.text.trim(),
        vehicleType: vehicleTypeController.text.trim(),
        vehicleRegistration: vehicleRegistrationController.text.trim(),
        phone: phoneController.text.trim(),
      );

      if (!mounted) return;

      setState(() => isLoading = false);

      // ✅ Show success and navigate
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✅ Application submitted! Admin will review shortly.'),
        ),
      );

      // Delay to show snackbar
      await Future.delayed(const Duration(seconds: 2));

      if (!mounted) return;
      Navigator.of(context).pop();
    } catch (e) {
      setState(() => isLoading = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('❌ Error: ${e.toString()}')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Apply as Driver',
          style: TextStyle(color: Colors.black),
        ),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 🎯 HEADER
              const Text(
                '🚚 Become a FleetLink Driver',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                'Submit your application for admin review',
                style: TextStyle(fontSize: 14, color: Colors.grey[600]),
              ),

              const SizedBox(height: 32),

              // 📋 FORM SECTION
              const Text(
                '📋 Application Details',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),

              const SizedBox(height: 20),

              // 🪪 LICENSE URL
              _buildField(
                controller: licenseUrlController,
                label: 'License URL',
                icon: Icons.credit_card,
                hint: 'https://example.com/license.jpg',
                error: licenseError ? 'License URL is required' : null,
                info: '📸 Paste your driver license image URL',
              ),

              const SizedBox(height: 20),

              // 🚗 VEHICLE TYPE
              _buildField(
                controller: vehicleTypeController,
                label: 'Vehicle Type',
                icon: Icons.local_shipping,
                hint: 'e.g., Truck, Van, Car',
                error: vehicleTypeError ? 'Vehicle type is required' : null,
                info: '🚙 What type of vehicle do you drive?',
              ),

              const SizedBox(height: 20),

              // 📝 VEHICLE REGISTRATION
              _buildField(
                controller: vehicleRegistrationController,
                label: 'Vehicle Registration Number',
                icon: Icons.note_alt,
                hint: 'e.g., ABC-1234',
                error: vehicleRegistrationError
                    ? 'Vehicle registration is required'
                    : null,
                info: '📋 Your vehicle registration/plate number',
              ),

              const SizedBox(height: 20),

              // ☎️ PHONE
              _buildField(
                controller: phoneController,
                label: 'Phone Number',
                icon: Icons.phone,
                hint: 'e.g., +1 (555) 123-4567',
                error: phoneError ? 'Phone is required' : null,
                info: '📞 We\'ll use this to contact you',
              ),

              const SizedBox(height: 32),

              // ℹ️ INFO BOX
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.blue.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.blue.withOpacity(0.3)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.info_outline, color: Colors.blue),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'ℹ️ What Happens Next?',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Colors.blue,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '✓ Our admin team will review your application\n✓ You\'ll receive an email within 24-48 hours\n✓ Once approved, you can start accepting orders',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.blue[700],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 32),

              // 🔘 SUBMIT BUTTON
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: isLoading ? null : _submitApplication,
                  child: isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Text(
                          'Submit Application',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                ),
              ),

              const SizedBox(height: 16),

              // ❌ CANCEL BUTTON
              SizedBox(
                width: double.infinity,
                height: 52,
                child: OutlinedButton(
                  onPressed: isLoading ? null : () => Navigator.pop(context),
                  child: const Text('Cancel', style: TextStyle(fontSize: 16)),
                ),
              ),

              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  /// 🔧 Build text field with error support
  Widget _buildField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required String hint,
    String? error,
    String? info,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (info != null) ...[
          Text(info, style: TextStyle(fontSize: 12, color: Colors.grey[600])),
          const SizedBox(height: 8),
        ],
        TextField(
          controller: controller,
          decoration: InputDecoration(
            labelText: label,
            hintText: hint,
            prefixIcon: Icon(icon),
            errorText: error,
            filled: true,
            fillColor: Colors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.red),
            ),
          ),
        ),
      ],
    );
  }

  @override
  void dispose() {
    licenseUrlController.dispose();
    vehicleTypeController.dispose();
    vehicleRegistrationController.dispose();
    phoneController.dispose();
    super.dispose();
  }
}
