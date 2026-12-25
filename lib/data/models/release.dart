class ReleaseAsset {
  const ReleaseAsset({
    required this.name,
    required this.downloadUrl,
    this.size = 0,
    this.contentType,
  });

  final String name;
  final String downloadUrl;
  final int size;
  final String? contentType;

  String get sizeText {
    if (size >= 1024 * 1024) {
      return '${(size / 1024 / 1024).toStringAsFixed(1)} MB';
    }
    if (size >= 1024) return '${(size / 1024).toStringAsFixed(0)} KB';
    return '$size B';
  }

  factory ReleaseAsset.fromJson(Map<String, dynamic> json) {
    return ReleaseAsset(
      name: json['name'] as String? ?? '',
      downloadUrl: json['browser_download_url'] as String? ?? '',
      size: (json['size'] as num?)?.toInt() ?? 0,
      contentType: json['content_type'] as String?,
    );
  }
}

class Release {
  const Release({
    required this.tagName,
    this.name,
    this.body,
    this.publishedAt,
    this.prerelease = false,
    this.draft = false,
    this.assets = const <ReleaseAsset>[],
    this.htmlUrl,
  });

  final String tagName;
  final String? name;
  final String? body;
  final DateTime? publishedAt;
  final bool prerelease;
  final bool draft;
  final List<ReleaseAsset> assets;
  final String? htmlUrl;

  factory Release.fromJson(Map<String, dynamic> json) {
    final Object? assets = json['assets'];
    return Release(
      tagName: json['tag_name'] as String? ?? '',
      name: json['name'] as String?,
      body: json['body'] as String?,
      publishedAt: DateTime.tryParse('${json['published_at'] ?? ''}'),
      prerelease: json['prerelease'] as bool? ?? false,
      draft: json['draft'] as bool? ?? false,
      htmlUrl: json['html_url'] as String?,
      assets: assets is List
          ? assets
              .whereType<Map<String, dynamic>>()
              .map(ReleaseAsset.fromJson)
              .toList(growable: false)
          : const <ReleaseAsset>[],
    );
  }
}
