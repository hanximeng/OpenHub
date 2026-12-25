class WikiPage {
  const WikiPage({required this.title, required this.path});

  final String title;

  /// 形如 `/owner/repo/wiki/Page-Name`
  final String path;
}
