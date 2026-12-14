// lib/pages/qr_verify_page.dart
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import 'firestore_repos.dart';

class QrVerifyPage extends StatefulWidget {
  const QrVerifyPage({super.key});

  @override
  State<QrVerifyPage> createState() => _QrVerifyPageState();
}

class _QrVerifyPageState extends State<QrVerifyPage> {
  final MobileScannerController _controller = MobileScannerController();
  final TextEditingController _manual = TextEditingController();

  bool _busy = false;
  String? _lastCode;

  Future<void> _handle(String code) async {
    final trimmed = code.trim();
    if (trimmed.isEmpty || _busy || trimmed == _lastCode) return;

    setState(() {
      _busy = true;
      _lastCode = trimmed;
    });

    try {
      await FirestoreRepos().verifyQrAndComplete(code: trimmed);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Order completed')),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
      setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _manual.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Scan QR to Complete Pickup')),
      body: Column(
        children: [
          Expanded(
            child: MobileScanner(
              controller: _controller,
              onDetect: (capture) {
                final code = capture.barcodes.isNotEmpty
                    ? capture.barcodes.first.rawValue
                    : null;
                if (code != null) _handle(code);
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _manual,
                    decoration: const InputDecoration(
                      labelText: 'Enter code manually',
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                FilledButton(
                  onPressed: _busy ? null : () => _handle(_manual.text),
                  child: const Text('Verify'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
