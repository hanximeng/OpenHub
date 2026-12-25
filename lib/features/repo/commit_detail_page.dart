import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/models/commit_detail.dart';
import '../../state/app_state.dart';
import '../../theme/app_tokens.dart';
import '../../util/format.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_chip.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/section_label.dart';

class CommitArgs {
  const CommitArgs(this.owner, this.name, this.sha);

  final String owner;
  final String name;
  final String sha;

  @override
  bool operator ==(Object other) =>
      other is CommitArgs &&
      other.owner == owner &&
      other.name == name &&
      other.sha == sha;

  @override
  int get hashCode => Object.hash(owner, name, sha);
}

final commitDetailProvider =
    FutureProvider.family<CommitDetail, CommitArgs>((Ref ref, CommitArgs args) {
  return ref
      .watch(apiProvider)
      .commitDetail(args.owner, args.name, args.sha);
});

/// 提交详情：说明 + 统计 + 文件 diff
class CommitDetailPage extends ConsumerWidget {
  const CommitDetailPage({super.key, required this.args});

  final CommitArgs args;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppTokens t = context.tokens;
    final AsyncValue<CommitDetail> detail = ref.watch(commitDetailProvider(args));
    return Scaffold(
      appBar: AppBar(
        title: Text(args.sha.length > 7 ? args.sha.substring(0, 7) : args.sha),
      ),
      body: detail.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (Object error, StackTrace stack) => EmptyState(
          icon: Icons.commit_rounded,
          title: '提交加载失败',
          message: '$error',
          actionLabel: '重试',
          onAction: () => ref.invalidate(commitDetailProvider(args)),
        ),
        data: (CommitDetail data) => ListView(
          padding: const EdgeInsets.all(AppTokens.pagePadding),
          children: <Widget>[
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    data.commit.message,
                    style: TextStyle(
                      fontSize: 16,
                      height: 1.45,
                      fontWeight: FontWeight.w600,
                      color: t.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: <Widget>[
                      AppChip(label: data.commit.shortSha),
                      if (data.commit.authorLogin != null)
                        AppChip(label: data.commit.authorLogin!),
                      AppChip(label: formatTimeAgo(data.commit.date)),
                      AppBadge(
                        label: '+${data.additions} / -${data.deletions}',
                        color: t.success,
                      ),
                    ],
                  ),
                  if (data.htmlUrl != null) ...<Widget>[
                    const SizedBox(height: 10),
                    TextButton.icon(
                      onPressed: () => launchUrl(
                        Uri.parse(data.htmlUrl!),
                        mode: LaunchMode.externalApplication,
                      ),
                      icon: const Icon(Icons.open_in_new_rounded, size: 16),
                      label: const Text('在 GitHub 查看'),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: AppTokens.sectionGap),
            SectionLabel('改动文件', hint: '${data.files.length} 个'),
            if (data.files.isEmpty)
              AppCard(
                child: Text(
                  'GitHub 没有返回 diff（文件过大或为二进制）。',
                  style: TextStyle(fontSize: 13, color: t.textSecondary),
                ),
              )
            else
              for (final CommitFile file in data.files) ...<Widget>[
                AppCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Icon(
                            file.status == 'added'
                                ? Icons.add_circle_outline_rounded
                                : file.status == 'removed'
                                    ? Icons.remove_circle_outline_rounded
                                    : Icons.edit_outlined,
                            size: 16,
                            color: file.status == 'added'
                                ? t.success
                                : file.status == 'removed'
                                    ? t.danger
                                    : t.textSecondary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              file.filename,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: t.textPrimary,
                              ),
                            ),
                          ),
                          Text(
                            '+${file.additions} -${file.deletions}',
                            style: TextStyle(fontSize: 11, color: t.textTertiary),
                          ),
                        ],
                      ),
                      if (file.patch != null) ...<Widget>[
                        const SizedBox(height: 10),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: t.fieldFill,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                for (final String line
                                    in file.patch!.split('\n'))
                                  Text(
                                    line.isEmpty ? ' ' : line,
                                    style: TextStyle(
                                      fontFamily: 'monospace',
                                      fontSize: 11.5,
                                      height: 1.45,
                                      color: line.startsWith('+')
                                          ? t.success
                                          : line.startsWith('-')
                                              ? t.danger
                                              : line.startsWith('@@')
                                                  ? t.accent
                                                  : t.textSecondary,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 10),
              ],
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}
