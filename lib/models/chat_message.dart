import 'package:cloud_firestore/cloud_firestore.dart';

class ChatMessage {
  const ChatMessage({required this.id, required this.uid, required this.name,
    required this.text, required this.readBy, required this.pending, this.time});
  final String id, uid, name, text;
  final List<String> readBy;
  final bool pending;
  final DateTime? time;
  factory ChatMessage.fromJson(String id, Map<String, dynamic> json, bool pending) => ChatMessage(
    id: id, uid: json['userId'] as String, name: json['username'] as String,
    text: json['text'] as String, readBy: List<String>.from(json['readBy'] as List),
    pending: pending, time: (json['createdAt'] as Timestamp?)?.toDate());
}
