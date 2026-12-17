import 'package:flutter/foundation.dart';

/// Build-time AdMob unit IDs injected via `--dart-define`.
/// iOS release builds default to production unit IDs; debug/profile builds use
/// Google's official test IDs unless overridden via `--dart-define`.
abstract final class AdConfig {
  static const String _testIosRewarded =
      'ca-app-pub-3940256099942544/1712485313';
  static const String _testIosInterstitial =
      'ca-app-pub-3940256099942544/4411468910';

  static const String _prodIosRewarded =
      'ca-app-pub-6687779687898901/3143212549';
  static const String _prodIosInterstitial =
      'ca-app-pub-6687779687898901/7100291933';

  static const String _testAndroidRewarded =
      'ca-app-pub-3940256099942544/5224354917';
  static const String _testAndroidInterstitial =
      'ca-app-pub-3940256099942544/1033173712';

  static const String _envIosRewarded = String.fromEnvironment(
    'ADMOB_IOS_REWARDED_ID',
  );
  static const String _envIosInterstitial = String.fromEnvironment(
    'ADMOB_IOS_INTERSTITIAL_ID',
  );

  static const String androidRewardedId = String.fromEnvironment(
    'ADMOB_ANDROID_REWARDED_ID',
    defaultValue: _testAndroidRewarded,
  );

  static const String androidInterstitialId = String.fromEnvironment(
    'ADMOB_ANDROID_INTERSTITIAL_ID',
    defaultValue: _testAndroidInterstitial,
  );

  static String _resolveIosUnitId(
    String envValue,
    String prodValue,
    String testValue,
  ) {
    if (envValue.isNotEmpty) return envValue;
    return kReleaseMode ? prodValue : testValue;
  }

  static String get rewardedUnitId {
    final unitId = defaultTargetPlatform == TargetPlatform.iOS
        ? _resolveIosUnitId(
            _envIosRewarded,
            _prodIosRewarded,
            _testIosRewarded,
          )
        : androidRewardedId;
    _warnIfTestInRelease('rewarded', unitId);
    return unitId;
  }

  static String get interstitialUnitId {
    final unitId = defaultTargetPlatform == TargetPlatform.iOS
        ? _resolveIosUnitId(
            _envIosInterstitial,
            _prodIosInterstitial,
            _testIosInterstitial,
          )
        : androidInterstitialId;
    _warnIfTestInRelease('interstitial', unitId);
    return unitId;
  }

  static bool isTestUnitId(String id) {
    return id == _testIosRewarded ||
        id == _testIosInterstitial ||
        id == _testAndroidRewarded ||
        id == _testAndroidInterstitial;
  }

  static void _warnIfTestInRelease(String format, String unitId) {
    if (kReleaseMode && isTestUnitId(unitId)) {
      debugPrint(
        '[AdConfig] WARNING: Using Google test $format unit ID ($unitId) in release mode.',
      );
    }
  }
}
