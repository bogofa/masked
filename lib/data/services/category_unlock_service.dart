import 'package:shared_preferences/shared_preferences.dart';
import '../models/coloring_image.dart';

/// Tracks per-(mode, subcategory) rewarded-video unlock progress (0..3).
class CategoryUnlockService {
  static const int requiredViews = 3;
  static const String _progressPrefix = 'unlock_progress::';
  static const String _unlockedPrefix = 'unlocked::';

  static String keyFor(String mode, String subcategory) =>
      '${mode.toLowerCase()}::${subcategory.trim().toLowerCase()}';

  /// Returns the first asset-backed subcategory in [modeList], which remains free.
  static String freeSubcategoryFor(List<ColoringImage> modeList) {
    for (final img in modeList) {
      final sub = img.subcategory.trim();
      if (img.path.startsWith('assets/') && sub.isNotEmpty) {
        return sub;
      }
    }
    return '';
  }

  /// True for bundled asset images outside [freeSubcategory] with a non-empty subcategory.
  static bool isLockable(ColoringImage img, String freeSubcategory) {
    final sub = img.subcategory.trim();
    if (!img.path.startsWith('assets/') || sub.isEmpty) {
      return false;
    }
    return sub.toLowerCase() != freeSubcategory.trim().toLowerCase();
  }

  Future<int> progress(String key) async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool('$_unlockedPrefix$key') == true) {
      return requiredViews;
    }
    final raw = prefs.getInt('$_progressPrefix$key') ?? 0;
    return raw.clamp(0, requiredViews);
  }

  Future<bool> isUnlocked(String key) async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool('$_unlockedPrefix$key') == true) {
      return true;
    }
    final raw = prefs.getInt('$_progressPrefix$key') ?? 0;
    return raw >= requiredViews;
  }

  Future<int> recordRewardedView(String key) async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool('$_unlockedPrefix$key') == true) {
      return requiredViews;
    }
    final current = prefs.getInt('$_progressPrefix$key') ?? 0;
    final next = (current + 1).clamp(0, requiredViews);
    await prefs.setInt('$_progressPrefix$key', next);
    if (next >= requiredViews) {
      await prefs.setBool('$_unlockedPrefix$key', true);
    }
    return next;
  }

  Future<void> unlockNow(String key) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('$_progressPrefix$key', requiredViews);
    await prefs.setBool('$_unlockedPrefix$key', true);
  }

  Future<Map<String, int>> progressFor(Iterable<String> keys) async {
    final prefs = await SharedPreferences.getInstance();
    final result = <String, int>{};
    for (final key in keys) {
      if (prefs.getBool('$_unlockedPrefix$key') == true) {
        result[key] = requiredViews;
      } else {
        final raw = prefs.getInt('$_progressPrefix$key') ?? 0;
        result[key] = raw.clamp(0, requiredViews);
      }
    }
    return result;
  }
}
