import 'dart:async';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

class PushService {
  static StreamSubscription<String>? _refresh;
  static String? _token;
  static int _generation = 0;
  static bool _loggingOut = false;
  static FirebaseMessaging get _fcm => FirebaseMessaging.instance;
  static CollectionReference<Map<String, dynamic>> get _tokens =>
      FirebaseFirestore.instance.collection('pushTokens');

  static Future<void> _save(String token, String uid, int generation) async {
    if (_loggingOut || generation != _generation ||
        FirebaseAuth.instance.currentUser?.uid != uid) return;
    final old = _token;
    _token = token;
    await _tokens.doc(token).set({'uid': uid, 'updatedAt': FieldValue.serverTimestamp()}).timeout(const Duration(seconds: 8));
    if (old != null && old != token) {
      try { await _tokens.doc(old).delete().timeout(const Duration(seconds: 5)); } catch (_) {}
    }
  }

  static Future<String?> enable({bool request = true}) async {
    if (!Platform.isAndroid || _loggingOut) return null;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return null;
    final generation = _generation;
    final settings = request ? await _fcm.requestPermission() : await _fcm.getNotificationSettings();
    if (settings.authorizationStatus != AuthorizationStatus.authorized &&
        settings.authorizationStatus != AuthorizationStatus.provisional) return null;
    final token = await _fcm.getToken();
    if (token == null || generation != _generation || _loggingOut ||
        FirebaseAuth.instance.currentUser?.uid != uid) return null;
    try { await _save(token, uid, generation); } catch (_) {
      // Console test is still possible even before the token rules are published.
    }
    if (generation != _generation || _loggingOut) return null;
    await _refresh?.cancel();
    _refresh = _fcm.onTokenRefresh.listen((t) async {
      try { await _save(t, uid, generation); } catch (_) {}
    });
    return token;
  }

  static Future<void> beforeLogout() async {
    if (!Platform.isAndroid) return;
    _loggingOut = true;
    _generation++;
    await _refresh?.cancel();
    _refresh = null;
    try {
      final token = _token ?? await _fcm.getToken().timeout(const Duration(seconds: 5));
      if (token != null) {
        try { await _tokens.doc(token).delete().timeout(const Duration(seconds: 5)); } catch (_) {}
      }
      await _fcm.deleteToken().timeout(const Duration(seconds: 5));
    } catch (_) {} finally {
      _token = null;
      _loggingOut = false;
    }
  }
}
