import 'package:cloud_firestore/cloud_firestore.dart';
import 'firebase_service.dart';

class PrivateService {
  static FirebaseFirestore get db => FirebaseService.db;
  static String get uid => FirebaseService.user.uid;
  static CollectionReference<Map<String,dynamic>> get rooms => db.collection('privateRooms');
  static DocumentReference<Map<String,dynamic>> room(String id) => rooms.doc(id);
  static Stream<QuerySnapshot<Map<String,dynamic>>> inbox() => rooms.where('members', arrayContains: uid).limit(100).snapshots();
  static String roomId(String other) { final ids = [uid, other]..sort(); return ids.join('_'); }
  static Future<String> open(String other) async {
    final id = roomId(other);
    final ref = room(id);
    await db.runTransaction((t) async {
      final d = await t.get(ref);
      if (!d.exists) { t.set(ref, {'members': ([uid, other]..sort()), 'lastSender': '', 'lastText': '', 'lastAt': FieldValue.serverTimestamp(), 'seenBy': ([uid, other]..sort())}); }
    });
    return id;
  }
  static Future<void> send(String id, String text, {String? callId}) async {
    final r = room(id); final m = r.collection('messages').doc();
    final batch = db.batch();
    batch.set(m, {'sender': uid, 'text': text, 'createdAt': FieldValue.serverTimestamp(), if (callId != null) 'callId': callId});
    batch.update(r, {'lastSender': uid, 'lastText': text, 'lastAt': FieldValue.serverTimestamp(), 'seenBy': [uid], 'lastMessageId': m.id});
    await batch.commit();
  }
  static Future<void> seen(String id) => room(id).update({'seenBy': FieldValue.arrayUnion([uid])});
  static bool unread(Map<String,dynamic> d) => d['lastSender'] != uid && d['lastSender'] != '' && !(d['seenBy'] as List? ?? []).contains(uid);
  static String other(Map<String,dynamic> d) => (d['members'] as List).cast<String>().firstWhere((x) => x != uid);
  static Future<void> publish() => db.collection('chatDirectory').doc(uid).set({'username': FirebaseService.username});
}
