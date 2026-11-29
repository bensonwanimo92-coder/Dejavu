/// Per-recipient delivery/read receipt. Group chats use one receipt per member.
enum ReceiptState { delivered, read }

class MessageReceipt {
  const MessageReceipt({required this.uid, required this.state, required this.updatedAt});
  final String uid;
  final ReceiptState state;
  final DateTime updatedAt;

  Map<String, Object?> toMap() => {
    'uid': uid,
    'state': state.name,
    'updatedAt': updatedAt,
  };

  factory MessageReceipt.fromMap(Map<String, dynamic> map) => MessageReceipt(
    uid: map['uid'] as String,
    state: map['state'] == 'read' ? ReceiptState.read : ReceiptState.delivered,
    updatedAt: (map['updatedAt'] as dynamic)?.toDate() ?? DateTime.fromMillisecondsSinceEpoch(0),
  );
}
