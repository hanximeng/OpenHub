import 'user.dart';

class IssueComment {
  const IssueComment({
    required this.id,
    required this.body,
    this.user,
    this.createdAt,
  });

  final int id;
  final String body;
  final GithubUser? user;
  final DateTime? createdAt;

  factory IssueComment.fromJson(Map<String, dynamic> json) {
    final Object? user = json['user'];
    return IssueComment(
      id: (json['id'] as num?)?.toInt() ?? 0,
      body: json['body'] as String? ?? '',
      user: user is Map<String, dynamic> ? GithubUser.fromJson(user) : null,
      createdAt: DateTime.tryParse('${json['created_at'] ?? ''}'),
    );
  }
}
