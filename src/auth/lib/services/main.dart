// lib/main.dart
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'firebase_options.dart';
import 'stock.dart';
import 'cart_provider.dart';

// pages
import '../pages/login_page.dart';
import '../pages/signup_page.dart';
import '../pages/forget_pass.dart';
import '../pages/home.dart';
import '../pages/settings.dart';
import '../pages/profile.dart';
import '../pages/admin_dashboard.dart';
import '../pages/chatbot_page.dart';



/// Local helper: create users/{uid} if it doesn't exist yet.
/// Safe to call even when no user is signed in.
Future<void> _ensureUserDoc() async {
  final u = FirebaseAuth.instance.currentUser;
  if (u == null) return;

  final ref = FirebaseFirestore.instance.collection('users').doc(u.uid);
  final snap = await ref.get();
  if (!snap.exists) {
    await ref.set({
      'displayName': u.displayName ?? (u.email ?? 'User'),
      'email': u.email ?? '',
      'role': 'customer',
      'active': true,
      'ordersCount': 0,
      'spent': 0.0,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // No-op if no user is logged in
  await _ensureUserDoc();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => StockProvider()),
        ChangeNotifierProvider(create: (_) => CartProvider()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Izgo App',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFFF324B)),
        useMaterial3: true,
      ),
      initialRoute: '/',
      routes: {
        '/': (_) => const LoginPage(),
        '/signup': (_) => const SignUpPage(),
        '/login': (_) => const LoginPage(),
        '/forgot-password': (_) => const ForgetPassPage(),
        '/home': (_) => const HomePage(),
        '/settings': (_) => const SettingsPage(),
        '/profile': (_) => const ProfilePage(),
        '/admin_dashboard': (_) => const AdminDashboardPage(),
        '/chatbot': (_) => const ChatbotPage(isAdmin: false), // for customer
        '/admin_chatbot': (_) => const ChatbotPage(isAdmin: true), // for admin

      },
    );
  }
}
