import 'package:flutter/material.dart';

class InboxPage extends StatelessWidget {
  const InboxPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Notifications Inbox")),
      body: const Center(
        child: Text("Notification history appears here"),
      ),
    );
  }
}
