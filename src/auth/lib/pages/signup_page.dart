import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'login_page.dart';

class SignUpPage extends StatefulWidget {
  const SignUpPage({super.key});

  @override
  State<SignUpPage> createState() => _SignUpPageState();
}

class _SignUpPageState extends State<SignUpPage> {
  final _formKey = GlobalKey<FormState>();

  // Controllers
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  bool _isLoading = false;
  bool _obscurePassword = true;

  final _auth = FirebaseAuth.instance;
  final _db = FirebaseFirestore.instance; // <--- CRITICAL: Access to Database

  // Design colors
  final _red = const Color(0xFFE53935);
  final _green = const Color(0xFF4CAF50);
  final _hint = Colors.grey.shade400;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _signUp() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    try {
      // 1. Create Auth User (Email/Password)
      final cred = await _auth.createUserWithEmailAndPassword(
        email: _emailCtrl.text.trim(),
        password: _passCtrl.text.trim(),
      );

      // 2. Update Display Name and SAVE TO DATABASE
      if (cred.user != null) {
        await cred.user!.updateDisplayName(_nameCtrl.text.trim());

        // --- THIS IS THE MISSING PART THAT FIXES YOUR DASHBOARD ---
        await _db.collection('users').doc(cred.user!.uid).set({
          'uid': cred.user!.uid,
          'name': _nameCtrl.text.trim(),
          'email': _emailCtrl.text.trim(),
          'role': 'user',
          'createdAt': FieldValue.serverTimestamp(),
          'orders': 0,
          'spent': 0.00,
          'active': true,
        });
        // ---------------------------------------------------------

        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Account created successfully!')),
        );

        // Navigate to Login
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const LoginPage()),
        );
      }
    } on FirebaseAuthException catch (e) {
      final msg = e.message ?? 'Sign up failed';
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Image.asset('assets/images/izygologo.jpeg', height: 80),
                const SizedBox(height: 20),
                const Text(
                  'Welcome to IzyGo',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Your Smart Minimart Companion',
                  style: TextStyle(fontSize: 16, color: Colors.grey),
                ),
                const SizedBox(height: 30),

                // Card
                Card(
                  elevation: 5,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        children: [
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Text('Register as', style: TextStyle(color: Colors.grey.shade600)),
                          ),
                          const SizedBox(height: 12),

                          // Role Chip (Visual only)
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            decoration: BoxDecoration(
                              border: Border.all(color: _green),
                              borderRadius: BorderRadius.circular(12),
                              color: _green.withOpacity(0.05),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.person_outline, color: _green, size: 20),
                                const SizedBox(width: 8),
                                Text('User', style: TextStyle(color: _green, fontWeight: FontWeight.w600)),
                              ],
                            ),
                          ),

                          const SizedBox(height: 24),
                          _input(
                            controller: _nameCtrl,
                            icon: Icons.person_outline,
                            hint: 'Full Name',
                            validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter your full name' : null,
                          ),
                          const SizedBox(height: 16),
                          _input(
                            controller: _emailCtrl,
                            icon: Icons.email_outlined,
                            hint: 'Email Address',
                            keyboard: TextInputType.emailAddress,
                            validator: (v) {
                              final value = v?.trim() ?? '';
                              final ok = RegExp(r'^[\w.-]+@([\w-]+\.)+[\w-]{2,}$').hasMatch(value);
                              if (value.isEmpty) return 'Enter your email';
                              if (!ok) return 'Enter a valid email';
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),
                          _input(
                            controller: _passCtrl,
                            icon: Icons.lock_outline,
                            hint: 'Password',
                            isPassword: true,
                            validator: (v) {
                              final value = v ?? '';
                              if (value.isEmpty) return 'Enter password';
                              if (value.length < 6) return 'At least 6 characters';
                              return null;
                            },
                          ),
                          const SizedBox(height: 30),

                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed: _isLoading ? null : _signUp,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _red,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 16),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: _isLoading
                                  ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                                  : const Text('Sign Up', style: TextStyle(fontSize: 18)),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 24),
                // Bottom "Sign In" Link
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text("Already have an account? ", style: TextStyle(color: Colors.grey.shade600)),
                    GestureDetector(
                      onTap: () {
                        Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(builder: (_) => const LoginPage())
                        );
                      },
                      child: Text("Sign In", style: TextStyle(color: _red, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _input({
    required TextEditingController controller,
    required IconData icon,
    required String hint,
    bool isPassword = false,
    TextInputType keyboard = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboard,
      validator: validator,
      obscureText: isPassword ? _obscurePassword : false,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: _hint),
        prefixIcon: Icon(icon, color: _hint),
        suffixIcon: isPassword
            ? IconButton(
          icon: Icon(_obscurePassword ? Icons.visibility_off : Icons.visibility, color: _hint),
          onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
        )
            : null,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: _hint)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: _hint)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: _red)),
        contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
      ),
    );
  }
}