class GithubUser {
  const GithubUser({
    required this.login,
    this.name,
    this.avatarUrl,
    this.htmlUrl,
    this.bio,
    this.company,
    this.blog,
    this.location,
    this.email,
    this.publicRepos = 0,
    this.followers = 0,
    this.following = 0,
    this.type = 'User',
  });

  final String login;
  final String? name;
  final String? avatarUrl;
  final String? htmlUrl;
  final String? bio;
  final String? company;
  final String? blog;
  final String? location;
  final String? email;
  final int publicRepos;
  final int followers;
  final int following;
  final String type;

  String get displayName =>
      (name != null && name!.trim().isNotEmpty) ? name! : login;

  factory GithubUser.fromJson(Map<String, dynamic> json) {
    return GithubUser(
      login: json['login'] as String? ?? '',
      name: json['name'] as String?,
      avatarUrl: json['avatar_url'] as String?,
      htmlUrl: json['html_url'] as String?,
      bio: json['bio'] as String?,
      company: json['company'] as String?,
      blog: json['blog'] as String?,
      location: json['location'] as String?,
      email: json['email'] as String?,
      publicRepos: (json['public_repos'] as num?)?.toInt() ?? 0,
      followers: (json['followers'] as num?)?.toInt() ?? 0,
      following: (json['following'] as num?)?.toInt() ?? 0,
      type: json['type'] as String? ?? 'User',
    );
  }
}
