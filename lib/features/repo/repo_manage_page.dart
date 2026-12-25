import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/models/repository.dart';
import '../../state/app_state.dart';
import '../../state/current_user.dart';
import '../../theme/app_tokens.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_card.dart';
import '../../widgets/app_dialog.dart';
import '../../data/models/repo_label.dart';
import '../../services/file_picker_service.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/section_label.dart';
import 'repo_page.dart';

/// 版本库管理：基本信息、上传文件、设置、删除（仅作者可见）
class RepoManagePage extends ConsumerStatefulWidget {
  const RepoManagePage({super.key, required this.owner, required this.name});

  final String owner;
  final String name;

  @override
  ConsumerState<RepoManagePage> createState() => _RepoManagePageState();
}

class _RepoManagePageState extends ConsumerState<RepoManagePage> {
  final TextEditingController _description = TextEditingController();
  final TextEditingController _homepage = TextEditingController();
  final TextEditingController _topics = TextEditingController();
  final TextEditingController _branch = TextEditingController();
  final TextEditingController _path = TextEditingController();
  final TextEditingController _content = TextEditingController();
  final TextEditingController _message = TextEditingController();

  bool _private = false;
  bool _archived = false;
  bool _initialized = false;
  bool _saving = false;
  bool _uploading = false;

  String get _full => '${widget.owner}/${widget.name}';

