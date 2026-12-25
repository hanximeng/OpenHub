import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/issue.dart';
import '../../data/models/issue_comment.dart';
import '../../data/models/repo_label.dart';
import '../../state/app_state.dart';
import '../../state/current_user.dart';
import '../../widgets/app_dialog.dart';
import '../../theme/app_tokens.dart';
import '../../util/format.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_avatar.dart';
import '../../widgets/markdown_view.dart';
import '../../widgets/app_chip.dart';
import '../../widgets/empty_state.dart';

class IssueArgs {
  const IssueArgs(this.owner, this.name, this.number);

  final String owner;
  final String name;
  final int number;

  @override
  bool operator ==(Object other) =>
      other is IssueArgs &&
      other.owner == owner &&
      other.name == name &&
      other.number == number;

  @override
  int get hashCode => Object.hash(owner, name, number);
}

final issueProvider = FutureProvider.family<Issue, IssueArgs>(
    (Ref ref, IssueArgs args) =>
        ref.watch(apiProvider).issue(args.owner, args.name, args.number));

final issueCommentsProvider = FutureProvider.family<List<IssueComment>, IssueArgs>(
    (Ref ref, IssueArgs args) => ref
        .watch(apiProvider)
        .issueComments(args.owner, args.name, args.number));

class IssuePage extends ConsumerWidget {
  const IssuePage({super.key, required this.args});

  final IssueArgs args;

