import 'package:flutter/foundation.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

/// Manages App Store–compliant native rating prompts (`SKStoreReviewController`)
/// and direct App Store / Play Store review links.
///
/// Follows Apple App Store Review Guidelines 1.1.7 & 5.6.1:
/// - Always uses the system review sheet (`requestReview`), never a custom
///   sentiment-filtering dialog.
/// - Only requests at natural positive milestones (after saving artwork or
///   finishing a quiz), never on launch or mid-drawing.
/// - Respects cooldowns and Apple's 3-prompt limit.
/// - Direct "Rate" button taps open the store listing directly via
///   `openStoreListing(appStoreId: appStoreId)`.
class RateAppService {
  RateAppService({
    InAppReview? inAppReview,
    DateTime Function()? now,
  })  : _inAppReview = inAppReview ?? InAppReview.instance,
        _now = now ?? DateTime.now;

  static final RateAppService instance = RateAppService();

  static const String appStoreId = '6848832179';
  static const String iosAppStoreUrl =
      'https://apps.apple.com/app/id$appStoreId';
  static const String iosWriteReviewUrl =
      'https://apps.apple.com/app/id$appStoreId?action=write-review';
  static const String androidPlayStoreUrl =
      'https://play.google.com/store/apps/details?id=com.midnightheroes.coloringbook';

  static const int minMilestonesBeforePrompt = 2;
  static const int cooldownDays = 30;
  static const int maxPromptCount = 3;

  static const String _keyMilestones = 'rate_app_milestones';
  static const String _keyPromptCount = 'rate_app_prompt_count';
  static const String _keyLastPromptMs = 'rate_app_last_prompt_ms';

  final InAppReview _inAppReview;
  final DateTime Function() _now;

  static bool get isReviewPromptSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.macOS);

  static String get shareStoreUrl =>
      (defaultTargetPlatform == TargetPlatform.iOS ||
              defaultTargetPlatform == TargetPlatform.macOS)
          ? iosAppStoreUrl
          : androidPlayStoreUrl;

  /// Records a completed positive action (e.g. saving an artwork or finishing a
  /// quiz) and triggers the native OS review dialog when eligibility rules pass.
  /// Returns `true` if `requestReview()` was invoked.
  Future<bool> recordPositiveMilestoneAndMaybePrompt() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final milestones = (prefs.getInt(_keyMilestones) ?? 0) + 1;
      await prefs.setInt(_keyMilestones, milestones);

      if (milestones < minMilestonesBeforePrompt) return false;

      final promptCount = prefs.getInt(_keyPromptCount) ?? 0;
      if (promptCount >= maxPromptCount) return false;

      final lastPromptMs = prefs.getInt(_keyLastPromptMs);
      final now = _now();
      if (lastPromptMs != null) {
        final lastPrompt = DateTime.fromMillisecondsSinceEpoch(lastPromptMs);
        if (now.difference(lastPrompt).inDays < cooldownDays) {
          return false;
        }
      }

      if (!isReviewPromptSupported) return false;
      final available = await _inAppReview.isAvailable();
      if (!available) return false;

      await _inAppReview.requestReview();
      await prefs.setInt(_keyPromptCount, promptCount + 1);
      await prefs.setInt(_keyLastPromptMs, now.millisecondsSinceEpoch);
      return true;
    } catch (e) {
      debugPrint('[RateAppService] requestReview skipped: $e');
      return false;
    }
  }

  /// Opens the App Store write-review page (iOS/macOS) or Play Store listing
  /// (Android) when the user explicitly taps the "Rate" button.
  Future<bool> openStoreReview() async {
    if (!kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.iOS ||
            defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.macOS)) {
      try {
        await _inAppReview.openStoreListing(appStoreId: appStoreId);
        return true;
      } catch (e) {
        debugPrint('[RateAppService] openStoreListing fallback: $e');
      }
    }

    final uri = Uri.parse(
      defaultTargetPlatform == TargetPlatform.android
          ? androidPlayStoreUrl
          : iosWriteReviewUrl,
    );
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}
