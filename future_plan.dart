class FuturePlan {
  const FuturePlan({
    required this.id,
    required this.title,
    required this.category,
    required this.description,
    required this.status,
    required this.progress,
  });

  final String id;
  final String title;
  final String category;
  final String description;
  final String status;
  final int progress;

  factory FuturePlan.fromMap(Map<String, dynamic> data) => FuturePlan(
    id: data['id'] as String? ?? '',
    title: data['title'] as String? ?? '',
    category: data['category'] as String? ?? 'project',
    description: data['description'] as String? ?? '',
    status: data['status'] as String? ?? 'planned',
    progress: (data['progress'] as num?)?.toInt() ?? 0,
  );
}
