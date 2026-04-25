import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../services/user_role_service.dart';
import 'home_router.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final fullNameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();
  final phoneController = TextEditingController();
  final addressController = TextEditingController();

  bool isLoading = false;
  bool passwordVisible = false;
  bool confirmPasswordVisible = false;

  bool fullNameError = false;
  bool emailError = false;
  bool passwordError = false;
  bool confirmPasswordError = false;
  bool phoneError = false;
  bool addressError = false;

  void registerUser() async {
    setState(() {
      fullNameError = fullNameController.text.trim().isEmpty;
      emailError = emailController.text.trim().isEmpty;
      passwordError = passwordController.text.trim().isEmpty;
      confirmPasswordError = confirmPasswordController.text.trim().isEmpty;
      phoneError = phoneController.text.trim().isEmpty;
      addressError = addressController.text.trim().isEmpty;
    });

    if (fullNameError ||
        emailError ||
        passwordError ||
        confirmPasswordError ||
        phoneError ||
        addressError) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please complete all fields")),
      );
      return;
    }

    final emailRegex = RegExp(
      r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
    );

    if (!emailRegex.hasMatch(emailController.text.trim())) {
      setState(() => emailError = true);
      return;
    }

    if (passwordController.text != confirmPasswordController.text) {
      setState(() => confirmPasswordError = true);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Passwords do not match")));
      return;
    }

    setState(() => isLoading = true);

    final user = await AuthService().register(
      emailController.text.trim(),
      passwordController.text.trim(),
      fullNameController.text.trim(),
      phoneController.text.trim(),
      addressController.text.trim(),
    );

    if (!mounted) return;

    setState(() => isLoading = false);

    if (user != null) {
      // 🟢 New user registered - auto-assign CUSTOMER role (Fleet Standard)
      debugPrint('📍 New user registered - auto-assigning CUSTOMER role');
      await UserRoleService.createUserWithRole(
        uid: user.uid,
        email: user.email ?? emailController.text.trim(),
        name: fullNameController.text.trim(),
        role: 'customer',
      );

      if (!mounted) return;

      // ✅ Route to home
      debugPrint('✅ User created as customer - routing to HomeRouter');
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const HomeRouter()),
      );
    } else {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Registration failed")));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),

      appBar: AppBar(
        title: const Text("Create Account"),
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        elevation: 0,
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // HEADER
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.black,
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.person_add, color: Colors.white, size: 30),
                  SizedBox(height: 10),
                  Text(
                    "Join Fleet Manager",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    "Create your account to manage shipments",
                    style: TextStyle(color: Colors.white70),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            const Text(
              "Personal Information",
              style: TextStyle(fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 10),

            _field(
              controller: fullNameController,
              label: "Full Name",
              icon: Icons.person_outline,
              error: fullNameError ? "Full name is required" : null,
            ),

            const SizedBox(height: 12),

            _field(
              controller: emailController,
              label: "Email",
              icon: Icons.email_outlined,
              error: emailError ? "Email is required" : null,
            ),

            const SizedBox(height: 12),

            _field(
              controller: phoneController,
              label: "Phone Number",
              icon: Icons.phone_outlined,
              error: phoneError ? "Phone number is required" : null,
            ),

            const SizedBox(height: 12),

            _field(
              controller: addressController,
              label: "Address",
              icon: Icons.location_on_outlined,
              error: addressError ? "Address is required" : null,
              maxLines: 2,
            ),

            const SizedBox(height: 20),

            const Text(
              "Security",
              style: TextStyle(fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 10),

            _field(
              controller: passwordController,
              label: "Password",
              icon: Icons.lock_outline,
              obscure: !passwordVisible,
              error: passwordError ? "Password is required" : null,
              suffix: IconButton(
                icon: Icon(
                  passwordVisible ? Icons.visibility : Icons.visibility_off,
                ),
                onPressed: () {
                  setState(() => passwordVisible = !passwordVisible);
                },
              ),
            ),

            const SizedBox(height: 12),

            _field(
              controller: confirmPasswordController,
              label: "Confirm Password",
              icon: Icons.lock_outline,
              obscure: !confirmPasswordVisible,
              error: confirmPasswordError ? "Passwords do not match" : null,
              suffix: IconButton(
                icon: Icon(
                  confirmPasswordVisible
                      ? Icons.visibility
                      : Icons.visibility_off,
                ),
                onPressed: () {
                  setState(
                    () => confirmPasswordVisible = !confirmPasswordVisible,
                  );
                },
              ),
            ),

            const SizedBox(height: 25),

            // REGISTER BUTTON
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.black,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: isLoading ? null : registerUser,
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
                        "Create Account",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
              ),
            ),

            const SizedBox(height: 15),

            Center(
              child: TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Already have an account? Login"),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // INPUT FIELD (shared system style)
  Widget _field({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    String? error,
    bool obscure = false,
    Widget? suffix,
    int maxLines = 1,
  }) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        suffixIcon: suffix,
        errorText: error,
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}
