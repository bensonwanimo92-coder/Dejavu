import 'package:cloud_firestore/cloud_firestore.dart';

class DeJavuConversation {
  const DeJavuConversation({required this.id, required this.members,
    this.createdAt, this.updatedAt, this.lastMessage, this.lastSenderId});
  final String id;
  final List<String> members;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final String? lastMessage;
  final String? lastSenderId;

  factory DeJavuConversation.fromMap(String id, Map<String, dynamic> map) {
    DateTime? date(dynamic v) => v is Timestamp ? v.toDate() : v is DateTime ? v : null;
    return DeJavuConversation(id: id,
      members: List<String>.from(map['members'] ?? const <String>[]),
      createdAt: date(map['createdAt']), updatedAt: date(map['updatedAt']),
      lastMessage: map['lastMessage'] as String?, lastSenderId: map['lastSenderId'] as String?);
  }
}
