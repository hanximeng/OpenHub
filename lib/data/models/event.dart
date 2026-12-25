import 'user.dart';
import '../../util/app_locale.dart';

/// GitHub 公共事件（信息流用）。
class GithubEvent {
  const GithubEvent({
    required this.id,
    required this.type,
    required this.actor,
    required this.repoName,
    required this.createdAt,
    this.payload = const <String, dynamic>{},
  });

  final String id;
  final String type;
  final GithubUser actor;
  final String repoName;
  final DateTime createdAt;
  final Map<String, dynamic> payload;

  String get repoShortName =>
      repoName.contains('/') ? repoName.split('/').last : repoName;

  /// 事件的一行动作描述，对应原版 ActivitiesAdapter 的 action 文本。
  String get actionText {
    if (AppLocale.zh) return _actionZh;
    return _actionEn;
  }

  String get _actionZh {
    switch (type) {
      case 'PushEvent':
        final Object? ref = payload['ref'];
        final String branch =
            ref is String ? ref.replaceFirst('refs/heads/', '') : 'master';
        return '推送到 $branch · $repoName';
      case 'WatchEvent':
        return '星标了 $repoName';
      case 'ForkEvent':
        return '创建了版本库分支 $repoName';
      case 'CreateEvent':
        final String refType = '${payload['ref_type'] ?? '仓库'}';
        final String ref = '${payload['ref'] ?? repoName}';
        return refType == 'repository'
            ? '创建了仓库 $repoName'
            : '创建了 $refType $ref · $repoName';
      case 'IssuesEvent':
        final Map<String, dynamic>? issue = _issue;
        return '更新了问题 #${issue?['number'] ?? ''} · $repoName';
      case 'IssueCommentEvent':
        final Map<String, dynamic>? issue = _issue;
        return '评论了问题 #${issue?['number'] ?? ''} · $repoName';
      case 'PullRequestEvent':
        return '更新了拉取请求 · $repoName';
      case 'ReleaseEvent':
        final Object? release = payload['release'];
        final String tag =
            release is Map ? '${release['tag_name'] ?? release['name'] ?? ''}' : '';
        return '发布了版本 $tag · $repoName';
      case 'DeleteEvent':
        return '删除了 ${payload['ref_type'] ?? '分支'} · $repoName';
      case 'PublicEvent':
        return '$repoName 转为公开';
      default:
        return '$type · $repoName';
    }
  }

  String get _actionEn {
    switch (type) {
      case 'PushEvent':
        final Object? ref = payload['ref'];
        final String branch =
            ref is String ? ref.replaceFirst('refs/heads/', '') : 'master';
        return 'Pushed to $branch in $repoName';
      case 'WatchEvent':
        return 'Starred $repoName';
      case 'ForkEvent':
        return 'Forked $repoName';
      case 'CreateEvent':
        final String refType = '${payload['ref_type'] ?? 'repo'}';
        final String ref = '${payload['ref'] ?? repoName}';
        return refType == 'repository'
            ? 'Created repository $repoName'
            : 'Created $refType $ref in $repoName';
      case 'IssuesEvent':
        final Map<String, dynamic>? issue = _issue;
        final String action = '${payload['action'] ?? 'updated'}';
        return '${_capitalize(action)} issue #${issue?['number'] ?? ''} in $repoName';
      case 'IssueCommentEvent':
        final Map<String, dynamic>? issue = _issue;
        return 'Commented on issue #${issue?['number'] ?? ''} in $repoName';
      case 'PullRequestEvent':
        final String action = '${payload['action'] ?? 'updated'}';
        return '${_capitalize(action)} pull request in $repoName';
      case 'ReleaseEvent':
        final Object? release = payload['release'];
        final String tag = release is Map
            ? '${release['tag_name'] ?? release['name'] ?? ''}'
            : '';
        return 'Published release $tag in $repoName';
      case 'DeleteEvent':
        return 'Deleted ${payload['ref_type'] ?? 'branch'} in $repoName';
      case 'PublicEvent':
        return 'Made $repoName public';
      default:
        return type.replaceAll('Event', '') + ' · $repoName';
    }
  }

  /// 卡片第二段文字（提交信息 / issue 标题 / 评论内容）。
  String? get detailText {
    switch (type) {
      case 'PushEvent':
        final Object? commits = payload['commits'];
        if (commits is List && commits.isNotEmpty) {
          return commits
              .take(2)
              .map((Object? c) => '${(c as Map)['message'] ?? ''}'.split('\n').first)
              .join('\n');
        }
        return null;
      case 'IssuesEvent':
        return _issue?['title'] as String?;
      case 'IssueCommentEvent':
        return (_issue?['title'] as String?) ?? _commentBody;
      case 'PullRequestEvent':
        final Object? pr = payload['pull_request'];
        return pr is Map ? pr['title'] as String? : null;
      case 'ReleaseEvent':
        final Object? release = payload['release'];
        return release is Map ? release['body'] as String? : null;
      default:
        return null;
    }
  }

  Map<String, dynamic>? get _issue {
    final Object? issue = payload['issue'];
    return issue is Map<String, dynamic> ? issue : null;
  }

  String? get _commentBody {
    final Object? comment = payload['comment'];
    return comment is Map ? comment['body'] as String? : null;
  }

  static String _capitalize(String value) =>
      value.isEmpty ? value : value[0].toUpperCase() + value.substring(1);

  factory GithubEvent.fromJson(Map<String, dynamic> json) {
    final Object? actor = json['actor'];
    final Object? repo = json['repo'];
    final Object? payload = json['payload'];
    return GithubEvent(
      id: '${json['id'] ?? ''}',
      type: json['type'] as String? ?? '',
      actor: actor is Map<String, dynamic>
          ? GithubUser.fromJson(<String, dynamic>{
              'login': actor['login'],
              'avatar_url': actor['avatar_url'],
            })
          : const GithubUser(login: 'unknown'),
      repoName: repo is Map ? '${repo['name'] ?? ''}' : '',
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now(),
      payload: payload is Map<String, dynamic>
          ? payload
          : const <String, dynamic>{},
    );
  }
}