  @override
  void dispose() {
    for (final TextEditingController c in <TextEditingController>[
      _description,
      _homepage,
      _topics,
      _branch,
      _path,
      _content,
      _message,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void _fill(Repository repo) {
    if (_initialized) return;
    _description.text = repo.description ?? '';
    _homepage.text = repo.homepage ?? '';
    _topics.text = repo.topics.join(', ');
    _branch.text = repo.defaultBranch;
    _private = repo.private;
    _archived = repo.archived;
    _initialized = true;
  }

  Future<void> _saveInfo() async {
    setState(() => _saving = true);
    try {
      await ref.read(apiProvider).updateRepo(
            widget.owner,
            widget.name,
            description: _description.text.trim(),
            homepage: _homepage.text.trim(),
            topics: _topics.text
                .split(',')
                .map((String e) => e.trim())
                .where((String e) => e.isNotEmpty)
                .toList(growable: false),
          );
      ref.invalidate(repoProvider(_full));
      _toast('已保存');
    } catch (error) {
      _toast('保存失败：$error');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _saveSettings() async {
    setState(() => _saving = true);
    try {
      await ref.read(apiProvider).updateRepo(
            widget.owner,
            widget.name,
            isPrivate: _private,
            archived: _archived,
            defaultBranch:
                _branch.text.trim().isEmpty ? null : _branch.text.trim(),
          );
      ref.invalidate(repoProvider(_full));
      _toast('设置已更新');
    } catch (error) {
      _toast('更新失败：$error');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _upload() async {
    final String path = _path.text.trim();
    if (path.isEmpty) {
      _toast('请填写文件路径，例如 docs/note.md');
      return;
    }
    setState(() => _uploading = true);
    try {
      await ref.read(apiProvider).putFile(
            widget.owner,
            widget.name,
            path: path,
            content: _content.text,
            message: _message.text.trim().isEmpty
                ? '通过 OpenHub 上传 $path'
                : _message.text.trim(),
            branch: _branch.text.trim(),
          );
      ref.invalidate(repoContentsProvider(_full));
      _content.clear();
      _path.clear();
      _toast('已提交到 ${_branch.text.trim().isEmpty ? '默认分支' : _branch.text.trim()}');
    } catch (error) {
      _toast('上传失败：$error');
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  /// 选一个本地文件（图片/压缩包等）直接提交到当前路径或文件名
  Future<void> _pickAndUpload() async {
    PickedFile? picked;
    try {
      picked = await FilePickerService.pick();
    } on PlatformException catch (error) {
      _toast('无法打开文件选择器：${error.message ?? error.code}');
      return;
    }
    if (picked == null) return;
    final String path =
        _path.text.trim().isEmpty ? picked.name : _path.text.trim();
    setState(() => _uploading = true);
    try {
      await ref.read(apiProvider).putBinaryFile(
            widget.owner,
            widget.name,
            path: path,
            bytes: picked.bytes,
            message: _message.text.trim().isEmpty
                ? '通过 OpenHub 上传 $path'
                : _message.text.trim(),
            branch: _branch.text.trim(),
          );
      ref.invalidate(repoContentsProvider(_full));
      _toast('已上传 $path（${(picked.size / 1024).toStringAsFixed(1)} KB）');
    } catch (error) {
      _toast('上传失败：$error');
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _delete() async {
    final bool ok = await showAppConfirm(
      context: context,
      title: '删除版本库',
      message: '将永久删除 $_full，包括代码、问题与已发布版本。此操作不可撤销。',
      confirmLabel: '删除',
      destructive: true,
    );
    if (!ok) return;
    try {
      await ref.read(apiProvider).deleteRepo(widget.owner, widget.name);
      if (!mounted) return;
      context.go('/');
      _toast('已删除 $_full');
    } catch (error) {
      _toast('删除失败：$error');
    }
  }

  void _toast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final AppTokens t = context.tokens;
    final AsyncValue<Repository> repo = ref.watch(repoProvider(_full));
    final user = ref.watch(currentUserProvider).value;
    final bool isOwner = user?.login == widget.owner;

    return Scaffold(
      appBar: AppBar(title: Text(isOwner ? '管理版本库' : '版本库')),
      body: repo.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (Object error, StackTrace stack) => EmptyState(
          icon: Icons.cloud_off_rounded,
          title: '加载失败',
          message: '$error',
          actionLabel: '重试',
          onAction: () => ref.invalidate(repoProvider(_full)),
        ),
        data: (Repository data) {
          _fill(data);
          if (!isOwner) {
            return const EmptyState(
              icon: Icons.lock_outline_rounded,
              title: '没有管理权限',
              message: '只有版本库作者可以编辑与设置。',
            );
          }
          return ListView(
            padding: const EdgeInsets.all(AppTokens.pagePadding),
            children: <Widget>[
              const SectionLabel('基本信息'),
              AppCard(
                child: Column(
                  children: <Widget>[
                    _Field(controller: _description, label: '描述', maxLines: 3),
                    const SizedBox(height: 12),
                    _Field(controller: _homepage, label: '主页地址'),
                    const SizedBox(height: 12),
                    _Field(
                      controller: _topics,
                      label: '主题（逗号分隔）',
                      hint: 'flutter, github, client',
                    ),
                    const SizedBox(height: 16),
                    AppButton(
                      label: _saving ? '保存中…' : '保存基本信息',
                      expand: true,
                      onPressed: _saving ? null : _saveInfo,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: AppTokens.sectionGap),
              const SectionLabel('上传文件'),
              AppCard(
                child: Column(
                  children: <Widget>[
                    _Field(controller: _path, label: '文件路径', hint: 'docs/note.md'),
                    const SizedBox(height: 12),
                    _Field(
                      controller: _content,
                      label: '文件内容',
                      maxLines: 8,
                      hint: '文本内容，提交时会写入该路径',
                    ),
                    const SizedBox(height: 12),
                    _Field(controller: _message, label: '提交说明（可选）'),
                    const SizedBox(height: 16),
                    AppButton(
                      label: _uploading ? '提交中…' : '提交文件',
                      kind: AppButtonKind.secondary,
                      expand: true,
                      onPressed: _uploading ? null : _upload,
                    ),
                    const SizedBox(height: 10),
                    AppButton(
                      label: _uploading ? '上传中…' : '选择本地文件上传',
                      kind: AppButtonKind.ghost,
                      expand: true,
                      icon: Icons.upload_file_rounded,
                      onPressed: _uploading ? null : _pickAndUpload,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: AppTokens.sectionGap),
              const SectionLabel('设置'),
              AppCardGroup(
                children: <Widget>[
                  AppCardItem(
                    leadingIcon: Icons.account_tree_outlined,
                    title: '默认分支',
                    subtitle: '重命名或切换默认分支前请确认太分支存在',
                    trailing: SizedBox(
                      width: 130,
                      child: TextField(
                        controller: _branch,
                        textAlign: TextAlign.right,
                        style: const TextStyle(fontSize: 13),
                        decoration:
                            const InputDecoration(isDense: true, hintText: 'main'),
                      ),
                    ),
                  ),
                  AppCardItem(
                    leadingIcon: Icons.lock_outline_rounded,
                    title: '私有版本库',
                    subtitle: _private ? '仅自己与协作者可见' : '所有人可见',
                    trailing: Switch(
                      value: _private,
                      activeThumbColor: t.accent,
                      onChanged: (bool value) =>
                          setState(() => _private = value),
                    ),
                  ),
                  AppCardItem(
                    leadingIcon: Icons.archive_outlined,
                    title: '归档',
                    subtitle: _archived ? '已归档，只读' : '正常可写',
                    trailing: Switch(
                      value: _archived,
                      activeThumbColor: t.accent,
                      onChanged: (bool value) =>
                          setState(() => _archived = value),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              AppButton(
                label: '保存设置',
                expand: true,
                onPressed: _saving ? null : _saveSettings,
              ),

              const SizedBox(height: AppTokens.sectionGap),
              const SectionLabel('标签'),
              _LabelManager(owner: widget.owner, name: widget.name),

              const SizedBox(height: AppTokens.sectionGap),
              const SectionLabel('危险操作'),
              AppButton(
                label: '删除版本库',
                kind: AppButtonKind.danger,
                expand: true,
                icon: Icons.delete_outline_rounded,
                onPressed: _delete,
              ),
              const SizedBox(height: 32),
            ],
          );
        },
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.controller,
    required this.label,
    this.hint,
    this.maxLines = 1,
  });

  final TextEditingController controller;
  final String label;
  final String? hint;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      style: const TextStyle(fontSize: 14),
      decoration: InputDecoration(labelText: label, hintText: hint),
    );
  }
}

/// 版本库标签管理：列出 / 新建 / 删除
class _LabelManager extends ConsumerStatefulWidget {
  const _LabelManager({required this.owner, required this.name});

  final String owner;
  final String name;

  @override
  ConsumerState<_LabelManager> createState() => _LabelManagerState();
}

class _LabelManagerState extends ConsumerState<_LabelManager> {
  late Future<List<RepoLabel>> _future =
      ref.read(apiProvider).repoLabels(widget.owner, widget.name);

  void _reload() {
    setState(() {
      _future = ref.read(apiProvider).repoLabels(widget.owner, widget.name);
    });
  }

  Future<void> _create() async {
    final TextEditingController nameCtrl = TextEditingController();
    final TextEditingController colorCtrl = TextEditingController(text: '2196F3');
    final bool? ok = await showAppDialog<bool>(
      context: context,
      title: '新建标签',
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          TextField(
            controller: nameCtrl,
            decoration: const InputDecoration(labelText: '标签名'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: colorCtrl,
            decoration: const InputDecoration(
              labelText: '颜色（十六进制，不带 #）',
              hintText: '2196F3',
            ),
          ),
        ],
      ),
      actions: <AppDialogAction>[
        AppDialogAction(
          label: '取消',
          onPressed: () => Navigator.of(context).pop(false),
        ),
        AppDialogAction(
          label: '创建',
          primary: true,
          onPressed: () => Navigator.of(context).pop(true),
        ),
      ],
    );
    if (ok != true) return;
    final String label = nameCtrl.text.trim();
    if (label.isEmpty) return;
    try {
      await ref.read(apiProvider).createLabel(
            widget.owner,
            widget.name,
            label: label,
            color: colorCtrl.text.trim(),
          );
      _reload();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('创建失败：$error')));
    }
  }

  Future<void> _delete(RepoLabel label) async {
    final bool ok = await showAppConfirm(
      context: context,
      title: '删除标签',
      message: '将从该版本库删除标签「${label.name}」，已使用该标签的问题会一并移除。',
      confirmLabel: '删除',
      destructive: true,
    );
    if (!ok) return;
    try {
      await ref
          .read(apiProvider)
          .deleteLabel(widget.owner, widget.name, label.name);
      _reload();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('删除失败：$error')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppTokens t = context.tokens;
    return AppCard(
      child: FutureBuilder<List<RepoLabel>>(
        future: _future,
        builder: (BuildContext context,
            AsyncSnapshot<List<RepoLabel>> snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const SizedBox(
              height: 48,
              child: Center(
                child: SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2)),
              ),
            );
          }
          if (snapshot.hasError) {
            return Text(
              '标签加载失败：${snapshot.error}',
              style: TextStyle(fontSize: 13, color: t.textSecondary),
            );
          }
          final List<RepoLabel> labels = snapshot.data ?? const <RepoLabel>[];
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              if (labels.isEmpty)
                Text(
                  '还没有标签',
                  style: TextStyle(fontSize: 13, color: t.textSecondary),
                )
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: <Widget>[
                    for (final RepoLabel label in labels)
                      InputChip(
                        label: Text(label.name),
                        backgroundColor:
                            Color(0xFF000000 | label.colorValue)
                                .withValues(alpha: 0.14),
                        side: BorderSide(color: t.cardBorder, width: t.borderWidth),
                        onDeleted: () => _delete(label),
                        deleteIcon: const Icon(Icons.close_rounded, size: 14),
                      ),
                  ],
                ),
              const SizedBox(height: 10),
              TextButton.icon(
                onPressed: _create,
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('新建标签'),
              ),
            ],
          );
        },
      ),
    );
  }
}
