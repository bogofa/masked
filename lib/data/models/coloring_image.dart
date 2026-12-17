class ColoringImage {
  const ColoringImage({
    required this.name,
    required this.path,
    this.subcategory = '',
  });

  final String name;
  final String path;
  final String subcategory;

  String get id {
    if (path.isEmpty) return name;
    final uri = Uri.tryParse(path);
    final segments = uri?.pathSegments ?? const <String>[];
    final last = segments.isNotEmpty ? segments.last : path;
    final clean = last
        .replaceAll('.png', '')
        .replaceAll('.jpg', '')
        .replaceAll('.jpeg', '')
        .replaceAll(RegExp(r'[^a-zA-Z0-9_\-]'), '_');
    return clean.isEmpty ? path.hashCode.toString() : clean;
  }

  factory ColoringImage.fromJson(Map<String, dynamic> json) {
    return ColoringImage(
      name: (json['bgImageName'] as String?) ?? 'Coloring_Page',
      path: (json['bgImagePath'] as String?) ?? '',
      subcategory: ((json['subcategory'] as String?) ?? '').trim(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'bgImageName': name,
      'bgImagePath': path,
      'subcategory': subcategory,
    };
  }
}

enum ColoringMode {
  easy(1, 'easy', 'Classic Easy'),
  hard(2, 'hard', 'Classic Hard'),
  number(3, 'number', 'Color By Number');

  const ColoringMode(this.typeId, this.keyName, this.title);

  final int typeId;
  final String keyName;
  final String title;
}
