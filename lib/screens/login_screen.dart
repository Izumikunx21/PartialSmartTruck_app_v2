import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../services/user_role_service.dart';
import 'register_screen.dart';
import 'home_router.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  bool isLoading = false;
  bool emailError = false;
  bool passwordError = false;
  bool passwordVisible = false;

  void loginUser() async {
    setState(() {
      emailError = emailController.text.trim().isEmpty;
      passwordError = passwordController.text.trim().isEmpty;
    });

    if (emailError || passwordError) return;

    setState(() => isLoading = true);

    final user = await AuthService().login(
      emailController.text.trim(),
      passwordController.text.trim(),
    );

    if (!mounted) return;

    setState(() => isLoading = false);

    if (user != null) {
      // 👤 Check user role
      debugPrint('=== LOGIN DEBUG ===');
      debugPrint('Email: ${user.email}');
      debugPrint('UID: ${user.uid}');
      debugPrint('Checking user role...');

      String? role = await UserRoleService.getUserRole(user.uid);
      debugPrint('Role from Firestore: $role');

      if (!mounted) return;

      if (role == null) {
        // ⚠️ Double-check: sometimes Firestore read takes a moment
        debugPrint('⏳ Waiting 500ms for Firestore sync...');
        await Future.delayed(const Duration(milliseconds: 500));

        role = await UserRoleService.getUserRole(user.uid);
        debugPrint('Role on retry: $role');

        if (role == null) {
          // 🟢 Truly new user - auto-assign CUSTOMER role (Fleet Standard)
          debugPrint('📍 Confirmed new user - auto-assigning CUSTOMER role');
          await UserRoleService.createUserWithRole(
            uid: user.uid,
            email: user.email ?? '',
            name: user.displayName ?? 'User',
            role: 'customer',
          );
          debugPrint('✅ Customer role assigned');
        } else {
          debugPrint('✅ User found on retry - using role: $role');
        }
      } else {
        debugPrint('✅ Existing user with role: $role');
      }

      // ✅ Route to home based on role
      debugPrint('User authenticated - routing to HomeRouter');
      debugPrint('=== END LOGIN DEBUG ===');
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const HomeRouter()),
      );
    } else {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Invalid credentials")));
    }
  }

  Future<void> googleLogin() async {
    setState(() => isLoading = true);

    final user = await AuthService().signInWithGoogle();

    if (!mounted) return;

    setState(() => isLoading = false);

    if (user != null) {
      // Check user role
      debugPrint('=== GOOGLE LOGIN DEBUG ===');
      debugPrint('Email: ${user.email}');
      debugPrint('UID: ${user.uid}');
      debugPrint('Checking user role for Google login...');
      String? role = await UserRoleService.getUserRole(user.uid);
      debugPrint('Role from Firestore: $role');

      if (!mounted) return;

      if (role == null) {
        // ⚠️ Double-check: sometimes Firestore read takes a moment
        debugPrint('⏳ Waiting 500ms for Firestore sync...');
        await Future.delayed(const Duration(milliseconds: 500));

        role = await UserRoleService.getUserRole(user.uid);
        debugPrint('Role on retry: $role');

        if (role == null) {
          // First time Google user - auto-assign CUSTOMER role
          debugPrint(
            '📍 Confirmed new Google user - auto-assigning CUSTOMER role',
          );
          await UserRoleService.createUserWithRole(
            uid: user.uid,
            email: user.email ?? '',
            name: user.displayName ?? 'User',
            role: 'customer',
          );
          debugPrint('✅ Customer role assigned');
        } else {
          debugPrint('✅ Google user found on retry - using role: $role');
        }
      } else {
        debugPrint('✅ Existing Google user with role: $role');
      }

      // Route to home based on role
      debugPrint('Google user authenticated - routing to HomeRouter');
      debugPrint('=== END GOOGLE LOGIN DEBUG ===');
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const HomeRouter()),
      );
    } else {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Google Sign-In failed")));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // 🔥 HERO HEADER
            Container(
              width: double.infinity,
              padding: const EdgeInsets.only(
                top: 80,
                bottom: 40,
                left: 20,
                right: 20,
              ),
              decoration: const BoxDecoration(
                color: Colors.black,
                borderRadius: BorderRadius.only(
                  bottomLeft: Radius.circular(30),
                  bottomRight: Radius.circular(30),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Icon(Icons.local_shipping, color: Colors.white, size: 40),
                  SizedBox(height: 15),
                  Text(
                    "Fleet Manager",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 6),
                  Text(
                    "Log in to manage your shipments",
                    style: TextStyle(color: Colors.white70),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 30),

            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  // EMAIL
                  _field(
                    controller: emailController,
                    label: "Email",
                    icon: Icons.email_outlined,
                    error: emailError ? "Email is required" : null,
                  ),

                  const SizedBox(height: 15),

                  // PASSWORD
                  _field(
                    controller: passwordController,
                    label: "Password",
                    icon: Icons.lock_outline,
                    obscure: !passwordVisible,
                    error: passwordError ? "Password is required" : null,
                    suffix: IconButton(
                      icon: Icon(
                        passwordVisible
                            ? Icons.visibility
                            : Icons.visibility_off,
                      ),
                      onPressed: () {
                        setState(() {
                          passwordVisible = !passwordVisible;
                        });
                      },
                    ),
                  ),

                  const SizedBox(height: 25),

                  // LOGIN BUTTON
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
                      onPressed: isLoading ? null : loginUser,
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
                              "Login",
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                    ),
                  ),

                  const SizedBox(height: 15),

                  const Text("OR", style: TextStyle(color: Colors.grey)),

                  const SizedBox(height: 15),

                  // GOOGLE BUTTON
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: OutlinedButton.icon(
                      onPressed: isLoading ? null : googleLogin,
                      icon: const Icon(Icons.g_mobiledata, color: Colors.red),
                      label: const Text("Continue with Google"),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // REGISTER
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text("New here? "),
                      GestureDetector(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const RegisterScreen(),
                            ),
                          );
                        },
                        child: const Text(
                          "Create account",
                          style: TextStyle(
                            color: Colors.blue,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // INPUT FIELD (consistent design system)
  Widget _field({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    String? error,
    bool obscure = false,
    Widget? suffix,
  }) {
    return TextField(
      controller: controller,
      obscureText: obscure,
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
