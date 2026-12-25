import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/models/repo_content.dart';
import '../../state/app_state.dart';
import '../../theme/app_tokens.dart';
import '../../widgets/app_card.dart';
import '../../widgets/empty_state.dart';

class FilesArgs {
  const FilesArgs(this.owner, this.name, this.path);

  final String owner;
  final String name;
  final String path;

  @override
  bool operator ==(Object other) =>
      other is FilesArgs &&
      other.owner == owner &&
      other.name == name &&
      other.path == path;

  @override
  int get hashCode => Object.hash(owner, name, path);

  String get full => '$owner/$name';
}

final filesProvider = FutureProvider.family<List<RepoContent>, FilesArgs>(
  (Ref ref, FilesArgs args) => ref
      .watch(apiProvider)
      .contents(args.owner, args.name, path: args.path.isEmpty ? null : args.path),
);

/// 目录浏览：文件夹可继续点进去，文件进入代码查看页。
class FilesPage extends ConsumerWidget {
  const FilesPage({super.key, required this.args});

  final FilesArgs args;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppTokens t = context.tokens;
    final AsyncValue<List<RepoContent>> items = ref.watch(filesProvider(args));
    final String title = args.path.isEmpty
        ? args.name
        : args.path.split('/').last;
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: <Widget>[
          IconButton(
            tooltip: '复制路径',
            icon: const Icon(Icons.content_copy_rounded, size: 20),
            onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(args.path.isEmpty ? args.full : args.path)),
            ),
          ),
        ],
      ),
      body: items.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (Object error, StackTrace stack) => EmptyState(
          icon: Icons.folder_off_outlined,
          title: '目录加载失败',
          message: '$error',
          actionLabel: '重试',
          onAction: () => ref.invalidate(filesProvider(args)),
        ),
        data: (List<RepoContent> list) {
          if (list.isEmpty) {
            return const EmptyState(
              icon: Icons.folder_open_rounded,
              title: '这里是空目录',
            );
          }
          final List<RepoContent> sorted = <RepoContent>[...list]
            ..sort((RepoContent a, RepoContent b) {
              if (a.isDir != b.isDir) return a.isDir ? -1 : 1;
              return a.name.toLowerCase().compareTo(b.name.toLowerCase());
            });
          return ListView.separated(
            padding: const EdgeInsets.all(AppTokens.pagePadding),
            itemCount: sorted.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (BuildContext context, int index) {
              final RepoContent item = sorted[index];
              return AppCard(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                onTap: () {
                  if (item.isDir) {
                    context.push(
                      '/repo/${args.owner}/${args.name}/files'
                      '?path=${Uri.encodeComponent(item.path)}',
                    );
                  } else {
                    context.push(
                      '/blob/${args.owner}/${args.name}'
                      '?path=${Uri.encodeComponent(item.path)}',
                    );
                  }
                },
                child: Row(
                  children: <Widget>[
                    Icon(
                      item.isDir
                          ? Icons.folder_rounded
                          : Icons.insert_drive_file_outlined,
                      size: 20,
                      color: item.isDir ? t.accent : t.textSecondary,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        item.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight:
                              item.isDir ? FontWeight.w600 : FontWeight.w400,
                          color: t.textPrimary,
                        ),
                      ),
                    ),
                    Text(
                      item.isDir ? '' : '${item.size} B',
                      style: TextStyle(fontSize: 11, color: t.textTertiary),
                    ),
                    Icon(Icons.chevron_right_rounded,
                        size: 18, color: t.textTertiary),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
