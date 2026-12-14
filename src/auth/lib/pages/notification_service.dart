import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:http/http.dart' as http;

class NotificationService {
  final FirebaseMessaging _fcm = FirebaseMessaging.instance;

  Future<void> init() async {
    await _fcm.requestPermission();

    final token = await _fcm.getToken();
    if (token != null) {
      await _registerToken(token);
    }

    FirebaseMessaging.onMessage.listen((message) {
      print("Foreground notification: ${message.notification?.title}");
    });

    FirebaseMessaging.onMessageOpenedApp.listen((message) {
      final route = message.data['route'];
      print("Navigate to: $route");
    });
  }

  Future<void> _registerToken(String token) async {
    await http.post(
      Uri.parse('https://api.yourapp.com/notifications/register'),
      body: {'token': token},
    );
  }
}
