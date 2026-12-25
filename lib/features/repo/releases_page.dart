import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/models/release.dart';
import '../../state/app_state.dart';
import '../../theme/app_tokens.dart';
import '../../util/format.dart';
import '../../widgets/app_chip.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_card.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/section_label.dart';
import '../../services/download_service.dart';

final releasesProvider = FutureProvider.family<List<Release>, String>(
  (Ref ref, String full) {
    final List<String> parts = full.split('/');
    return ref.watch(apiProvider).releases(parts.first, parts.last);
  },
);

/// 全部 Release
class ReleasesPage extends ConsumerWidget {
  const ReleasesPage({super.key, required this.owner, required this.name});

  final String owner;
  final String name;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppTokens t = context.tokens;
    final AsyncValue<List<Release>> releases =
        ref.watch(releasesProvider('$owner/$name'));
    return Scaffold(
      appBar: AppBar(title: const Text('Releases')),
      body: releases.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (Object error, StackTrace stack) => EmptyState(
          icon: Icons.local_offer_outlined,
          title: 'Release 加载失败',
          message: '$error',
          actionLabel: '重试',
          onAction: () => ref.invalidate(releasesProvider('$owner/$name')),
        ),
        data: (List<Release> list) {
          if (list.isEmpty) {
            return const EmptyState(
              icon: Icons.local_offer_outlined,
              title: '还没有 Release',
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(AppTokens.pagePadding),
            itemCount: list.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (BuildContext context, int index) {
              final Release release = list[index];
              return AppCard(
                onTap: () => context.push(
                  '/repo/$owner/$name/releases/${Uri.encodeComponent(release.tagName)}',
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            release.name?.isNotEmpty == true
                                ? release.name!
                                : release.tagName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: t.textPrimary,
                            ),
                          ),
                        ),
                        if (release.prerelease)
                          const AppBadge(
                              label: 'pre', color: Color(0xFFB5831F)),
                        const SizedBox(width: 4),
                        Icon(Icons.chevron_right_rounded,
                            size: 18, color: t.textTertiary),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${release.tagName} · ${formatTimeAgo(release.publishedAt)}'
                      '${release.assets.isEmpty ? '' : ' · ${release.assets.length} 个文件'}',
                      style: TextStyle(fontSize: 11, color: t.textTertiary),
                    ),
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

/// Release 详情：说明（Markdown）+ 资产下载
class ReleaseDetailPage extends ConsumerWidget {
  const ReleaseDetailPage({
    super.key,
    required this.owner,
    required this.name,
    required this.tag,
  });

  final String owner;
  final String name;
  final String tag;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppTokens t = context.tokens;
    final AsyncValue<List<Release>> releases =
        ref.watch(releasesProvider('$owner/$name'));
    return Scaffold(
      appBar: AppBar(title: Text(tag)),
      body: releases.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (Object error, StackTrace stack) => EmptyState(
          icon: Icons.local_offer_outlined,
          title: '加载失败',
          message: '$error',
        ),
        data: (List<Release> list) {
          final Release? release = list
              .where((Release item) => item.tagName == tag)
              .cast<Release?>()
              .firstWhere((Release? item) => true, orElse: () => null);
          if (release == null) {
            return const EmptyState(
              icon: Icons.local_offer_outlined,
              title: '找不到这个 Release',
            );
          }
          return ListView(
            padding: const EdgeInsets.all(AppTokens.pagePadding),
            children: <Widget>[
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            release.name?.isNotEmpty == true
                                ? release.name!
                                : release.tagName,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: t.textPrimary,
                            ),
                          ),
                        ),
                        if (release.prerelease)
                          const AppBadge(
                              label: 'pre-release', color: Color(0xFFB5831F)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${release.tagName} · ${formatTimeAgo(release.publishedAt)}',
                      style: TextStyle(fontSize: 11, color: t.textTertiary),
                    ),
                    if (release.htmlUrl != null) ...<Widget>[
                      const SizedBox(height: 12),
                      AppButton(
                        label: '在浏览器中打开',
                        kind: AppButtonKind.secondary,
                        icon: Icons.open_in_new_rounded,
                        onPressed: () => launchUrl(
                          Uri.parse(release.htmlUrl!),
                          mode: LaunchMode.externalApplication,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if ((release.body ?? '').trim().isNotEmpty) ...<Widget>[
                const SizedBox(height: AppTokens.sectionGap),
                const SectionLabel('更新说明'),
                AppCard(
                  child: MarkdownBody(
                    data: release.body!,
                    styleSheet: MarkdownStyleSheet(
                      p: TextStyle(
                          fontSize: 14, height: 1.7, color: t.textPrimary),
                      h1: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: t.textPrimary),
                      h2: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                          color: t.textPrimary),
                      code: TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12.5,
                        color: t.textPrimary,
                        backgroundColor: t.fieldFill,
                      ),
                      blockSpacing: 10,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: AppTokens.sectionGap),
              SectionLabel('附件', hint: '${release.assets.length} 个'),
              if (release.assets.isEmpty)
                AppCard(
                  child: Text(
                    '这个 Release 没有上传附件（GitHub 只会自动附带源码 zip / tar.gz）。',
                    style:
                        TextStyle(fontSize: 13, color: t.textSecondary),
                  ),
                )
              else
                AppCardGroup(
                  children: <Widget>[
                    for (final ReleaseAsset asset in release.assets)
                      AppCardItem(
                        leadingIcon: Icons.download_rounded,
                        title: asset.name,
                        subtitle: asset.sizeText,
                        trailing: Icon(Icons.open_in_new_rounded,
                            size: 18, color: t.textTertiary),
                        onTap: () async {
                          final String message = await DownloadService.enqueue(
                            url: asset.downloadUrl,
                            fileName: asset.name,
                            mirrorBase: ref.read(settingsProvider).useMirror
                                ? ref.read(settingsProvider).mirrorBase
                                : null,
                            useSystemDownloader:
                                ref.read(settingsProvider).useSystemDownloader,
                          );
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context)
                              .showSnackBar(SnackBar(content: Text(message)));
                        },
                      ),
                  ],
                ),
            ],
          );
        },
      ),
    );
  }
}
