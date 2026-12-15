import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import '../models/place.dart';

class FirebaseService {
  static final auth = FirebaseAuth.instance;
  static final db = FirebaseFirestore.instance;
  static User get user => auth.currentUser!;
  static String get username =>
      user.displayName ?? user.email!.split('@').first;

  static Future<void> register(String name, String email, String pass) async {
    final c = await auth.createUserWithEmailAndPassword(
        email: email, password: pass);
    await c.user!.updateDisplayName(name);
    await _saveProfile();
  }

  static Future<void> _saveProfile() => db
      .doc('users/${user.uid}')
      .set({'username': username, 'email': user.email})
      .timeout(const Duration(seconds: 15));

  static Stream<QuerySnapshot<Map<String, dynamic>>> storiesWhere(
          String field, String value) =>
      db.collection('stories').where(field, isEqualTo: value).snapshots(includeMetadataChanges: true);

  static Stream<QuerySnapshot<Map<String, dynamic>>> favorites() => db
      .collection('favorites')
      .where('userId', isEqualTo: user.uid)
      .snapshots(includeMetadataChanges: true);

  static Future<void> setFavorite(Place p, bool save) {
    final ref = db.doc('favorites/${user.uid}_${p.id}');
    return save ? ref.set({...p.toMap(), 'userId': user.uid}) : ref.delete();
  }

  static Future<void> addStory(Place place, String title, String text,
      File? image, void Function(double) onProgress) async {
    await _saveProfile();
    final doc = db.collection('stories').doc();
    String? imageUrl;
    if (image != null) {
    final storage = FirebaseStorage.instance
      ..setMaxUploadRetryTime(const Duration(seconds: 20));
    final ref = storage.ref('stories/${user.uid}/${doc.id}');
    final task = ref.putFile(image, SettableMetadata(contentType: 'image/jpeg'));
    final sub = task.snapshotEvents.listen(
      (s) {
        if (s.totalBytes > 0) onProgress(s.bytesTransferred / s.totalBytes);
      },
      onError: (_) {}, // the error is thrown by "await task" below
    );
    try {
      await task;
    } finally {
      await sub.cancel();
    }
    imageUrl = await ref.getDownloadURL();
    }
    await doc.set({
      'storyId': doc.id,
      'userId': user.uid,
      'username': username,
      'placeId': place.id,
      'placeName': place.name,
      'title': title,
      'description': text,
      'imageUrl': imageUrl,
      'createdAt': FieldValue.serverTimestamp(),
    }).timeout(const Duration(seconds: 15));
  }
}
