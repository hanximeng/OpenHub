class Commit {
  const Commit({
    required this.sha,
    required this.message,
    this.authorName,
    this.authorLogin,
    this.avatarUrl,
    this.date,
    this.additions = 0,
    this.deletions = 0,
  });

  final String sha;
  final String message;
  final String? authorName;
  final String? authorLogin;
  final String? avatarUrl;
  final DateTime? date;
  final int additions;
  final int deletions;

  String get shortSha => sha.length > 7 ? sha.substring(0, 7) : sha;

  factory Commit.fromJson(Map<String, dynamic> json) {
    final Object? commit = json['commit'];
    final Object? author = json['author'];
    String? message;
    String? authorName;
    DateTime? date;
    if (commit is Map<String, dynamic>) {
      message = commit['message'] as String?;
      final Object? commitAuthor = commit['author'];
      if (commitAuthor is Map<String, dynamic>) {
        authorName = commitAuthor['name'] as String?;
        date = DateTime.tryParse('${commitAuthor['date'] ?? ''}');
      }
    }
    String? login;
    String? avatar;
    if (author is Map<String, dynamic>) {
      login = author['login'] as String?;
      avatar = author['avatar_url'] as String?;
    }
    return Commit(
      sha: json['sha'] as String? ?? '',
      message: (message ?? '').split('\n').first,
      authorName: authorName,
      authorLogin: login,
      avatarUrl: avatar,
      date: date,
      additions: (json['stats'] is Map ? (json['stats']['additions'] as num?) : null)
              ?.toInt() ??
          0,
      deletions: (json['stats'] is Map ? (json['stats']['deletions'] as num?) : null)
              ?.toInt() ??
          0,
    );
  }
}
