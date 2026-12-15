import 'package:cloud_firestore/cloud_firestore.dart';
import 'firebase_service.dart';

class ChatService {
  static CollectionReference<Map<String, dynamic>> messages(String room) =>
      FirebaseService.db.collection('chatRooms').doc(room).collection('messages');
  static Stream<QuerySnapshot<Map<String, dynamic>>> watch(String room) =>
      messages(room).orderBy('createdAt', descending: true).limit(100)
          .snapshots(includeMetadataChanges: true);
  static Future<void> send(String room, String text) {
    final user = FirebaseService.user;
    final name = FirebaseService.username;
    final db = FirebaseService.db;
    final batch = db.batch();
    batch.set(db.collection('users').doc(user.uid),
        {'username': name, 'email': user.email}, SetOptions(merge: true));
    batch.set(messages(room).doc(), {
      'userId': user.uid, 'username': name, 'text': text,
      'createdAt': FieldValue.serverTimestamp(), 'readBy': <String>[],
    });
    return batch.commit();
  }
  static Future<void> markRead(String room, String id) => messages(room).doc(id)
      .update({'readBy': FieldValue.arrayUnion([FirebaseService.user.uid])});
}
