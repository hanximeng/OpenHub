import 'commit.dart';

class CommitFile {
  const CommitFile({
    required this.filename,
    this.status = 'modified',
    this.additions = 0,
    this.deletions = 0,
    this.patch,
  });

  final String filename;
  final String status;
  final int additions;
  final int deletions;
  final String? patch;

  factory CommitFile.fromJson(Map<String, dynamic> json) => CommitFile(
        filename: json['filename'] as String? ?? '',
        status: json['status'] as String? ?? 'modified',
        additions: (json['additions'] as num?)?.toInt() ?? 0,
        deletions: (json['deletions'] as num?)?.toInt() ?? 0,
        patch: json['patch'] as String?,
      );
}

class CommitDetail {
  const CommitDetail({
    required this.commit,
    this.files = const <CommitFile>[],
    this.additions = 0,
    this.deletions = 0,
    this.htmlUrl,
  });

  final Commit commit;
  final List<CommitFile> files;
  final int additions;
  final int deletions;
  final String? htmlUrl;

  factory CommitDetail.fromJson(Map<String, dynamic> json) {
    final Object? files = json['files'];
    final Object? stats = json['stats'];
    return CommitDetail(
      commit: Commit.fromJson(json),
      files: files is List
          ? files
              .whereType<Map<String, dynamic>>()
              .map(CommitFile.fromJson)
              .toList(growable: false)
          : const <CommitFile>[],
      additions: stats is Map ? (stats['additions'] as num?)?.toInt() ?? 0 : 0,
      deletions: stats is Map ? (stats['deletions'] as num?)?.toInt() ?? 0 : 0,
      htmlUrl: json['html_url'] as String?,
    );
  }
}
