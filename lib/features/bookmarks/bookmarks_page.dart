import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../state/local_store.dart';
import '../../theme/app_tokens.dart';
import '../../util/format.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_chip.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/app_dialog.dart';

class BookmarksPage extends ConsumerStatefulWidget {
  const BookmarksPage({super.key});

  @override
  ConsumerState<BookmarksPage> createState() => _BookmarksPageState();
}

class _BookmarksPageState extends ConsumerState<BookmarksPage> {
  bool _showTraces = false;
  bool _managing = false;
  final Set<String> _selected = <String>{};

  @override
  Widget build(BuildContext context) {
    final AppTokens t = context.tokens;
    final List<StorageEntry> items =
        ref.watch(_showTraces ? traceProvider : bookmarkProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('书签'),
        actions: <Widget>[
          if (items.isNotEmpty && _managing && _selected.isNotEmpty)
            IconButton(
              tooltip: '删除所选',
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: () async {
                await ref
                    .read((_showTraces
                        ? traceProvider.notifier
                        : bookmarkProvider.notifier))
                    .removeMany(_selected);
                if (!mounted) return;
                setState(() {
                  _selected.clear();
                  _managing = false;
                });
              },
            ),
          if (items.isNotEmpty)
            TextButton(
              onPressed: () => setState(() {
                _managing = !_managing;
                _selected.clear();
              }),
              child: Text(_managing ? '完成' : '管理'),
            ),
          if (items.isNotEmpty && !_managing)
            IconButton(
              tooltip: '清空',
              icon: const Icon(Icons.delete_sweep_outlined),
              onPressed: () async {
                final bool ok = await showAppConfirm(
                  context: context,
                  title: _showTraces ? '清空足迹' : '清空书签',
                  message: '将删除全部记录，不可恢复。',
                  confirmLabel: '清空',
                  destructive: true,
                );
                if (!ok) return;
                await ref
                    .read((_showTraces
                        ? traceProvider.notifier
                        : bookmarkProvider.notifier))
                    .clear();
              },
            ),
        ],
      ),
      body: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Row(
              children: <Widget>[
                AppChip(
                  label: '书签',
                  selected: !_showTraces,
                  onTap: () => setState(() => _showTraces = false),
                ),
                const SizedBox(width: 8),
                AppChip(
                  label: '足迹',
                  selected: _showTraces,
                  onTap: () => setState(() => _showTraces = true),
                ),
              ],
            ),
          ),
          Expanded(
            child: items.isEmpty
                ? EmptyState(
                    icon: Icons.bookmark_border_rounded,
                    title: _showTraces ? '还没有足迹' : '还没有收藏',
                    message: _showTraces
                        ? '打开过的仓库会出现在这里。'
                        : '在版本库页右上角「⋮」里选「加入书签」。',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(AppTokens.pagePadding),
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (BuildContext context, int index) {
                      final StorageEntry entry = items[index];
                      final bool checked =
                          _selected.contains('${entry.kind}|${entry.fullName}');
                      return AppCard(
                        padding: const EdgeInsets.all(12),
                        onTap: _managing
                            ? () => setState(() {
                                  final String key =
                                      '${entry.kind}|${entry.fullName}';
                                  if (checked) {
                                    _selected.remove(key);
                                  } else {
                                    _selected.add(key);
                                  }
                                })
                            : () => context.push(entry.kind == 'user'
                                ? '/user/${entry.fullName}'
                                : '/repo/${entry.loginOrOwner}/${entry.name}'),
                        child: Row(
                          children: <Widget>[
                            if (_managing)
                              Checkbox(
                                value: checked,
                                onChanged: (bool? value) => setState(() {
                                  final String key =
                                      '${entry.kind}|${entry.fullName}';
                                  if (value == true) {
                                    _selected.add(key);
                                  } else {
                                    _selected.remove(key);
                                  }
                                }),
                              )
                            else
                              AppIconBlock(
                                icon: entry.kind == 'user'
                                    ? Icons.person_outline_rounded
                                    : Icons.folder_outlined,
                              ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    entry.fullName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: t.textPrimary,
                                    ),
                                  ),
                                  if (entry.description != null)
                                    Text(
                                      entry.description!,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: t.textSecondary,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            if (_managing)
                              const SizedBox.shrink()
                            else ...<Widget>[
                              Text(
                                formatTimeAgo(entry.time),
                                style: TextStyle(
                                    fontSize: 11, color: t.textTertiary),
                              ),
                              IconButton(
                                tooltip: '删除',
                                icon: Icon(Icons.close_rounded,
                                    size: 16, color: t.textTertiary),
                                onPressed: () => ref
                                    .read((_showTraces
                                        ? traceProvider.notifier
                                        : bookmarkProvider.notifier))
                                    .remove(entry.fullName),
                              ),
                            ],
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
