import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/api/github_api.dart';
import '../../data/models/repository.dart';
import '../../data/models/user.dart';
import '../../state/app_state.dart';
import '../../widgets/app_dialog.dart';
import '../../theme/app_tokens.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_chip.dart';
import '../../widgets/empty_state.dart';

enum SearchKind { repositories, users }

class SearchQuery {
  const SearchQuery(this.text, this.kind);

  final String text;
  final SearchKind kind;

  @override
  bool operator ==(Object other) =>
      other is SearchQuery && other.text == text && other.kind == kind;

  @override
  int get hashCode => Object.hash(text, kind);
}

final searchProvider =
    FutureProvider.family<Object, SearchQuery>((Ref ref, SearchQuery query) async {
  final GithubApi api = ref.watch(apiProvider);
  if (query.text.trim().isEmpty) return const <Object>[];
  if (query.kind == SearchKind.repositories) {
    return api.searchRepos(query.text.trim());
  }
  return api.searchUsers(query.text.trim());
});

class SearchPage extends ConsumerStatefulWidget {
  const SearchPage({super.key});

  @override
  ConsumerState<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends ConsumerState<SearchPage> {
  final TextEditingController _controller = TextEditingController();
  SearchKind _kind = SearchKind.repositories;
  String _submitted = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit(String value) {
    final String query = value.trim();
    if (query.isNotEmpty) {
      ref.read(searchHistoryProvider.notifier).add(query);
    }
    setState(() => _submitted = query);
  }

  @override
  Widget build(BuildContext context) {
    final AppTokens t = context.tokens;
    final AsyncValue<Object> result =
        ref.watch(searchProvider(SearchQuery(_submitted, _kind)));
    return Scaffold(
      appBar: AppBar(title: const Text('搜索')),
      body: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              controller: _controller,
              textInputAction: TextInputAction.search,
              onSubmitted: _submit,
              decoration: InputDecoration(
                hintText: _kind == SearchKind.repositories
                    ? '搜索仓库，例如 flutter'
                    : '搜索用户，例如 octocat',
                prefixIcon: const Icon(Icons.search_rounded, size: 20),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.arrow_forward_rounded, size: 20),
                  onPressed: () => _submit(_controller.text),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: <Widget>[
                AppChip(
                  label: '仓库',
                  selected: _kind == SearchKind.repositories,
                  onTap: () => setState(() => _kind = SearchKind.repositories),
                ),
                const SizedBox(width: 8),
                AppChip(
                  label: '用户',
                  selected: _kind == SearchKind.users,
                  onTap: () => setState(() => _kind = SearchKind.users),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: result.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (Object error, StackTrace stack) => EmptyState(
                icon: Icons.cloud_off_rounded,
                title: '搜索失败',
                message: '$error',
              ),
              data: (Object value) {
                if (_submitted.isEmpty) {
                  return _HistoryView(
                    onPick: (String query) {
                      _controller.text = query;
                      _submit(query);
                    },
                  );
                }
                if (value is List<Repository> && value.isNotEmpty) {
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                    itemCount: value.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (BuildContext context, int index) {
                      final Repository repo = value[index];
                      return AppCard(
                        onTap: () => context.push(
                            '/repo/${repo.ownerLogin}/${repo.name}'),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              repo.fullName,
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: t.textPrimary,
                              ),
                            ),
                            if (repo.description != null) ...<Widget>[
                              const SizedBox(height: 6),
                              Text(
                                repo.description!,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13,
                                  height: 1.5,
                                  color: t.textSecondary,
                                ),
                              ),
                            ],
                            const SizedBox(height: 10),
                            Row(
                              children: <Widget>[
                                if (repo.language != null)
                                  AppChip(label: repo.language!),
                                const SizedBox(width: 8),
                                Text(
                                  '★ ${repo.stargazersCount}',
                                  style: TextStyle(
                                      fontSize: 11, color: t.textTertiary),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  );
                }
                if (value is List<GithubUser> && value.isNotEmpty) {
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                    itemCount: value.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (BuildContext context, int index) {
                      final GithubUser user = value[index];
                      return AppCard(
                        onTap: () => context.push('/user/${user.login}'),
                        child: Row(
                          children: <Widget>[
                            ClipOval(
                              child: Image.network(
                                user.avatarUrl ?? '',
                                width: 40,
                                height: 40,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => AppIconBlock(
                                    icon: Icons.person_outline_rounded),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    user.login,
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      color: t.textPrimary,
                                    ),
                                  ),
                                  if (user.name != null)
                                    Text(
                                      user.name!,
                                      style: TextStyle(
                                          fontSize: 12, color: t.textSecondary),
                                    ),
                                ],
                              ),
                            ),
                            Icon(Icons.chevron_right_rounded,
                                color: t.textTertiary),
                          ],
                        ),
                      );
                    },
                  );
                }
                return EmptyState(
                  icon: Icons.search_off_rounded,
                  title: '没有找到「$_submitted」',
                  message: '换个关键词试试。',
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
/// 搜索历史：支持单条删除、多选删除与清空
class _HistoryView extends ConsumerStatefulWidget {
  const _HistoryView({required this.onPick});

  final ValueChanged<String> onPick;

  @override
  ConsumerState<_HistoryView> createState() => _HistoryViewState();
}

class _HistoryViewState extends ConsumerState<_HistoryView> {
  bool _managing = false;
  final Set<String> _selected = <String>{};

  @override
  Widget build(BuildContext context) {
    final AppTokens t = context.tokens;
    final List<String> history = ref.watch(searchHistoryProvider);
    if (history.isEmpty) {
      return const EmptyState(
        icon: Icons.search_rounded,
        title: '输入关键词开始搜索',
        message: '仓库与用户都支持。',
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
          child: Row(
            children: <Widget>[
              Text(
                '搜索历史',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: t.textSecondary,
                ),
              ),
              const Spacer(),
              if (_managing && _selected.isNotEmpty)
                TextButton(
                  onPressed: () async {
                    await ref
                        .read(searchHistoryProvider.notifier)
                        .removeAll(_selected);
                    if (!mounted) return;
                    setState(() {
                      _selected.clear();
                      _managing = false;
                    });
                  },
                  child: Text('删除 ${_selected.length}'),
                ),
              TextButton(
                onPressed: () => setState(() {
                  _managing = !_managing;
                  _selected.clear();
                }),
                child: Text(_managing ? '完成' : '管理'),
              ),
              if (!_managing)
                TextButton(
                  onPressed: () async {
                    final bool ok = await showAppConfirm(
                      context: context,
                      title: '清空搜索历史',
                      message: '将删除全部搜索记录，不可恢复。',
                      confirmLabel: '清空',
                      destructive: true,
                    );
                    if (!ok) return;
                    await ref.read(searchHistoryProvider.notifier).clear();
                  },
                  child: const Text('清空'),
                ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
            itemCount: history.length,
            itemBuilder: (BuildContext context, int index) {
              final String query = history[index];
              final bool checked = _selected.contains(query);
              return ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                leading: _managing
                    ? Checkbox(
                        value: checked,
                        onChanged: (bool? value) => setState(() {
                          if (value == true) {
                            _selected.add(query);
                          } else {
                            _selected.remove(query);
                          }
                        }),
                      )
                    : Icon(Icons.history_rounded, size: 18, color: t.textTertiary),
                title: Text(
                  query,
                  style: TextStyle(fontSize: 14, color: t.textPrimary),
                ),
                trailing: _managing
                    ? null
                    : IconButton(
                        tooltip: '删除',
                        icon: Icon(Icons.close_rounded,
                            size: 18, color: t.textTertiary),
                        onPressed: () =>
                            ref.read(searchHistoryProvider.notifier).remove(query),
                      ),
                onTap: _managing
                    ? () => setState(() {
                          if (checked) {
                            _selected.remove(query);
                          } else {
                            _selected.add(query);
                          }
                        })
                    : () => widget.onPick(query),
              );
            },
          ),
        ),
      ],
    );
  }
}
