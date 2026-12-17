import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:pj_masks_coloring_book/data/services/rate_app_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeInAppReview implements InAppReview {
  bool available = true;
  int requestReviewCalls = 0;
  String? openedAppStoreId;

  @override
  Future<bool> isAvailable() async => available;

  @override
  Future<void> requestReview() async {
    requestReviewCalls += 1;
  }

  @override
  Future<void> openStoreListing({
    String? appStoreId,
    String? microsoftStoreId,
  }) async {
    openedAppStoreId = appStoreId;
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('RateAppService', () {
    test('waits for 2 milestones, respects 30-day cooldown, and caps at 3', () async {
      final fake = _FakeInAppReview();
      var currentTime = DateTime(2026, 12, 17, 12, 0);
      final service = RateAppService(
        inAppReview: fake,
        now: () => currentTime,
      );

      // 1st milestone: does not prompt yet
      expect(await service.recordPositiveMilestoneAndMaybePrompt(), isFalse);
      expect(fake.requestReviewCalls, 0);

      // 2nd milestone: prompts (#1)
      expect(await service.recordPositiveMilestoneAndMaybePrompt(), isTrue);
      expect(fake.requestReviewCalls, 1);

      // Immediately after: blocked by 30-day cooldown
      expect(await service.recordPositiveMilestoneAndMaybePrompt(), isFalse);
      expect(fake.requestReviewCalls, 1);

      // After 31 days: prompts (#2)
      currentTime = currentTime.add(const Duration(days: 31));
      expect(await service.recordPositiveMilestoneAndMaybePrompt(), isTrue);
      expect(fake.requestReviewCalls, 2);

      // After another 31 days: prompts (#3)
      currentTime = currentTime.add(const Duration(days: 31));
      expect(await service.recordPositiveMilestoneAndMaybePrompt(), isTrue);
      expect(fake.requestReviewCalls, 3);

      // After another 31 days: capped at 3 prompts
      currentTime = currentTime.add(const Duration(days: 31));
      expect(await service.recordPositiveMilestoneAndMaybePrompt(), isFalse);
      expect(fake.requestReviewCalls, 3);
    });

    test('openStoreReview passes App Store ID 6848832179', () async {
      final fake = _FakeInAppReview();
      final service = RateAppService(inAppReview: fake);

      final ok = await service.openStoreReview();
      expect(ok, isTrue);
      expect(fake.openedAppStoreId, '6848832179');
    });
  });
}
