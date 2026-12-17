import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/coloring_image.dart';

class PreferencesService {
  static const _keyIsFirstTime = 'is_first_time';
  static const _keyCustomCategories = 'custom_categories';

  Future<bool> isFirstTime() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyIsFirstTime) ?? true;
  }

  Future<void> setFirstTimeCompleted() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyIsFirstTime, false);
  }

  Future<Map<String, List<ColoringImage>>> loadCustomCategories() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyCustomCategories);
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final result = <String, List<ColoringImage>>{};
      for (final entry in decoded.entries) {
        final list = entry.value;
        if (list is List) {
          result[entry.key] = list
              .whereType<Map<String, dynamic>>()
              .map(ColoringImage.fromJson)
              .toList();
        }
      }
      return result;
    } catch (_) {
      return {};
    }
  }

  Future<void> saveCustomCategory(
    String categoryKey,
    List<ColoringImage> images,
  ) async {
    final current = await loadCustomCategories();
    current[categoryKey] = images;
    final encoded = jsonEncode(
      current.map(
        (key, value) => MapEntry(key, value.map((e) => e.toJson()).toList()),
      ),
    );
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyCustomCategories, encoded);
  }
}
