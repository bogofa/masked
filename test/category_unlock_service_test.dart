import 'package:flutter_test/flutter_test.dart';
import 'package:pj_masks_coloring_book/data/models/coloring_image.dart';
import 'package:pj_masks_coloring_book/data/services/ads_service.dart';
import 'package:pj_masks_coloring_book/data/services/category_unlock_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    AdsService.instance.debugReset();
  });

  group('CategoryUnlockService', () {
    test('progress advances 0 -> 1 -> 2 -> 3 and unlocks at 3', () async {
      final service = CategoryUnlockService();
      final key = CategoryUnlockService.keyFor('easy', 'Cute Animals');

      expect(await service.progress(key), 0);
      expect(await service.isUnlocked(key), isFalse);

      expect(await service.recordRewardedView(key), 1);
      expect(await service.isUnlocked(key), isFalse);

      expect(await service.recordRewardedView(key), 2);
      expect(await service.isUnlocked(key), isFalse);

      expect(await service.recordRewardedView(key), 3);
      expect(await service.isUnlocked(key), isTrue);

      // Clamped at 3
      expect(await service.recordRewardedView(key), 3);
      final map = await service.progressFor([key, 'easy::other']);
      expect(map[key], 3);
      expect(map['easy::other'], 0);
    });

    test('unlockNow unlocks immediately', () async {
      final service = CategoryUnlockService();
      final key = CategoryUnlockService.keyFor('hard', 'Space Adventure');

      expect(await service.isUnlocked(key), isFalse);
      await service.unlockNow(key);
      expect(await service.isUnlocked(key), isTrue);
      expect(await service.progress(key), 3);
    });

    test('isLockable respects free subcategory and non-asset paths', () {
      const freeHero = ColoringImage(
        name: 'Starlight Fox Hero',
        path: 'assets/coloring/classic/hero_fox.png',
        subcategory: 'Midnight Heroes',
      );
      const lockedAnimal = ColoringImage(
        name: 'Masked Hero Kitten',
        path: 'assets/coloring/classic/cute_hero_cat.png',
        subcategory: 'Cute Animals',
      );
      const userCustom = ColoringImage(
        name: 'Custom',
        path: 'https://example.com/custom.png',
        subcategory: 'Cute Animals',
      );

      expect(
        CategoryUnlockService.isLockable(freeHero, 'Midnight Heroes'),
        isFalse,
      );
      expect(
        CategoryUnlockService.isLockable(lockedAnimal, 'Midnight Heroes'),
        isTrue,
      );
      expect(
        CategoryUnlockService.isLockable(userCustom, 'Midnight Heroes'),
        isFalse,
      );
    });

    test('freeSubcategoryFor returns Midnight Heroes for sample list', () {
      const list = [
        ColoringImage(
          name: 'Custom',
          path: '/tmp/user.png',
          subcategory: 'Custom Sub',
        ),
        ColoringImage(
          name: 'Starlight Fox Hero',
          path: 'assets/coloring/classic/hero_fox.png',
          subcategory: 'Midnight Heroes',
        ),
        ColoringImage(
          name: 'Masked Hero Kitten',
          path: 'assets/coloring/classic/cute_hero_cat.png',
          subcategory: 'Cute Animals',
        ),
      ];

      expect(
        CategoryUnlockService.freeSubcategoryFor(list),
        'Midnight Heroes',
      );
    });
  });

  group('AdsService fallback', () {
    test('showRewarded returns unavailable when not initialized', () async {
      final outcome = await AdsService.instance.showRewarded();
      expect(outcome, RewardedOutcome.unavailable);
    });
  });
}
