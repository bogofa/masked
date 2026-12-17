import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import '../models/saved_artwork.dart';

/// Persists coloring progress PNGs and exported masterpieces.
/// Gracefully falls back to in-memory storage on web.
class LocalStorageService {
  static const _progressFolder = 'coloring_progress';
  static const _creationsFolder = 'Midnight_Heroes_Coloring_Book';

  final Map<String, Uint8List> _webProgressCache = {};
  final Map<String, Uint8List> _webCreationsCache = {};

  Future<Directory?> _getSubDir(String subFolder) async {
    if (kIsWeb) return null;
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docs.path, subFolder));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<void> saveProgressPng(String imageId, Uint8List pngBytes) async {
    if (kIsWeb) {
      _webProgressCache[imageId] = pngBytes;
      return;
    }
    final dir = await _getSubDir(_progressFolder);
    if (dir == null) return;
    final file = File(p.join(dir.path, '${imageId}_progress.png'));
    await file.writeAsBytes(pngBytes, flush: true);
  }

  Future<Uint8List?> loadProgressPng(String imageId) async {
    if (kIsWeb) {
      return _webProgressCache[imageId];
    }
    final dir = await _getSubDir(_progressFolder);
    if (dir == null) return null;
    final file = File(p.join(dir.path, '${imageId}_progress.png'));
    if (await file.exists()) {
      return file.readAsBytes();
    }
    return null;
  }

  Future<String?> getProgressFilePath(String imageId) async {
    if (kIsWeb) return null;
    final dir = await _getSubDir(_progressFolder);
    if (dir == null) return null;
    final file = File(p.join(dir.path, '${imageId}_progress.png'));
    if (await file.exists()) {
      return file.path;
    }
    return null;
  }

  Future<void> deleteProgressPng(String imageId) async {
    if (kIsWeb) {
      _webProgressCache.remove(imageId);
      return;
    }
    final dir = await _getSubDir(_progressFolder);
    if (dir == null) return;
    final file = File(p.join(dir.path, '${imageId}_progress.png'));
    if (await file.exists()) {
      await file.delete();
    }
  }

  Future<String> saveMasterpiece(Uint8List pngBytes) async {
    final fileName = '${DateTime.now().millisecondsSinceEpoch}.png';
    if (kIsWeb) {
      _webCreationsCache[fileName] = pngBytes;
      return fileName;
    }
    final dir = await _getSubDir(_creationsFolder);
    final path = p.join(dir!.path, fileName);
    final file = File(path);
    await file.writeAsBytes(pngBytes, flush: true);
    return path;
  }

  Future<List<SavedArtwork>> listMasterpieces() async {
    if (kIsWeb) {
      return _webCreationsCache.keys
          .map((k) => SavedArtwork(filePath: k, modifiedAt: DateTime.now()))
          .toList()
          .reversed
          .toList();
    }
    final dir = await _getSubDir(_creationsFolder);
    if (dir == null || !await dir.exists()) return [];
    final entries = await dir.list().toList();
    final artworks = <SavedArtwork>[];
    for (final entity in entries) {
      if (entity is File) {
        final ext = p.extension(entity.path).toLowerCase();
        if (ext == '.png' || ext == '.jpg' || ext == '.jpeg') {
          final stat = await entity.stat();
          artworks.add(
            SavedArtwork(filePath: entity.path, modifiedAt: stat.modified),
          );
        }
      }
    }
    artworks.sort((a, b) => b.modifiedAt.compareTo(a.modifiedAt));
    return artworks;
  }

  Uint8List? getWebMasterpieceBytes(String key) => _webCreationsCache[key];

  Future<void> deleteMasterpiece(String filePath) async {
    if (kIsWeb) {
      _webCreationsCache.remove(filePath);
      return;
    }
    final file = File(filePath);
    if (await file.exists()) {
      await file.delete();
    }
  }

  Future<String?> writeTempJsonFile(String jsonContent) async {
    if (kIsWeb) return null;
    final dir = await getTemporaryDirectory();
    final file = File(p.join(dir.path, 'images.json'));
    await file.writeAsString(jsonContent, flush: true);
    return file.path;
  }
}
