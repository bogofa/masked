import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;
import '../models/coloring_image.dart';

class ImageCatalogService {
  static const String localAssetJsonPath = 'assets/data/images.json';

  final Map<String, Uint8List> _imageBytesCache = {};

  /// Loads the bundled 100% original, offline-ready Midnight Heroes catalog.
  Future<Map<String, List<ColoringImage>>> fetchCatalog() {
    return loadLocalCatalog();
  }

  Future<Map<String, List<ColoringImage>>> loadLocalCatalog() async {
    final raw = await rootBundle.loadString(localAssetJsonPath);
    return _parseCatalogJson(raw);
  }

  Map<String, List<ColoringImage>> _parseCatalogJson(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) return {};
    final categories = <String, List<ColoringImage>>{};
    for (final entry in decoded.entries) {
      if (entry.value is List) {
        final list = (entry.value as List)
            .whereType<Map<String, dynamic>>()
            .map(ColoringImage.fromJson)
            .where((img) => img.path.isNotEmpty)
            .toList();
        categories[entry.key] = list;
      }
    }
    return categories;
  }

  Future<Uint8List> fetchImageBytes(String imagePath) async {
    final cached = _imageBytesCache[imagePath];
    if (cached != null) return cached;

    if (imagePath.startsWith('assets/')) {
      final data = await rootBundle.load(imagePath);
      final bytes = data.buffer.asUint8List();
      _imageBytesCache[imagePath] = bytes;
      return bytes;
    }

    final response = await http
        .get(Uri.parse(imagePath))
        .timeout(const Duration(seconds: 20));
    if (response.statusCode != 200) {
      throw Exception('Failed to download image (${response.statusCode})');
    }
    final bytes = response.bodyBytes;
    _imageBytesCache[imagePath] = bytes;
    return bytes;
  }
}
