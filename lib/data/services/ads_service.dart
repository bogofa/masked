import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'ad_config.dart';

enum RewardedOutcome { rewarded, notCompleted, unavailable }

class AdsService {
  AdsService._();

  static final AdsService instance = AdsService._();

  static const _nonPersonalizedRequest = AdRequest(nonPersonalizedAds: true);
  static const Duration _initTimeout = Duration(seconds: 10);
  static const Duration _rewardedLoadTimeout = Duration(seconds: 8);
  static const int _minSessionSecondsForInterstitial = 60;
  static const int _fullscreenCooldownSeconds = 180;

  DateTime _sessionStart = DateTime.now();
  DateTime? _lastFullscreenAt;
  int _interstitialEvents = 0;

  bool _initialized = false;
  bool _initializing = false;

  RewardedAd? _preloadedRewarded;
  bool _loadingRewarded = false;

  InterstitialAd? _preloadedInterstitial;
  bool _loadingInterstitial = false;

  bool get isSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.android);

  bool get isInitialized => _initialized;

  @visibleForTesting
  void debugReset({DateTime? sessionStart}) {
    _preloadedRewarded?.dispose();
    _preloadedRewarded = null;
    _preloadedInterstitial?.dispose();
    _preloadedInterstitial = null;
    _loadingRewarded = false;
    _loadingInterstitial = false;
    _initialized = false;
    _initializing = false;
    _lastFullscreenAt = null;
    _interstitialEvents = 0;
    _sessionStart = sessionStart ?? DateTime.now();
  }

  Future<void> initialize() async {
    if (!isSupported || _initialized || _initializing) return;
    _initializing = true;
    try {
      await _initializeInternal().timeout(_initTimeout);
    } catch (e) {
      debugPrint('[AdsService] Initialization failed or timed out: $e');
    } finally {
      _initializing = false;
    }
  }

  Future<void> _initializeInternal() async {
    var consentFlowSucceeded = false;
    try {
      final params = ConsentRequestParameters(tagForUnderAgeOfConsent: true);
      final infoCompleter = Completer<bool>();
      ConsentInformation.instance.requestConsentInfoUpdate(
        params,
        () {
          if (!infoCompleter.isCompleted) infoCompleter.complete(true);
        },
        (FormError error) {
          debugPrint('[AdsService] Consent info update error: ${error.message}');
          if (!infoCompleter.isCompleted) infoCompleter.complete(false);
        },
      );
      consentFlowSucceeded = await infoCompleter.future;

      if (consentFlowSucceeded) {
        final formCompleter = Completer<void>();
        await ConsentForm.loadAndShowConsentFormIfRequired((FormError? error) {
          if (error != null) {
            debugPrint('[AdsService] Consent form error: ${error.message}');
          }
          if (!formCompleter.isCompleted) formCompleter.complete();
        });
        await formCompleter.future;

        final canRequest = await ConsentInformation.instance.canRequestAds();
        if (!canRequest) {
          debugPrint('[AdsService] Consent disallowed ad requests.');
          return;
        }
      }
    } catch (e) {
      debugPrint('[AdsService] UMP consent skipped due to error: $e');
    }

    await MobileAds.instance.updateRequestConfiguration(
      RequestConfiguration(
        // ignore: deprecated_member_use
        tagForChildDirectedTreatment: TagForChildDirectedTreatment.yes,
        // ignore: deprecated_member_use
        tagForUnderAgeOfConsent: TagForUnderAgeOfConsent.yes,
        ageRestrictedTreatment: AgeRestrictedTreatment.child,
        maxAdContentRating: MaxAdContentRating.g,
      ),
    );

    await MobileAds.instance.initialize();
    _initialized = true;

    unawaited(_preloadRewarded());
    unawaited(_preloadInterstitial());
  }

  Future<void> _preloadRewarded() async {
    if (!isSupported ||
        !_initialized ||
        _preloadedRewarded != null ||
        _loadingRewarded) {
      return;
    }
    _loadingRewarded = true;
    try {
      final ad = await _loadRewardedAd().timeout(
        _rewardedLoadTimeout,
        onTimeout: () => null,
      );
      if (ad != null) {
        _preloadedRewarded?.dispose();
        _preloadedRewarded = ad;
      }
    } catch (_) {
      // Ignore preload failures; showRewarded handles unavailable gracefully.
    } finally {
      _loadingRewarded = false;
    }
  }

  Future<RewardedAd?> _loadRewardedAd() {
    final completer = Completer<RewardedAd?>();
    RewardedAd.load(
      adUnitId: AdConfig.rewardedUnitId,
      request: _nonPersonalizedRequest,
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          if (!completer.isCompleted) completer.complete(ad);
        },
        onAdFailedToLoad: (error) {
          debugPrint('[AdsService] Rewarded load failed: ${error.message}');
          if (!completer.isCompleted) completer.complete(null);
        },
      ),
    );
    return completer.future;
  }

  Future<RewardedOutcome> showRewarded() async {
    if (!isSupported || !_initialized) {
      return RewardedOutcome.unavailable;
    }

    RewardedAd? ad = _preloadedRewarded;
    _preloadedRewarded = null;

    if (ad == null) {
      try {
        ad = await _loadRewardedAd().timeout(
          _rewardedLoadTimeout,
          onTimeout: () => null,
        );
      } catch (_) {
        ad = null;
      }
    }

    if (ad == null) {
      unawaited(_preloadRewarded());
      return RewardedOutcome.unavailable;
    }

    final completer = Completer<RewardedOutcome>();
    var earnedReward = false;

    ad.fullScreenContentCallback = FullScreenContentCallback<RewardedAd>(
      onAdDismissedFullScreenContent: (shownAd) {
        shownAd.dispose();
        _lastFullscreenAt = DateTime.now();
        unawaited(_preloadRewarded());
        if (!completer.isCompleted) {
          completer.complete(
            earnedReward
                ? RewardedOutcome.rewarded
                : RewardedOutcome.notCompleted,
          );
        }
      },
      onAdFailedToShowFullScreenContent: (shownAd, error) {
        debugPrint('[AdsService] Rewarded show failed: ${error.message}');
        shownAd.dispose();
        _lastFullscreenAt = DateTime.now();
        unawaited(_preloadRewarded());
        if (!completer.isCompleted) {
          completer.complete(RewardedOutcome.unavailable);
        }
      },
    );

    try {
      await ad.show(
        onUserEarnedReward: (_, _) {
          earnedReward = true;
        },
      );
    } catch (e) {
      debugPrint('[AdsService] Rewarded show exception: $e');
      ad.dispose();
      _lastFullscreenAt = DateTime.now();
      unawaited(_preloadRewarded());
      if (!completer.isCompleted) {
        completer.complete(RewardedOutcome.unavailable);
      }
    }

    return completer.future;
  }

  Future<void> _preloadInterstitial() async {
    if (!isSupported ||
        !_initialized ||
        _preloadedInterstitial != null ||
        _loadingInterstitial) {
      return;
    }
    _loadingInterstitial = true;
    try {
      final completer = Completer<InterstitialAd?>();
      InterstitialAd.load(
        adUnitId: AdConfig.interstitialUnitId,
        request: _nonPersonalizedRequest,
        adLoadCallback: InterstitialAdLoadCallback(
          onAdLoaded: (ad) {
            if (!completer.isCompleted) completer.complete(ad);
          },
          onAdFailedToLoad: (error) {
            debugPrint('[AdsService] Interstitial load failed: ${error.message}');
            if (!completer.isCompleted) completer.complete(null);
          },
        ),
      );
      final loaded = await completer.future.timeout(
        _rewardedLoadTimeout,
        onTimeout: () => null,
      );
      if (loaded != null) {
        _preloadedInterstitial?.dispose();
        _preloadedInterstitial = loaded;
      }
    } catch (_) {
      // Ignore preload errors; interstitials never block UX.
    } finally {
      _loadingInterstitial = false;
    }
  }

  Future<void> maybeShowInterstitial() async {
    _interstitialEvents += 1;

    if (!isSupported || !_initialized) return;

    final ad = _preloadedInterstitial;
    if (ad == null) {
      unawaited(_preloadInterstitial());
      return;
    }

    final now = DateTime.now();
    if (now.difference(_sessionStart).inSeconds <
        _minSessionSecondsForInterstitial) {
      return;
    }
    if (_lastFullscreenAt != null &&
        now.difference(_lastFullscreenAt!).inSeconds <
            _fullscreenCooldownSeconds) {
      return;
    }
    if (_interstitialEvents % 2 != 0) {
      return;
    }

    _preloadedInterstitial = null;
    final completer = Completer<void>();

    ad.fullScreenContentCallback = FullScreenContentCallback<InterstitialAd>(
      onAdDismissedFullScreenContent: (shownAd) {
        shownAd.dispose();
        _lastFullscreenAt = DateTime.now();
        unawaited(_preloadInterstitial());
        if (!completer.isCompleted) completer.complete();
      },
      onAdFailedToShowFullScreenContent: (shownAd, error) {
        debugPrint('[AdsService] Interstitial show failed: ${error.message}');
        shownAd.dispose();
        _lastFullscreenAt = DateTime.now();
        unawaited(_preloadInterstitial());
        if (!completer.isCompleted) completer.complete();
      },
    );

    try {
      await ad.show();
    } catch (e) {
      debugPrint('[AdsService] Interstitial show exception: $e');
      ad.dispose();
      _lastFullscreenAt = DateTime.now();
      unawaited(_preloadInterstitial());
      if (!completer.isCompleted) completer.complete();
    }

    await completer.future;
  }
}
