import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'dart:developer' as developer;

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // 🔐 EMAIL LOGIN
  Future<User?> login(String email, String password) async {
    try {
      final result = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      return result.user;
    } catch (e) {
      developer.log("Login error: $e");
      return null;
    }
  }

  // 🔐 EMAIL REGISTER + SAVE TO FIRESTORE
  Future<User?> register(
    String email,
    String password,
    String name,
    String phone,
    String address,
  ) async {
    print(
      "🔐 REGISTER METHOD CALLED - Email: $email, Name: $name, Phone: $phone",
    );
    try {
      print("1️⃣ Creating user in Firebase Auth...");
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      print("✅ Firebase Auth user created!");

      final user = credential.user;
      print("2️⃣ User object: $user, UID: ${user?.uid}");

      if (user != null) {
        try {
          print("3️⃣ Preparing Firestore data...");
          final userData = {
            'uid': user.uid,
            'fullName': name,
            'email': email,
            'phone': phone,
            'address': address,
            'role': 'customer',
            'provider': 'password',
            'profileImage': '',
            'createdAt': Timestamp.now(),
          };
          print("4️⃣ Data ready: $userData");
          print(
            "5️⃣ Writing to Firestore collection 'users' with doc ID: ${user.uid}",
          );

          await _firestore.collection('users').doc(user.uid).set(userData);

          print("✅ SUCCESS: User saved to Firestore!");
          developer.log("✅ User saved to Firestore: ${user.uid}");

          // Sign out so user must login again
          print("6️⃣ Signing out user for manual login...");
          await _auth.signOut();
          print("✅ User signed out - ready for login!");
        } catch (firestoreError) {
          print("❌ FIRESTORE WRITE FAILED!");
          print("Error type: ${firestoreError.runtimeType}");
          print("Error message: $firestoreError");
          developer.log("❌ Firestore Error: $firestoreError");
          rethrow; // Re-throw to see full stack trace
        }
      } else {
        print("❌ User is null after auth creation!");
      }

      return user;
    } catch (e) {
      print("❌ REGISTER ERROR: $e");
      print("Error type: ${e.runtimeType}");
      developer.log("REGISTER ERROR: $e");
      return null;
    }
  }

  Future<User?> signInWithGoogle() async {
    try {
      print("🔐 GOOGLE SIGN-IN: Starting...");

      final googleUser = await GoogleSignIn().signIn();
      print("1️⃣ Google Sign-In result: $googleUser");

      if (googleUser == null) {
        print("❌ Google Sign-In cancelled by user");
        return null;
      }

      print("2️⃣ Getting Google auth tokens...");
      final googleAuth = await googleUser.authentication;
      print("3️⃣ Access token: ${googleAuth.accessToken}");
      print("4️⃣ ID token: ${googleAuth.idToken}");

      print("5️⃣ Creating Firebase credential...");
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      print("6️⃣ Signing in to Firebase with Google credential...");
      final userCredential = await _auth.signInWithCredential(credential);
      print("✅ Firebase sign-in successful!");

      final user = userCredential.user;
      print("7️⃣ User: $user, UID: ${user?.uid}");

      if (user != null) {
        try {
          print("8️⃣ Checking if user exists in Firestore...");
          final docRef = _firestore.collection('users').doc(user.uid);
          final doc = await docRef.get();

          if (!doc.exists) {
            print("9️⃣ Creating new Google user in Firestore...");
            await docRef.set({
              'uid': user.uid,
              'fullName': user.displayName ?? '',
              'email': user.email ?? '',
              'phone': '',
              'address': '',
              'profileImage': user.photoURL ?? '',
              'role': 'customer',
              'provider': 'google',
              'createdAt': Timestamp.now(),
            });
            print("✅ Google user saved to Firestore!");
            developer.log("✅ Google user saved to Firestore: ${user.uid}");
          } else {
            print("ℹ️ Google user already exists in Firestore");
            developer.log("ℹ️ Google user already exists: ${user.uid}");
          }
        } catch (firestoreError) {
          print("❌ Firestore Error: $firestoreError");
          developer.log("❌ Firestore Error (Google): $firestoreError");
        }
      }

      return user;
    } catch (e) {
      print("❌ GOOGLE LOGIN ERROR: $e");
      print("Error type: ${e.runtimeType}");
      developer.log("GOOGLE LOGIN ERROR: $e");
      return null;
    }
  }

  // 🔵 GOOGLE USER SAVE (call after Google login)
  Future<void> saveGoogleUser(User user) async {
    final docRef = _firestore.collection('users').doc(user.uid);

    final doc = await docRef.get();

    if (!doc.exists) {
      await docRef.set({
        'uid': user.uid,
        'fullName': user.displayName ?? '',
        'email': user.email ?? '',
        'phone': '',
        'address': '',
        'profileImage': user.photoURL ?? '',
        'role': 'customer',
        'provider': 'google',
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
  }

  // 🔴 LOGOUT
  Future<void> logout() async {
    try {
      print("🔐 Logging out...");
      await _auth.signOut();
      await GoogleSignIn().signOut();
      print("✅ Successfully logged out!");
    } catch (e) {
      print("❌ Logout error: $e");
      developer.log("Logout error: $e");
    }
  }
}
