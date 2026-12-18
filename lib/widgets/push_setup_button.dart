import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/push_service.dart';

class PushSetupButton extends StatefulWidget {
  const PushSetupButton({super.key});
  @override
  State<PushSetupButton> createState() => _PushSetupButtonState();
}
class _PushSetupButtonState extends State<PushSetupButton> {
  bool busy = false;
  @override
  void initState() {
    super.initState();
    unawaited(PushService.enable().then<void>((_) {}, onError: (Object _) {}));
  }
  Future<void> setup() async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final token = await PushService.enable();
      if (!mounted) return;
      if (token == null) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Allow EchoSpot notifications in Android Settings and try again.')));
        return;
      }
      await showDialog<void>(context: context, builder: (ctx) => AlertDialog(
        title: const Text('Push notifications'),
        content: const Text('Device registered with FCM. Copy the private device token to Firebase Console > Send test message. Automatic chat alerts require the notification backend.'),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
          FilledButton(onPressed: () async {
            await Clipboard.setData(ClipboardData(text: token));
            if (ctx.mounted) Navigator.pop(ctx);
          }, child: const Text('Copy test token'))],
      ));
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('FCM setup failed. Check internet and Google Play services.')));
    } finally { if (mounted) setState(() => busy = false); }
  }
  @override
  Widget build(BuildContext context) => IconButton(tooltip: 'Push notification setup', onPressed: busy ? null : setup, icon: const Icon(Icons.notifications_active_outlined));
}
