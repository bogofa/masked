import 'dart:convert';
import 'dart:typed_data';
import '../models/coloring_image.dart';
import '../models/saved_artwork.dart';
import '../services/image_catalog_service.dart';
import '../services/local_storage_service.dart';
import '../services/preferences_service.dart';

class ColoringRepository {
  ColoringRepository({
    ImageCatalogService? catalogService,
    LocalStorageService? storageService,
    PreferencesService? preferencesService,
  })  : _catalogService = catalogService ?? ImageCatalogService(),
        _storageService = storageService ?? LocalStorageService(),
        _preferencesService = preferencesService ?? PreferencesService();

  final ImageCatalogService _catalogService;
  final LocalStorageService _storageService;
  final PreferencesService _preferencesService;

  Map<String, List<ColoringImage>>? _cachedCatalog;

  Future<bool> isFirstTime() => _preferencesService.isFirstTime();

  Future<void> markOnboardingComplete() =>
      _preferencesService.setFirstTimeCompleted();

  Future<Map<String, List<ColoringImage>>> getCatalog({
    bool forceRefresh = false,
  }) async {
    if (_cachedCatalog != null && !forceRefresh) {
      return _cachedCatalog!;
    }
    final remoteOrLocal = await _catalogService.fetchCatalog();
    final custom = await _preferencesService.loadCustomCategories();
    final merged = <String, List<ColoringImage>>{...remoteOrLocal};
    for (final entry in custom.entries) {
      merged[entry.key] = entry.value;
    }
    _cachedCatalog = merged;
    return merged;
  }

  Future<void> addCustomImages(
    String categoryKey,
    List<ColoringImage> newImages,
  ) async {
    final catalog = await getCatalog();
    final existing = List<ColoringImage>.from(catalog[categoryKey] ?? []);
    existing.addAll(newImages);
    catalog[categoryKey] = existing;
    _cachedCatalog = catalog;
    await _preferencesService.saveCustomCategory(categoryKey, existing);
  }

  Future<String> exportCatalogJson() async {
    final catalog = await getCatalog();
    final map = catalog.map(
      (key, value) => MapEntry(key, value.map((e) => e.toJson()).toList()),
    );
    return const JsonEncoder.withIndent('  ').convert(map);
  }

  Future<Uint8List> downloadImageBytes(String url) =>
      _catalogService.fetchImageBytes(url);

  Future<void> saveProgressPng(String imageId, Uint8List bytes) =>
      _storageService.saveProgressPng(imageId, bytes);

  Future<Uint8List?> loadProgressPng(String imageId) =>
      _storageService.loadProgressPng(imageId);

  Future<String?> getProgressFilePath(String imageId) =>
      _storageService.getProgressFilePath(imageId);

  Future<void> deleteProgressPng(String imageId) =>
      _storageService.deleteProgressPng(imageId);

  Future<String> saveMasterpiece(Uint8List pngBytes) =>
      _storageService.saveMasterpiece(pngBytes);

  Future<List<SavedArtwork>> listMasterpieces() =>
      _storageService.listMasterpieces();

  Uint8List? getWebMasterpieceBytes(String key) =>
      _storageService.getWebMasterpieceBytes(key);

  Future<void> deleteMasterpiece(String filePath) =>
      _storageService.deleteMasterpiece(filePath);

  Future<String?> writeTempJsonFile(String jsonContent) =>
      _storageService.writeTempJsonFile(jsonContent);
}
