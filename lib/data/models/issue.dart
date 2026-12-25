import 'user.dart';

class Issue {
  const Issue({
    required this.id,
    required this.number,
    required this.title,
    this.body,
    this.state = 'open',
    this.user,
    this.labels = const <IssueLabel>[],
    this.comments = 0,
    this.createdAt,
    this.updatedAt,
    this.htmlUrl,
    this.isPullRequest = false,
  });

  final int id;
  final int number;
  final String title;
  final String? body;
  final String state;
  final GithubUser? user;
  final List<IssueLabel> labels;
  final int comments;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final String? htmlUrl;
  final bool isPullRequest;

  factory Issue.fromJson(Map<String, dynamic> json) {
    final Object? labels = json['labels'];
    final Object? user = json['user'];
    return Issue(
      id: (json['id'] as num?)?.toInt() ?? 0,
      number: (json['number'] as num?)?.toInt() ?? 0,
      title: json['title'] as String? ?? '',
      body: json['body'] as String?,
      state: json['state'] as String? ?? 'open',
      user: user is Map<String, dynamic> ? GithubUser.fromJson(user) : null,
      labels: labels is List
          ? labels
              .whereType<Map<String, dynamic>>()
              .map(IssueLabel.fromJson)
              .toList(growable: false)
          : const <IssueLabel>[],
      comments: (json['comments'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? ''),
      updatedAt: DateTime.tryParse(json['updated_at'] as String? ?? ''),
      htmlUrl: json['html_url'] as String?,
      isPullRequest: json['pull_request'] != null,
    );
  }
}

class IssueLabel {
  const IssueLabel({required this.name, this.color = 'ededed'});

  final String name;
  final String color;

  factory IssueLabel.fromJson(Map<String, dynamic> json) {
    return IssueLabel(
      name: json['name'] as String? ?? '',
      color: json['color'] as String? ?? 'ededed',
    );
  }
}
