import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/models/wiki_page.dart';
import '../../state/app_state.dart';
import '../../theme/app_tokens.dart';
import '../../widgets/app_card.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/markdown_view.dart';
import 'package:url_launcher/url_launcher.dart';

final wikiPagesProvider = FutureProvider.family<List<WikiPage>, String>(
  (Ref ref, String full) {
    final List<String> parts = full.split('/');
    return ref.watch(apiProvider).wikiPages(parts.first, parts.last);
  },
);

final wikiContentProvider = FutureProvider.family<String, String>(
  (Ref ref, String key) {
    // key = owner/name/slug
    final List<String> parts = key.split('/');
    if (parts.length < 3) return Future<String>.value('');
    return ref
        .watch(apiProvider)
        .wikiMarkdown(parts[0], parts[1], parts.sublist(2).join('/'));
  },
);

/// Wiki 页面列表
class RepoWikiPage extends ConsumerWidget {
  const RepoWikiPage({super.key, required this.owner, required this.name});

  final String owner;
  final String name;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppTokens t = context.tokens;
    final AsyncValue<List<WikiPage>> pages =
        ref.watch(wikiPagesProvider('$owner/$name'));
    return Scaffold(
      appBar: AppBar(title: const Text('Wiki')),
      body: pages.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (Object error, StackTrace stack) => EmptyState(
          icon: Icons.cloud_off_rounded,
          title: 'Wiki 读取失败',
          message: 'GitHub 没有提供 Wiki 接口，这里是抓取网页；网络受限时会失败。可以改用浏览器打开。',
          actionLabel: '在浏览器打开',
          onAction: () => launchUrl(
            Uri.parse('https://github.com/$owner/$name/wiki'),
            mode: LaunchMode.externalApplication,
          ),
        ),
        data: (List<WikiPage> list) {
          if (list.isEmpty) {
            return const EmptyState(
              icon: Icons.menu_book_outlined,
              title: '这个版本库还没有 Wiki',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(AppTokens.pagePadding),
            itemCount: list.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (BuildContext context, int index) {
              final WikiPage page = list[index];
              final String slug =
                  page.path.split('/wiki/').last;
              return AppCard(
                padding: const EdgeInsets.all(12),
                onTap: () => context.push(
                    '/repo/$owner/$name/wiki/${Uri.encodeComponent(slug)}'),
                child: Row(
                  children: <Widget>[
                    AppIconBlock(icon: Icons.menu_book_outlined),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        page.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: t.textPrimary,
                        ),
                      ),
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

/// Wiki 单页（抓正文后按 Markdown 渲染）
class WikiArticlePage extends ConsumerWidget {
  const WikiArticlePage({
    super.key,
    required this.owner,
    required this.name,
    required this.slug,
  });

  final String owner;
  final String name;
  final String slug;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final String key = '$owner/$name/$slug';
    final AsyncValue<String> content = ref.watch(wikiContentProvider(key));
    return Scaffold(
      appBar: AppBar(title: Text(slug.replaceAll('-', ' '))),
      body: content.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (Object error, StackTrace stack) => EmptyState(
          icon: Icons.cloud_off_rounded,
          title: '页面加载失败',
          message: '$error',
          actionLabel: '重试',
          onAction: () => ref.invalidate(wikiContentProvider(key)),
        ),
        data: (String markdown) => SingleChildScrollView(
          padding: const EdgeInsets.all(AppTokens.pagePadding),
          child: AppCard(
            child: markdown.trim().isEmpty
                ? Text(
                    '这一页没有可显示的正文。',
                    style: TextStyle(
                        fontSize: 13, color: context.tokens.textSecondary),
                  )
                : MarkdownView(data: markdown),
          ),
        ),
      ),
    );
  }
}
