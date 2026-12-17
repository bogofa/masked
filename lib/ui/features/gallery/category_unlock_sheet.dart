import 'package:flutter/material.dart';
import '../../../data/services/ads_service.dart';
import '../../../data/services/category_unlock_service.dart';
import '../../core/app_theme.dart';

class CategoryUnlockSheet extends StatefulWidget {
  const CategoryUnlockSheet({
    super.key,
    required this.unlockService,
    required this.categoryKey,
    required this.subcategory,
    required this.displayTitle,
    required this.initialProgress,
  });

  final CategoryUnlockService unlockService;
  final String categoryKey;
  final String subcategory;
  final String displayTitle;
  final int initialProgress;

  static Future<bool?> show(
    BuildContext context, {
    required CategoryUnlockService unlockService,
    required String categoryKey,
    required String subcategory,
    required String displayTitle,
    required int initialProgress,
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => CategoryUnlockSheet(
        unlockService: unlockService,
        categoryKey: categoryKey,
        subcategory: subcategory,
        displayTitle: displayTitle,
        initialProgress: initialProgress,
      ),
    );
  }

  @override
  State<CategoryUnlockSheet> createState() => _CategoryUnlockSheetState();
}

class _CategoryUnlockSheetState extends State<CategoryUnlockSheet> {
  late int _progress;
  bool _busy = false;

  String get _unlockKey =>
      CategoryUnlockService.keyFor(widget.categoryKey, widget.subcategory);

  @override
  void initState() {
    super.initState();
    _progress = widget.initialProgress.clamp(
      0,
      CategoryUnlockService.requiredViews,
    );
  }

  Future<void> _onWatchVideo() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final outcome = await AdsService.instance.showRewarded();
      if (!mounted) return;

      switch (outcome) {
        case RewardedOutcome.rewarded:
          final next = await widget.unlockService.recordRewardedView(_unlockKey);
          if (!mounted) return;
          setState(() => _progress = next);
          if (next >= CategoryUnlockService.requiredViews) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text('🎉 ${widget.displayTitle} unlocked!')),
            );
            Navigator.of(context).pop(true);
          }
        case RewardedOutcome.notCompleted:
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Watch the whole video to earn a key 🔑'),
            ),
          );
        case RewardedOutcome.unavailable:
          await widget.unlockService.unlockNow(_unlockKey);
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                "Videos aren't available right now, so we unlocked ${widget.displayTitle} for free! 🎁",
              ),
            ),
          );
          Navigator.of(context).pop(true);
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(12),
      padding: const EdgeInsets.fromLTRB(22, 18, 22, 24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppTheme.introTop, AppTheme.bgDarkMid, AppTheme.bgDarkBottom],
        ),
        border: Border.all(color: const Color(0x66FFFFFF), width: 1.5),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0x55FFFFFF),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            const SizedBox(height: 16),
            const Text('🔒', style: TextStyle(fontSize: 38)),
            const SizedBox(height: 8),
            Text(
              'Unlock ${widget.displayTitle}',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Watch ${CategoryUnlockService.requiredViews} short videos to unlock this category forever',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: AppTheme.subtleLavender,
              ),
            ),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(CategoryUnlockService.requiredViews, (i) {
                final filled = i < _progress;
                return Container(
                  margin: const EdgeInsets.symmetric(horizontal: 6),
                  width: 34,
                  height: 12,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    color: filled
                        ? const Color(0xFFF59E0B)
                        : const Color(0x28FFFFFF),
                    border: Border.all(
                      color: filled
                          ? const Color(0xFFFDE68A)
                          : const Color(0x55FFFFFF),
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _busy ? null : _onWatchVideo,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.neonBlue,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: _busy
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        '▶ Watch video ($_progress/${CategoryUnlockService.requiredViews})',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: _busy ? null : () => Navigator.of(context).pop(false),
              child: const Text(
                'Not now',
                style: TextStyle(color: AppTheme.subtleLavender),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
