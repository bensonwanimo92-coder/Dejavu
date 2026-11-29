/// Group conversation metadata. Membership changes must be performed by trusted
/// backend functions; this model is read-only from the client's perspective.
class DeJavuGroupInfo {
  const DeJavuGroupInfo({required this.id, required this.title, required this.ownerId,
    required this.members, this.description = '', this.photoUrl, this.createdAt});
  final String id;
  final String title;
  final String ownerId;
  final List<String> members;
  final String description;
  final String? photoUrl;
  final DateTime? createdAt;

  factory DeJavuGroupInfo.fromMap(String id, Map<String, dynamic> data) => DeJavuGroupInfo(
    id: id, title: (data['title'] as String?) ?? '', ownerId: (data['ownerId'] as String?) ?? '',
    members: List<String>.from(data['members'] ?? const []),
    description: (data['description'] as String?) ?? '', photoUrl: data['photoUrl'] as String?,
    createdAt: (data['createdAt'] as dynamic)?.toDate());
}
