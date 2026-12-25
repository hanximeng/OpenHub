import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../state/app_state.dart';
import '../../theme/app_tokens.dart';
import '../../widgets/app_button.dart';
import '../../widgets/app_card.dart';
import '../../widgets/section_label.dart';

class NewIssuePage extends ConsumerStatefulWidget {
  const NewIssuePage({super.key, required this.owner, required this.name});

  final String owner;
  final String name;

  @override
  ConsumerState<NewIssuePage> createState() => _NewIssuePageState();
}

class _NewIssuePageState extends ConsumerState<NewIssuePage> {
  final TextEditingController _title = TextEditingController();
  final TextEditingController _body = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final String title = _title.text.trim();
    if (title.isEmpty || _sending) return;
    final bool mock = ref.read(apiProvider).isMock;
    final String? token = ref.read(sessionProvider);
    if ((token == null || token.isEmpty) && !mock) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('需要先登录才能新建 Issue')),
      );
      return;
    }
    setState(() => _sending = true);
    try {
      final issue = await ref.read(apiProvider).createIssue(
            widget.owner,
            widget.name,
            title: title,
            body: _body.text.trim(),
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('已创建 #${issue.number}')),
      );
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _sending = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('创建失败：$error')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppTokens t = context.tokens;
    return Scaffold(
      appBar: AppBar(title: const Text('新建 Issue')),
      body: ListView(
        padding: const EdgeInsets.all(AppTokens.pagePadding),
        children: <Widget>[
          Text(
            '${widget.owner}/${widget.name}',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: t.textTertiary,
            ),
          ),
          const SizedBox(height: AppTokens.sectionGap),
          const SectionLabel('标题'),
          TextField(
            controller: _title,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(hintText: '一句话说明问题'),
          ),
          const SizedBox(height: AppTokens.sectionGap),
          const SectionLabel('描述', hint: '支持 Markdown'),
          TextField(
            controller: _body,
            minLines: 6,
            maxLines: 14,
            decoration: const InputDecoration(
              hintText: '复现步骤 / 实际结果 / 期望结果',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 20),
          AppButton(
            label: _sending ? '提交中…' : '创建 Issue',
            expand: true,
            icon: Icons.add_comment_outlined,
            onPressed: _sending ? null : _submit,
          ),
          const SizedBox(height: 12),
          AppCard(
            compact: true,
            child: Text(
              '写操作会真实发到 GitHub；mock 模式下只在本地模拟。',
              style: TextStyle(fontSize: 12, height: 1.6, color: t.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}
