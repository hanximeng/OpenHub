/// 仓库文件树里的一项（GitHub Contents API）。
class RepoContent {
  const RepoContent({
    required this.name,
    required this.path,
    required this.type,
    this.size = 0,
  });

  final String name;
  final String path;
  final String type;
  final int size;

  bool get isDir => type == 'dir';

  factory RepoContent.fromJson(Map<String, dynamic> json) {
    return RepoContent(
      name: json['name'] as String? ?? '',
      path: json['path'] as String? ?? '',
      type: json['type'] as String? ?? 'file',
      size: (json['size'] as num?)?.toInt() ?? 0,
    );
  }
}
