import 'user.dart';

class Repository {
  const Repository({
    required this.id,
    required this.name,
    required this.fullName,
    this.owner,
    this.description,
    this.language,
    this.stargazersCount = 0,
    this.forksCount = 0,
    this.watchersCount = 0,
    this.openIssuesCount = 0,
    this.subscribersCount = 0,
    this.defaultBranch = 'main',
    this.updatedAt,
    this.pushedAt,
    this.fork = false,
    this.homepage,
    this.size = 0,
    this.topics = const <String>[],
    this.parentFullName,
    this.private = false,
    this.archived = false,
  });

  final int id;
  final String name;
  final String fullName;
  final GithubUser? owner;
  final String? description;
  final String? language;
  final int stargazersCount;
  final int forksCount;
  final int watchersCount;
  final int openIssuesCount;
  final int subscribersCount;
  final String defaultBranch;
  final DateTime? updatedAt;
  final DateTime? pushedAt;
  final bool fork;
  final String? homepage;
  final int size;
  final List<String> topics;
  /// Fork 时的上游仓库（owner/name）
  final String? parentFullName;
  final bool private;
  final bool archived;

  String get ownerLogin =>
      owner?.login ?? (fullName.contains('/') ? fullName.split('/').first : '');

  factory Repository.fromJson(Map<String, dynamic> json) {
    final Object? ownerJson = json['owner'];
    final Object? topicsJson = json['topics'];
    final Object? parentJson = json['parent'] ?? json['source'];
    return Repository(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: json['name'] as String? ?? '',
      fullName: json['full_name'] as String? ?? '',
      owner: ownerJson is Map<String, dynamic>
          ? GithubUser.fromJson(ownerJson)
          : null,
      description: json['description'] as String?,
      language: json['language'] as String?,
      stargazersCount: (json['stargazers_count'] as num?)?.toInt() ?? 0,
      forksCount: (json['forks_count'] as num?)?.toInt() ?? 0,
      watchersCount: (json['watchers_count'] as num?)?.toInt() ?? 0,
      openIssuesCount: (json['open_issues_count'] as num?)?.toInt() ?? 0,
      subscribersCount: (json['subscribers_count'] as num?)?.toInt() ?? 0,
      defaultBranch: json['default_branch'] as String? ?? 'main',
      updatedAt: DateTime.tryParse(json['updated_at'] as String? ?? ''),
      pushedAt: DateTime.tryParse(json['pushed_at'] as String? ?? ''),
      fork: json['fork'] as bool? ?? false,
      homepage: json['homepage'] as String?,
      size: (json['size'] as num?)?.toInt() ?? 0,
      topics: topicsJson is List
          ? topicsJson.map((Object? e) => '$e').toList(growable: false)
          : const <String>[],
      parentFullName: parentJson is Map<String, dynamic>
          ? parentJson['full_name'] as String?
          : null,
      private: json['private'] as bool? ?? false,
      archived: json['archived'] as bool? ?? false,
    );
  }
}
