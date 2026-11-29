import 'package:cloud_functions/cloud_functions.dart';

/// Groups are created server-side so membership and group limits cannot be
/// bypassed by a modified client.
class GroupService {
  GroupService({FirebaseFunctions? functions}) : _functions = functions ?? FirebaseFunctions.instance;
  final FirebaseFunctions _functions;

  Future<void> removeMember({required String conversationId, required String targetUid}) async {
    if (conversationId.trim().isEmpty || targetUid.trim().isEmpty) throw ArgumentError('Group and member are required.');
    await _functions.httpsCallable('removeGroupMember').call({'conversationId': conversationId.trim(), 'targetUid': targetUid.trim()});
  }

  Future<void> leaveGroup({required String conversationId}) async {
    if (conversationId.trim().isEmpty) throw ArgumentError('Group is required.');
    await _functions.httpsCallable('leaveGroup').call({'conversationId': conversationId.trim()});
  }

  Future<void> addMember({required String conversationId, required String targetUid}) async {
    if (conversationId.trim().isEmpty || targetUid.trim().isEmpty) throw ArgumentError('Group and member are required.');
    await _functions.httpsCallable('addGroupMember').call({
      'conversationId': conversationId.trim(), 'targetUid': targetUid.trim(),
    });
  }

  Future<String> createGroup({required String title, required List<String> memberUids,
    String description = ''}) async {
    final cleanedTitle = title.trim();
    if (cleanedTitle.isEmpty || cleanedTitle.length > 80) {
      throw ArgumentError('Group name must be 1–80 characters.');
    }
    final members = memberUids.toSet().toList();
    if (members.length < 3 || members.length > 100) {
      throw ArgumentError('A group must have 3–100 members, including you.');
    }
    final result = await _functions.httpsCallable('createGroup').call({
      'title': cleanedTitle, 'members': members, 'description': description.trim(),
    });
    final id = result.data is Map ? result.data['conversationId'] : null;
    if (id is! String || id.isEmpty) throw StateError('The server returned no group ID.');
    return id;
  }
}
