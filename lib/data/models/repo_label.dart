class RepoLabel {
  const RepoLabel({required this.name, this.color = 'ededed'});

  final String name;
  final String color;

  factory RepoLabel.fromJson(Map<String, dynamic> json) => RepoLabel(
        name: json['name'] as String? ?? '',
        color: json['color'] as String? ?? 'ededed',
      );

  int get colorValue => int.tryParse(color, radix: 16) ?? 0xededed;
}
