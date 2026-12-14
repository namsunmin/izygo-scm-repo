// lib/pages/user_bootstrap.dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Simple bootstrap utilities for the signed-in user.
class UserBootstrap {
  static final _db = FirebaseFirestore.instance;
  static final _auth = FirebaseAuth.instance;

  /// Ensures a users/{uid} document exists and has the expected fields.
  /// - If /admins/{uid} exists, role is forced to "admin".
  /// - Uses merge to avoid overwriting existing values.
  static Future<void> ensureUserDoc({String defaultRole = 'customer'}) async {
    final u = _auth.currentUser;
    if (u == null) return;

    final userRef = _db.collection('users').doc(u.uid);

    // Infer admin role from /admins collection used in your security rules.
    final isAdmin =
        (await _db.collection('admins').doc(u.uid).get()).exists;

    final now = FieldValue.serverTimestamp();
    final data = <String, dynamic>{
      'uid': u.uid,
      'displayName': u.displayName ?? (u.email ?? 'User'),
      'email': u.email ?? '',
      'role': isAdmin ? 'admin' : defaultRole,
      'active': true,
      // increments with 0 keep numeric type if field already exists
      'ordersCount': FieldValue.increment(0),
      'spent': FieldValue.increment(0.0),
      'createdAt': now,
      'updatedAt': now,
    };

    final snap = await userRef.get();
    if (snap.exists) {
      await userRef.set(data, SetOptions(merge: true));
    } else {
      await userRef.set(data);
    }
  }

  /// Convenience: check if the current user is an admin.
  static Future<bool> isAdmin() async {
    final u = _auth.currentUser;
    if (u == null) return false;

    final adminDoc = await _db.collection('admins').doc(u.uid).get();
    if (adminDoc.exists) return true;

    final userDoc = await _db.collection('users').doc(u.uid).get();
    return (userDoc.data()?['role'] == 'admin');
  }
}