  Future<void> _composeComment(BuildContext context, WidgetRef ref) async {
    final String? body = await _composeSheet(context, title: '写评论');
    if (body == null || body.trim().isEmpty) return;
    try {
      await ref.read(apiProvider).addIssueComment(
            args.owner,
            args.name,
            args.number,
            body.trim(),
          );
      ref.invalidate(issueCommentsProvider(args));
      ref.invalidate(issueProvider(args));
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('发表失败：$error')),
      );
    }
  }

  Future<String?> _composeSheet(BuildContext context,
      {required String title, String initial = ''}) async {
    final TextEditingController controller =
        TextEditingController(text: initial);
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (BuildContext context) {
        bool preview = false;
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setLocal) => Padding(
            padding: EdgeInsets.only(
              left: AppTokens.pagePadding,
              right: AppTokens.pagePadding,
              top: 16,
              bottom: MediaQuery.of(context).viewInsets.bottom + 16,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Text(
                      title,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w600),
                    ),
                    const Spacer(),
                    SegmentedButton<bool>(
                      style: const ButtonStyle(
                        visualDensity: VisualDensity.compact,
                        textStyle:
                            WidgetStatePropertyAll<TextStyle>(
                                TextStyle(fontSize: 12)),
                      ),
                      segments: const <ButtonSegment<bool>>[
                        ButtonSegment<bool>(value: false, label: Text('写')),
                        ButtonSegment<bool>(value: true, label: Text('预览')),
                      ],
                      selected: <bool>{preview},
                      onSelectionChanged: (Set<bool> value) =>
                          setLocal(() => preview = value.first),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (preview)
                  Container(
                    width: double.infinity,
                    constraints: const BoxConstraints(maxHeight: 260),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: context.tokens.fieldFill,
                      borderRadius:
                          BorderRadius.circular(context.tokens.fieldRadius),
                    ),
                    child: SingleChildScrollView(
                      child: controller.text.trim().isEmpty
                          ? Text(
                              '没有内容可预览',
                              style: TextStyle(
                                  fontSize: 13,
                                  color: context.tokens.textSecondary),
                            )
                          : MarkdownView(
                              data: controller.text,
                              showSourceToggle: false,
                              repoFullName: '${args.owner}/${args.name}',
                            ),
                    ),
                  )
                else
                  TextField(
                    controller: controller,
                    maxLines: 8,
                    minLines: 4,
                    autofocus: true,
                    onChanged: (_) => setLocal(() {}),
                    decoration: const InputDecoration(hintText: '支持 Markdown'),
                  ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () =>
                        Navigator.of(context).pop(controller.text),
                    child: const Text('发送'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _editComment(BuildContext context, WidgetRef ref,
      IssueArgs args, IssueComment comment) async {
    final String? body =
        await _composeSheet(context, title: '编辑评论', initial: comment.body);
    if (body == null || body.trim().isEmpty) return;
    try {
      await ref
          .read(apiProvider)
          .editComment(args.owner, args.name, comment.id, body.trim());
      ref.invalidate(issueCommentsProvider(args));
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('编辑失败：$error')),
      );
    }
  }

  Future<void> _deleteComment(BuildContext context, WidgetRef ref,
      IssueArgs args, IssueComment comment) async {
    final bool ok = await showAppConfirm(
      context: context,
      title: '删除评论',
      message: '删除后不可恢复。',
      confirmLabel: '删除',
      destructive: true,
    );
    if (!ok) return;
    try {
      await ref
          .read(apiProvider)
          .deleteComment(args.owner, args.name, comment.id);
      ref.invalidate(issueCommentsProvider(args));
      ref.invalidate(issueProvider(args));
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('删除失败：$error')),
      );
    }
  }

  /// 标签管理：勾选后整体替换该问题的标签
  Future<void> _manageLabels(
      BuildContext context, WidgetRef ref, Issue issue) async {
    final List<RepoLabel> all = await ref
        .read(apiProvider)
        .repoLabels(args.owner, args.name);
    if (!context.mounted) return;
    final Set<String> selected =
        issue.labels.map((IssueLabel e) => e.name).toSet();
    final Set<String>? result = await showModalBottomSheet<Set<String>>(
      context: context,
      isScrollControlled: true,
      builder: (BuildContext context) => StatefulBuilder(
        builder: (BuildContext context, StateSetter setLocal) {
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  const Text('标签',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 8),
                  if (all.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Text('这个版本库还没有标签'),
                    )
                  else
                    Flexible(
                      child: SingleChildScrollView(
                        child: Column(
                          children: <Widget>[
                            for (final RepoLabel label in all)
                              CheckboxListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                value: selected.contains(label.name),
                                title: Text(label.name),
                                onChanged: (bool? value) {
                                  setLocal(() {
                                    if (value == true) {
                                      selected.add(label.name);
                                    } else {
                                      selected.remove(label.name);
                                    }
                                  });
                                },
                              ),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () =>
                          Navigator.of(context).pop(<String>{...selected}),
                      child: const Text('保存标签'),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    if (result == null) return;
    try {
      await ref.read(apiProvider).setIssueLabels(
            args.owner,
            args.name,
            args.number,
            result.toList(growable: false),
          );
      ref.invalidate(issueProvider(args));
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('标签保存失败：$error')),
      );
    }
  }


  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppTokens t = context.tokens;
    final AsyncValue<Issue> issue = ref.watch(issueProvider(args));
    return Scaffold(
      appBar: AppBar(
        title: Text('#${args.number}'),
        actions: <Widget>[
          ref.watch(issueProvider(args)).when(
                loading: () => const SizedBox.shrink(),
                error: (_, __) => const SizedBox.shrink(),
                data: (Issue issue) => IconButton(
                  tooltip: issue.state == 'open' ? '关闭问题' : '重新开启',
                  icon: Icon(
                    issue.state == 'open'
                        ? Icons.check_circle_outline_rounded
                        : Icons.refresh_rounded,
                  ),
                  onPressed: () async {
                    try {
                      await ref.read(apiProvider).setIssueState(
                            args.owner,
                            args.name,
                            args.number,
                            issue.state != 'open',
                          );
                      ref.invalidate(issueProvider(args));
                    } catch (error) {
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('操作失败：$error')),
                      );
                    }
                  },
                ),
              ),
          ref.watch(issueProvider(args)).when(
                loading: () => const SizedBox.shrink(),
                error: (_, __) => const SizedBox.shrink(),
                data: (Issue issue) => IconButton(
                  tooltip: '标签',
                  icon: const Icon(Icons.label_outline_rounded),
                  onPressed: () => _manageLabels(context, ref, issue),
                ),
              ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _composeComment(context, ref),
        backgroundColor: t.accent,
        foregroundColor: t.onAccent,
        icon: const Icon(Icons.mode_comment_outlined, size: 18),
        label: const Text('评论'),
      ),
      body: issue.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (Object error, StackTrace stack) => EmptyState(
          icon: Icons.error_outline_rounded,
          title: 'Issue 加载失败',
          message: '$error',
          actionLabel: '重试',
          onAction: () => ref.invalidate(issueProvider(args)),
        ),
        data: (Issue data) => ListView(
          padding: const EdgeInsets.all(AppTokens.pagePadding),
          children: <Widget>[
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      AppBadge(
                        label: data.state == 'open' ? 'open' : 'closed',
                        color: data.state == 'open' ? t.success : t.textSecondary,
                        icon: data.state == 'open'
                            ? Icons.error_outline_rounded
                            : Icons.check_circle_outline_rounded,
                      ),
                      if (data.isPullRequest) ...<Widget>[
                        const SizedBox(width: 8),
                        const AppBadge(label: 'PR', icon: Icons.merge_rounded),
                      ],
                      const Spacer(),
                      Text(
                        formatTimeAgo(data.createdAt),
                        style: TextStyle(fontSize: 11, color: t.textTertiary),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    data.title,
                    style: TextStyle(
                      fontSize: 18,
                      height: 1.35,
                      fontWeight: FontWeight.w700,
                      color: t.textPrimary,
                    ),
                  ),
                  if (data.labels.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: <Widget>[
                        for (final IssueLabel label in data.labels)
                          AppChip(label: label.name),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      AppAvatar(
                        url: data.user?.avatarUrl,
                        login: data.user?.login ?? '',
                        size: 28,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        data.user?.login ?? 'unknown',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: t.textPrimary,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '${data.comments} 条评论',
                        style: TextStyle(fontSize: 11, color: t.textTertiary),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (data.body == null || data.body!.trim().isEmpty)
                    Text(
                      '（没有描述）',
                      style: TextStyle(fontSize: 13, color: t.textSecondary),
                    )
                  else
                    MarkdownView(data: data.body!),
                ],
              ),
            ),
            const SizedBox(height: 16),
            ref.watch(issueCommentsProvider(args)).when(
                  loading: () => const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Center(
                      child: SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                  ),
                  error: (Object e, StackTrace s) => AppCard(
                    child: Text('评论加载失败：$e',
                        style: TextStyle(fontSize: 13, color: t.textSecondary)),
                  ),
                  data: (List<IssueComment> comments) {
                    if (comments.isEmpty) {
                      return AppCard(
                        child: Text('还没有评论',
                            style: TextStyle(
                                fontSize: 13, color: t.textSecondary)),
                      );
                    }
                    return Column(
                      children: <Widget>[
                        for (final IssueComment comment in comments) ...<Widget>[
                          AppCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Row(
                                  children: <Widget>[
                                    AppAvatar(
                                      url: comment.user?.avatarUrl,
                                      login: comment.user?.login ?? '',
                                      size: 24,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      comment.user?.login ?? 'unknown',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: t.textPrimary,
                                      ),
                                    ),
                                    const Spacer(),
                                    Text(
                                      formatTimeAgo(comment.createdAt),
                                      style: TextStyle(
                                          fontSize: 11, color: t.textTertiary),
                                    ),
                                    if (ref.watch(currentUserProvider).value?.login ==
                                        comment.user?.login) ...<Widget>[
                                      const SizedBox(width: 4),
                                      PopupMenuButton<String>(
                                        tooltip: '评论操作',
                                        padding: EdgeInsets.zero,
                                        iconSize: 16,
                                        icon: Icon(Icons.more_horiz_rounded,
                                            color: t.textTertiary),
                                        onSelected: (String value) async {
                                          if (value == 'edit') {
                                            await _editComment(
                                                context, ref, args, comment);
                                          } else if (value == 'delete') {
                                            await _deleteComment(
                                                context, ref, args, comment);
                                          }
                                        },
                                        itemBuilder: (BuildContext context) =>
                                            <PopupMenuEntry<String>>[
                                          const PopupMenuItem<String>(
                                            value: 'edit',
                                            child: Text('编辑评论'),
                                          ),
                                          const PopupMenuItem<String>(
                                            value: 'delete',
                                            child: Text('删除评论'),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 10),
                                MarkdownView(data: comment.body),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],
                      ],
                    );
                  },
                ),
          ],
        ),
      ),
    );
  }
}
