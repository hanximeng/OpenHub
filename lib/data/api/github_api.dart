import 'dart:convert';

import 'package:dio/dio.dart';

import '../models/event.dart';
import '../models/commit.dart';
import '../models/commit_detail.dart';
import '../models/issue.dart';
import '../models/repo_label.dart';
import '../models/wiki_page.dart';
import 'package:html/parser.dart' as html_parser;
import 'package:html/dom.dart' as dom;
import '../../util/html_to_markdown.dart';
import '../models/issue_comment.dart';
import '../models/notification.dart';
import '../models/repo_content.dart';
import '../models/release.dart';
import '../models/repository.dart';
import '../models/trending_repo.dart';
import '../models/user.dart';

/// GitHub REST 客户端。
///
/// 走 `--dart-define=MOCK_BASE=http://10.0.2.2:8787` 时所有请求指向本机 mock 服务
/// （devtools/mock_server.py），用于无账号、可复现的界面走查。
class GithubApi {
  GithubApi({
    required String? token,
    String mockBase = _mockBaseFromEnv,
    this.cacheEnabled = true,
  })
      : _mockBase = mockBase,
        _token = token ?? '' {
    _dio = Dio(
      BaseOptions(
        baseUrl: mockBase.isEmpty
            ? 'https://api.github.com/'
            : (mockBase.endsWith('/') ? '$mockBase/api/' : '$mockBase/api/'),
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 25),
        headers: <String, dynamic>{
          'Accept': 'application/vnd.github+json',
          if (token != null && token.isNotEmpty)
            'Authorization': 'token $token',
        },
      ),
    );
    _web = Dio(
      BaseOptions(
        baseUrl: mockBase.isEmpty
            ? 'https://github.com/'
            : (mockBase.endsWith('/') ? '${mockBase}web/' : '$mockBase/web/'),
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 25),
        responseType: ResponseType.plain,
        headers: <String, String>{
          'User-Agent':
              'Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 Chrome/126 Mobile Safari/537.36',
        },
      ),
    );
    // 走查用：让每个请求延迟返回，便于截取加载/骨架态
    const int mockDelayMs = int.fromEnvironment('MOCK_DELAY_MS', defaultValue: 0);
    if (mockDelayMs > 0) {
      _dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (RequestOptions options, RequestInterceptorHandler handler) async {
            await Future<void>.delayed(Duration(milliseconds: mockDelayMs));
            handler.next(options);
          },
        ),
      );
    }
  }

  static const String _mockBaseFromEnv = String.fromEnvironment('MOCK_BASE');

  final String _mockBase;
  final String _token;
  final bool cacheEnabled;
  static final Map<String, ({DateTime at, dynamic data})> _cache =
      <String, ({DateTime at, dynamic data})>{};
  static const Duration _cacheTtl = Duration(minutes: 3);

  void clearCache() => _cache.clear();
  late final Dio _dio;
  late final Dio _web;

  bool get isMock => _mockBase.isNotEmpty;

  Future<GithubUser> me() async {
    final dynamic data = await _getData('user');
    return GithubUser.fromJson(data as Map<String, dynamic>);
  }

  /// GET + 内存缓存（3 分钟），受设置里的「缓存控制」开关约束。
  Future<dynamic> _getData(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    final String key = '$path?${queryParameters ?? const <String, dynamic>{}}';
    if (cacheEnabled) {
      final ({DateTime at, dynamic data})? hit = _cache[key];
      if (hit != null && DateTime.now().difference(hit.at) < _cacheTtl) {
        return hit.data;
      }
    }
    final Response<dynamic> res =
        await _dio.get<dynamic>(path, queryParameters: queryParameters);
    if (cacheEnabled) {
      _cache[key] = (at: DateTime.now(), data: res.data);
    }
    return res.data;
  }

  Future<List<GithubEvent>> receivedEvents(String login,
      {int page = 1}) async {
    final Response<dynamic> res = await _dio.get<dynamic>(
      'users/$login/received_events',
      queryParameters: <String, dynamic>{'page': page},
    );
    return _asList(res.data, GithubEvent.fromJson);
  }

  Future<List<GithubUser>> followers(String login) async {
    final Response<dynamic> res =
        await _dio.get<dynamic>('users/$login/followers');
    return _asList(res.data, GithubUser.fromJson);
  }

  Future<List<GithubUser>> following(String login) async {
    final Response<dynamic> res =
        await _dio.get<dynamic>('users/$login/following');
    return _asList(res.data, GithubUser.fromJson);
  }

  Future<GithubUser> user(String login) async {
    final Response<dynamic> res = await _dio.get<dynamic>('users/$login');
    return GithubUser.fromJson(res.data as Map<String, dynamic>);
  }

  Future<List<Repository>> userRepos(
    String login, {
    String sort = 'updated',
    String type = 'owner',
    String direction = 'desc',
    int page = 1,
    int perPage = 30,
  }) async {
    final Response<dynamic> res = await _dio.get<dynamic>(
      'users/$login/repos',
      queryParameters: <String, dynamic>{
        'sort': sort,
        'type': type,
        'direction': direction,
        'page': page,
        'per_page': perPage,
      },
    );
    return _asList(res.data, Repository.fromJson);
  }

  Future<List<Repository>> starredRepos(String login,
      {int page = 1, int perPage = 30}) async {
    final Response<dynamic> res = await _dio.get<dynamic>(
      'users/$login/starred',
      queryParameters: <String, dynamic>{'page': page, 'per_page': perPage},
    );
    return _asList(res.data, Repository.fromJson);
  }

  Future<List<GithubUser>> stargazers(String owner, String name,
      {int page = 1, int perPage = 50}) async {
    final Response<dynamic> res = await _dio.get<dynamic>(
      'repos/$owner/$name/stargazers',
      queryParameters: <String, dynamic>{'page': page, 'per_page': perPage},
    );
    return _asList(res.data, GithubUser.fromJson);
  }

  Future<List<GithubUser>> subscribers(String owner, String name,
      {int page = 1, int perPage = 50}) async {
    final Response<dynamic> res = await _dio.get<dynamic>(
      'repos/$owner/$name/subscribers',
      queryParameters: <String, dynamic>{'page': page, 'per_page': perPage},
    );
    return _asList(res.data, GithubUser.fromJson);
  }

  Future<List<Repository>> forks(String owner, String name,
      {int page = 1, int perPage = 50}) async {
    final Response<dynamic> res = await _dio.get<dynamic>(
      'repos/$owner/$name/forks',
      queryParameters: <String, dynamic>{'page': page, 'per_page': perPage},
    );
    return _asList(res.data, Repository.fromJson);
  }

  /// 用户公开动态
  Future<List<GithubEvent>> userEvents(String login,
      {int page = 1, int perPage = 30}) async {
    final Response<dynamic> res = await _dio.get<dynamic>(
      'users/$login/events/public',
      queryParameters: <String, dynamic>{'page': page, 'per_page': perPage},
    );
    return _asList(res.data, GithubEvent.fromJson);
  }

  /// 组织成员
  Future<List<GithubUser>> orgMembers(String org,
      {int page = 1, int perPage = 50}) async {
    final Response<dynamic> res = await _dio.get<dynamic>(
      'orgs/$org/members',
      queryParameters: <String, dynamic>{'page': page, 'per_page': perPage},
    );
    return _asList(res.data, GithubUser.fromJson);
  }

  /// 组织的公开活动
  Future<List<GithubEvent>> orgEvents(String org,
      {int perPage = 30}) async {
    final Response<dynamic> res = await _dio.get<dynamic>(
      'orgs/$org/events',
      queryParameters: <String, dynamic>{'per_page': perPage},
    );
    return _asList(res.data, GithubEvent.fromJson);
  }

  /// 版本库标签
  Future<List<RepoLabel>> repoLabels(String owner, String name) async {
    final Response<dynamic> res =
        await _dio.get<dynamic>('repos/$owner/$name/labels',
            queryParameters: <String, dynamic>{'per_page': 100});
    final Object? data = res.data;
    if (data is List) {
      return data
          .whereType<Map<String, dynamic>>()
          .map(RepoLabel.fromJson)
          .toList(growable: false);
    }
    return const <RepoLabel>[];
  }

  Future<void> setIssueLabels(
      String owner, String name, int number, List<String> labels) async {
    await _dio.put<dynamic>(
      'repos/$owner/$name/issues/$number/labels',
      data: <String, dynamic>{'labels': labels},
    );
  }

  Future<void> createLabel(
    String owner,
    String name, {
    required String label,
    String color = 'ededed',
    String? description,
  }) async {
    await _dio.post<dynamic>(
      'repos/$owner/$name/labels',
      data: <String, dynamic>{
        'name': label,
        'color': color.replaceAll('#', ''),
        if (description != null && description.isNotEmpty)
          'description': description,
      },
    );
  }

  Future<void> deleteLabel(String owner, String name, String label) async {
    await _dio.delete<dynamic>(
      'repos/$owner/$name/labels/${Uri.encodeComponent(label)}',
    );
  }

  // ---------- Wiki（GitHub 无 REST，只能抓页面） ----------

  /// 读取 Wiki 侧边栏里的页面列表
  Future<List<WikiPage>> wikiPages(String owner, String name) async {
    final Response<String> res = await _web.get<String>(
      'https://github.com/$owner/$name/wiki',
      options: Options(
        responseType: ResponseType.plain,
        receiveTimeout: const Duration(seconds: 12),
        sendTimeout: const Duration(seconds: 12),
      ),
    );
    final String html = res.data ?? '';
    if (html.isEmpty) return const <WikiPage>[];
    final dom.Document doc = html_parser.parse(html);
    final String prefix = '/$owner/$name/wiki/';
    final Map<String, WikiPage> seen = <String, WikiPage>{};
    for (final dom.Element a in doc.querySelectorAll('a[href]')) {
      final String href = a.attributes['href'] ?? '';
      if (!href.startsWith(prefix)) continue;
      final String slug = href.substring(prefix.length).split('#').first;
      if (slug.isEmpty) continue;
      final String title = a.text.trim();
      if (title.isEmpty) continue;
      seen.putIfAbsent(
        slug,
        () => WikiPage(title: title, path: href),
      );
    }
    return seen.values.toList(growable: false);
  }

  /// 抓取 Wiki 页面正文并转成 Markdown
  Future<String> wikiMarkdown(String owner, String name, String slug) async {
    final Response<String> res = await _web.get<String>(
      'https://github.com/$owner/$name/wiki/$slug',
      options: Options(
        responseType: ResponseType.plain,
        receiveTimeout: const Duration(seconds: 12),
        sendTimeout: const Duration(seconds: 12),
      ),
    );
    final String html = res.data ?? '';
    if (html.isEmpty) return '';
    final dom.Document doc = html_parser.parse(html);
    final dom.Element? body = doc.querySelector('.markdown-body');
    if (body == null) return '';
    return HtmlToMarkdown.convert(body.innerHtml);
  }

  Future<Repository> repo(String owner, String name) async {
    final Response<dynamic> res =
        await _dio.get<dynamic>('repos/$owner/$name');
    return Repository.fromJson(res.data as Map<String, dynamic>);
  }

  Future<List<Repository>> searchRepos(String query,
      {int page = 1}) async {
    final Response<dynamic> res = await _dio.get<dynamic>(
      'search/repositories',
      queryParameters: <String, dynamic>{'q': query, 'page': page},
    );
    final Object? data = res.data;
    if (data is Map<String, dynamic>) {
      return _asList(data['items'], Repository.fromJson);
    }
    return const <Repository>[];
  }

  Future<List<GithubUser>> searchUsers(String query, {int page = 1}) async {
    final Response<dynamic> res = await _dio.get<dynamic>(
      'search/users',
      queryParameters: <String, dynamic>{'q': query, 'page': page},
    );
    final Object? data = res.data;
    if (data is Map<String, dynamic>) {
      return _asList(data['items'], GithubUser.fromJson);
    }
    return const <GithubUser>[];
  }

  Future<List<Issue>> issues(String owner, String name,
      {String state = 'open', int page = 1, int perPage = 100}) async {
    final Response<dynamic> res = await _dio.get<dynamic>(
      'repos/$owner/$name/issues',
      queryParameters: <String, dynamic>{
        'state': state,
        'page': page,
        'per_page': perPage,
      },
    );
    return _asList(res.data, Issue.fromJson);
  }

  /// 当前登录用户相关的 Issue（created / assigned / mentioned / subscribed）。
  Future<List<Issue>> myIssues({
    String filter = 'created',
    String state = 'all',
  }) async {
    final Response<dynamic> res = await _dio.get<dynamic>(
      'issues',
      queryParameters: <String, dynamic>{'filter': filter, 'state': state},
    );
    return _asList(res.data, Issue.fromJson);
  }

  /// 我名下版本库中仍处于开启状态的 Issue（含他人提出）
  Future<List<Issue>> openIssuesInMyRepos(String login,
      {int perPage = 50}) async {
    final Response<dynamic> res = await _dio.get<dynamic>(
      'search/issues',
      queryParameters: <String, dynamic>{
        'q': 'is:issue is:open user:$login',
        'per_page': perPage,
        'sort': 'updated',
        'order': 'desc',
      },
    );
    final Object? data = res.data;
    if (data is Map<String, dynamic>) {
      return _asList(data['items'], Issue.fromJson);
    }
    return const <Issue>[];
  }

  /// GitHub 公共时间线（无需登录）。
  Future<List<GithubEvent>> publicEvents({int page = 1}) async {
    final Response<dynamic> res =
        await _dio.get<dynamic>('events', queryParameters: <String, dynamic>{'page': page});
    return _asList(res.data, GithubEvent.fromJson);
  }

  Future<Issue> issue(String owner, String name, int number) async {
    final Response<dynamic> res =
        await _dio.get<dynamic>('repos/$owner/$name/issues/$number');
    return Issue.fromJson(res.data as Map<String, dynamic>);
  }

  Future<List<IssueComment>> issueComments(
      String owner, String name, int number) async {
    final Response<dynamic> res = await _dio
        .get<dynamic>('repos/$owner/$name/issues/$number/comments');
    return _asList(res.data, IssueComment.fromJson);
  }

  /// 发表评论：需要登录 token；mock 模式下服务端直接返回 201。
  Future<IssueComment> addIssueComment(
      String owner, String name, int number, String body) async {
    if (_token.isEmpty) {
      throw StateError('需要登录后才能发表评论');
    }
    final Response<dynamic> res = await _dio.post<dynamic>(
      'repos/$owner/$name/issues/$number/comments',
      data: <String, dynamic>{'body': body},
    );
    final Object? data = res.data;
    if (data is Map<String, dynamic> && data.containsKey('body')) {
      return IssueComment.fromJson(data);
    }
    return IssueComment(
      id: DateTime.now().millisecondsSinceEpoch,
      body: body,
      createdAt: DateTime.now(),
    );
  }

  /// 新建 Issue：写操作，需要 token。
  Future<Issue> createIssue(
    String owner,
    String name, {
    required String title,
    String body = '',
  }) async {
    if (_token.isEmpty) {
      throw StateError('需要登录后才能新建 Issue');
    }
    final Response<dynamic> res = await _dio.post<dynamic>(
      'repos/$owner/$name/issues',
      data: <String, dynamic>{'title': title, 'body': body},
    );
    final Object? data = res.data;
    if (data is Map<String, dynamic> && data.containsKey('number')) {
      return Issue.fromJson(data);
    }
    return Issue(
      id: DateTime.now().millisecondsSinceEpoch,
      number: 0,
      title: title,
      body: body,
      createdAt: DateTime.now(),
    );
  }

  Future<List<RepoContent>> contents(String owner, String name,
      {String? path}) async {
    final Response<dynamic> res = await _dio.get<dynamic>(
      'repos/$owner/$name/contents${path == null ? '' : '/$path'}',
    );
    return _asList(res.data, RepoContent.fromJson);
  }

  Future<List<Commit>> commits(String owner, String name,
      {String? branch, int perPage = 100}) async {
    final Response<dynamic> res = await _dio.get<dynamic>(
      'repos/$owner/$name/commits',
      queryParameters: <String, dynamic>{
        if (branch != null) 'sha': branch,
        'per_page': perPage,
      },
    );
    return _asList(res.data, Commit.fromJson);
  }

  Future<List<String>> branches(String owner, String name) async {
    final Response<dynamic> res =
        await _dio.get<dynamic>('repos/$owner/$name/branches');
    if (res.data is List) {
      return (res.data as List)
          .whereType<Map<String, dynamic>>()
          .map((Map<String, dynamic> e) => '${e['name'] ?? ''}')
          .where((String e) => e.isNotEmpty)
          .toList(growable: false);
    }
    return const <String>[];
  }

  Future<CommitDetail> commitDetail(
      String owner, String name, String sha) async {
    final Response<dynamic> res =
        await _dio.get<dynamic>('repos/$owner/$name/commits/$sha');
    return CommitDetail.fromJson(res.data as Map<String, dynamic>);
  }

  /// 修改版本库基本信息（仅作者/管理员）
  Future<void> updateRepo(
    String owner,
    String name, {
    String? description,
    String? homepage,
    List<String>? topics,
    bool? isPrivate,
    bool? archived,
    String? defaultBranch,
  }) async {
    final Map<String, dynamic> body = <String, dynamic>{};
    if (description != null) body['description'] = description;
    if (homepage != null) body['homepage'] = homepage;
    if (topics != null) body['topics'] = topics;
    if (isPrivate != null) body['private'] = isPrivate;
    if (archived != null) body['archived'] = archived;
    if (defaultBranch != null) body['default_branch'] = defaultBranch;
    await _dio.patch<dynamic>('repos/$owner/$name', data: body);
  }

  Future<void> deleteRepo(String owner, String name) async {
    await _dio.delete<dynamic>('repos/$owner/$name');
  }

  // ---------- 写操作：星标 / 关注 / Fork / 跟随 / 问题状态 ----------

  Future<bool> isStarred(String owner, String name) async {
    try {
      await _dio.get<dynamic>('user/starred/$owner/$name');
      return true;
    } on DioException catch (error) {
      if (error.response?.statusCode == 404) return false;
      rethrow;
    }
  }

  Future<void> setStarred(String owner, String name, bool starred) async {
    if (starred) {
      await _dio.put<dynamic>('user/starred/$owner/$name');
    } else {
      await _dio.delete<dynamic>('user/starred/$owner/$name');
    }
  }

  /// 返回 null 表示未关注（订阅接口 404）
  Future<bool?> isWatching(String owner, String name) async {
    try {
      final Response<dynamic> res =
          await _dio.get<dynamic>('repos/$owner/$name/subscription');
      final Object? data = res.data;
      return data is Map<String, dynamic> ? data['subscribed'] == true : null;
    } on DioException catch (error) {
      if (error.response?.statusCode == 404) return null;
      rethrow;
    }
  }

  Future<void> setWatching(String owner, String name, bool watching) async {
    if (watching) {
      await _dio.put<dynamic>(
        'repos/$owner/$name/subscription',
        data: <String, dynamic>{'subscribed': true},
      );
    } else {
      await _dio.delete<dynamic>('repos/$owner/$name/subscription');
    }
  }

  Future<Repository> forkRepo(String owner, String name) async {
    final Response<dynamic> res =
        await _dio.post<dynamic>('repos/$owner/$name/forks');
    return Repository.fromJson(res.data as Map<String, dynamic>);
  }

  Future<bool> isFollowing(String login) async {
    try {
      await _dio.get<dynamic>('user/following/$login');
      return true;
    } on DioException catch (error) {
      if (error.response?.statusCode == 404) return false;
      rethrow;
    }
  }

  Future<void> setFollowing(String login, bool following) async {
    if (following) {
      await _dio.put<dynamic>('user/following/$login');
    } else {
      await _dio.delete<dynamic>('user/following/$login');
    }
  }

  Future<void> setIssueState(
      String owner, String name, int number, bool open) async {
    await _dio.patch<dynamic>(
      'repos/$owner/$name/issues/$number',
      data: <String, dynamic>{'state': open ? 'open' : 'closed'},
    );
  }

  /// 版本库公开活动
  Future<List<GithubEvent>> repoEvents(String owner, String name,
      {int page = 1, int perPage = 30}) async {
    final Response<dynamic> res = await _dio.get<dynamic>(
      'repos/$owner/$name/events',
      queryParameters: <String, dynamic>{'page': page, 'per_page': perPage},
    );
    return _asList(res.data, GithubEvent.fromJson);
  }

  /// 编辑问题评论
  Future<IssueComment> editComment(
      String owner, String name, int commentId, String body) async {
    final Response<dynamic> res = await _dio.patch<dynamic>(
      'repos/$owner/$name/issues/comments/$commentId',
      data: <String, dynamic>{'body': body},
    );
    return IssueComment.fromJson(res.data as Map<String, dynamic>);
  }

  Future<void> deleteComment(
      String owner, String name, int commentId) async {
    await _dio.delete<dynamic>('repos/$owner/$name/issues/comments/$commentId');
  }

  /// 我的问题：filter = created / assigned / mentioned
  Future<List<Issue>> myIssuesByFilter(String filter,
      {String state = 'all', int perPage = 50}) async {
    final Response<dynamic> res = await _dio.get<dynamic>(
      'issues',
      queryParameters: <String, dynamic>{
        'filter': filter,
        'state': state,
        'per_page': perPage,
      },
    );
    return _asList(res.data, Issue.fromJson);
  }

  /// 新建或更新单个文件（文本内容）
  Future<void> putFile(
    String owner,
    String name, {
    required String path,
    required String content,
    required String message,
    String? branch,
  }) async {
    String? sha;
    try {
      final Response<dynamic> res =
          await _dio.get<dynamic>('repos/$owner/$name/contents/$path');
      final Object? data = res.data;
      if (data is Map<String, dynamic>) sha = data['sha'] as String?;
    } on DioException catch (error) {
      if (error.response?.statusCode != 404) rethrow;
    }
    await _dio.put<dynamic>(
      'repos/$owner/$name/contents/$path',
      data: <String, dynamic>{
        'message': message,
        'content': base64.encode(utf8.encode(content)),
        if (sha != null) 'sha': sha,
        if (branch != null && branch.isNotEmpty) 'branch': branch,
      },
    );
  }

  /// 上传二进制文件（图片、zip 等）
  Future<void> putBinaryFile(
    String owner,
    String name, {
    required String path,
    required List<int> bytes,
    required String message,
    String? branch,
  }) async {
    String? sha;
    try {
      final Response<dynamic> res =
          await _dio.get<dynamic>('repos/$owner/$name/contents/$path');
      final Object? data = res.data;
      if (data is Map<String, dynamic>) sha = data['sha'] as String?;
    } on DioException catch (error) {
      if (error.response?.statusCode != 404) rethrow;
    }
    await _dio.put<dynamic>(
      'repos/$owner/$name/contents/$path',
      data: <String, dynamic>{
        'message': message,
        'content': base64.encode(bytes),
        if (sha != null) 'sha': sha,
        if (branch != null && branch.isNotEmpty) 'branch': branch,
      },
    );
  }

  Future<List<GithubNotification>> notifications() async {
    final Response<dynamic> res = await _dio.get<dynamic>('notifications');
    return _asList(res.data, GithubNotification.fromJson);
  }

  Future<List<Release>> releases(String owner, String name) async {
    final Response<dynamic> res =
        await _dio.get<dynamic>('repos/$owner/$name/releases',
            queryParameters: <String, dynamic>{'per_page': 100});
    return _asList(res.data, Release.fromJson);
  }

  /// 最新正式版本（没有发布过则返回 null）
  Future<Release?> latestRelease(String owner, String name) async {
    try {
      final Response<dynamic> res =
          await _dio.get<dynamic>('repos/$owner/$name/releases/latest');
      return Release.fromJson(res.data as Map<String, dynamic>);
    } on DioException catch (error) {
      if (error.response?.statusCode == 404) return null;
      rethrow;
    }
  }

  /// 读取单文件内容（Contents API 返回 base64）。
  Future<String> fileContent(String owner, String name, String path) async {
    final Response<dynamic> res =
        await _dio.get<dynamic>('repos/$owner/$name/contents/$path');
    final Object? data = res.data;
    if (data is Map<String, dynamic>) {
      final String? encoded = data['content'] as String?;
      if (encoded != null) {
        final String compact = encoded.replaceAll('\n', '');
        try {
          return utf8.decode(base64.decode(compact));
        } on FormatException {
          return '';
        }
      }
    }
    return '';
  }

  /// 仓库 README（没有则返回空串）。
  Future<String> readme(String owner, String name) async {
    try {
      final Response<dynamic> res =
          await _dio.get<dynamic>('repos/$owner/$name/readme');
      final Object? data = res.data;
      if (data is Map<String, dynamic>) {
        final String? encoded = data['content'] as String?;
        if (encoded != null) {
          final String compact = encoded.replaceAll('\n', '');
          return utf8.decode(base64.decode(compact));
        }
      }
    } on DioException catch (error) {
      if (error.response?.statusCode == 404) return '';
      rethrow;
    }
    return '';
  }

  /// 单文件的下载直链（contents API 返回的 download_url）
  Future<String?> fileDownloadUrl(
      String owner, String name, String path) async {
    try {
      final Response<dynamic> res =
          await _dio.get<dynamic>('repos/$owner/$name/contents/$path');
      final Object? data = res.data;
      if (data is Map<String, dynamic>) {
        return data['download_url'] as String?;
      }
    } on DioException catch (error) {
      if (error.response?.statusCode == 404) return null;
      rethrow;
    }
    return null;
  }

  /// Trending 没有官方 API，和原版一样抓 GitHub 网页。
  Future<List<TrendingRepo>> trending({
    String since = 'daily',
    String? language,
  }) async {
    final String path = language == null || language.isEmpty
        ? 'trending'
        : 'trending/$language';
    final Response<dynamic> res = await _web.get<dynamic>(
      path,
      queryParameters: <String, dynamic>{'since': since},
    );
    return parseTrendingHtml('${res.data}');
  }

  static List<T> _asList<T>(
      Object? data, T Function(Map<String, dynamic>) fromJson) {
    if (data is List) {
      return data
          .whereType<Map<String, dynamic>>()
          .map(fromJson)
          .toList(growable: false);
    }
    return <T>[];
  }
}
