class GithubNotification {
  const GithubNotification({
    required this.id,
    required this.title,
    this.repoName,
    this.reason,
    this.type,
    this.unread = true,
    this.updatedAt,
  });

  final String id;
  final String title;
  final String? repoName;
  final String? reason;
  final String? type;
  final bool unread;
  final DateTime? updatedAt;

  factory GithubNotification.fromJson(Map<String, dynamic> json) {
    final Object? subject = json['subject'];
    final Object? repo = json['repository'];
    return GithubNotification(
      id: '${json['id'] ?? ''}',
      title: subject is Map ? '${subject['title'] ?? ''}' : '',
      type: subject is Map ? '${subject['type'] ?? ''}' : null,
      reason: json['reason'] as String?,
      repoName: repo is Map ? '${repo['full_name'] ?? ''}' : null,
      unread: json['unread'] as bool? ?? true,
      updatedAt: DateTime.tryParse('${json['updated_at'] ?? ''}'),
    );
  }
}
