import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../../../data/models/coloring_image.dart';
import '../../../data/repositories/coloring_repository.dart';
import '../../../data/services/rate_app_service.dart';
import '../../core/app_theme.dart';
import '../../core/glass_widgets.dart';
import '../avatar_maker/avatar_maker_screen.dart';
import '../gallery/gallery_screen.dart';
import '../my_work/my_work_screen.dart';
import '../quiz/hero_quiz_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.repository});

  final ColoringRepository repository;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  late final AnimationController _entranceController;
  late final AnimationController _floatEvenController;
  late final AnimationController _floatOddController;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 780),
    )..forward();

    _floatEvenController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    )..repeat(reverse: true);

    _floatOddController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3300),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _entranceController.dispose();
    _floatEvenController.dispose();
    _floatOddController.dispose();
    super.dispose();
  }

  void _openGallery(ColoringMode mode) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => GalleryScreen(
          repository: widget.repository,
          initialMode: mode,
        ),
      ),
    );
  }

  void _openMyWork() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MyWorkScreen(repository: widget.repository),
      ),
    );
  }

  void _openAvatarMaker() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AvatarMakerScreen(repository: widget.repository),
      ),
    );
  }

  void _openHeroQuiz() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => HeroQuizScreen(repository: widget.repository),
      ),
    );
  }

  Future<void> _rateUs() async {
    final opened = await RateAppService.instance.openStoreReview();
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Thanks for supporting Midnight Heroes Coloring Book!'),
        ),
      );
    }
  }

  Future<void> _shareApp() async {
    await Share.share(
      'Check out Midnight Heroes Coloring Book! ${RateAppService.shareStoreUrl}',
      subject: 'Midnight Heroes Coloring Book',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: StudioBackdrop(
        includePeachOrb: true,
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 40),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header Bar matching activity_main.xml
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '✨ Coloring STUDIO',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                              letterSpacing: 0.6,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Choose your coloring adventure',
                            style: TextStyle(
                              fontSize: 13,
                              color: AppTheme.headerSubtitle,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        GlassActionPill(label: '⭐ Rate', onTap: _rateUs),
                        const SizedBox(width: 8),
                        GlassActionPill(label: '🔗 Share', onTap: _shareApp),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                const Text(
                  'COLORING MODES',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.lavenderText,
                    letterSpacing: 0.4,
                  ),
                ),
                const SizedBox(height: 12),
                // Row 1: Classic Easy + Classic Hard
                Row(
                  children: [
                    Expanded(
                      child: _buildAnimatedModeCard(
                        index: 0,
                        badge: '✨ POPULAR',
                        badgeColor: const Color(0x35EA81FC),
                        gradientMid: const Color(0x18EA81FC),
                        gradientEnd: const Color(0x10BA4FEF),
                        imageAsset: 'assets/images/c1.png',
                        title: 'Classic Easy',
                        subtitle: 'Friendly outlines',
                        cta: 'Start →',
                        onTap: () => _openGallery(ColoringMode.easy),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: _buildAnimatedModeCard(
                        index: 1,
                        badge: '🔥 PRO MODE',
                        badgeColor: const Color(0x35AB47BC),
                        gradientMid: const Color(0x18AB47BC),
                        gradientEnd: const Color(0x10673AB7),
                        imageAsset: 'assets/images/c2.png',
                        title: 'Classic Hard',
                        subtitle: 'Intricate details',
                        cta: 'Challenge →',
                        onTap: () => _openGallery(ColoringMode.hard),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                // Row 2: Color By Number + My Creations
                Row(
                  children: [
                    Expanded(
                      child: _buildAnimatedModeCard(
                        index: 2,
                        badge: '🎯 NUMBER ART',
                        badgeColor: const Color(0x3500E5FF),
                        gradientMid: const Color(0x1800E5FF),
                        gradientEnd: const Color(0x101565C0),
                        imageAsset: 'assets/images/c3.png',
                        title: 'Color By Number',
                        subtitle: 'Tap numbered colors',
                        cta: 'Magic Tap →',
                        onTap: () => _openGallery(ColoringMode.number),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: _buildAnimatedModeCard(
                        index: 3,
                        badge: '🎨 MY ART',
                        badgeColor: const Color(0x35FFA726),
                        gradientMid: const Color(0x18FFA726),
                        gradientEnd: const Color(0x10F4511E),
                        imageAsset: 'assets/images/c4.png',
                        title: 'My Creations',
                        subtitle: 'Saved masterpieces',
                        cta: 'Gallery →',
                        onTap: _openMyWork,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                const Text(
                  'HERO ACTIVITIES',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.lavenderText,
                    letterSpacing: 0.4,
                  ),
                ),
                const SizedBox(height: 12),
                // Row 3: Hero Avatar Maker + Midnight Hero Quiz
                Row(
                  children: [
                    Expanded(
                      child: _buildAnimatedModeCard(
                        index: 4,
                        badge: '🎭 AVATAR STUDIO',
                        badgeColor: const Color(0x3522C55E),
                        gradientMid: const Color(0x1822C55E),
                        gradientEnd: const Color(0x100D9488),
                        imageAsset: 'assets/coloring/classic/hero_squad.png',
                        title: 'Avatar Maker',
                        subtitle: 'Design your own hero',
                        cta: 'Customize →',
                        onTap: _openAvatarMaker,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: _buildAnimatedModeCard(
                        index: 5,
                        badge: '⚡ HERO QUIZ',
                        badgeColor: const Color(0x35F59E0B),
                        gradientMid: const Color(0x18F59E0B),
                        gradientEnd: const Color(0x10D97706),
                        imageAsset: 'assets/images/app_icon.png',
                        title: 'Midnight Quiz',
                        subtitle: 'Trivia & hero match',
                        cta: 'Play Now →',
                        onTap: _openHeroQuiz,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAnimatedModeCard({
    required int index,
    required String badge,
    required Color badgeColor,
    required Color gradientMid,
    required Color gradientEnd,
    required String imageAsset,
    required String title,
    required String subtitle,
    required String cta,
    required VoidCallback onTap,
  }) {
    final start = (index * 0.12).clamp(0.0, 0.5);
    final end = (start + 0.55).clamp(0.0, 1.0);
    final entrance = CurvedAnimation(
      parent: _entranceController,
      curve: Interval(start, end, curve: Curves.easeOutCubic),
    );
    final floatCtrl =
        index.isEven ? _floatEvenController : _floatOddController;
    final floatAmp = index.isEven ? -8.0 : -6.0;

    return AnimatedBuilder(
      animation: Listenable.merge([entrance, floatCtrl]),
      builder: (_, child) {
        final dy = (1 - entrance.value) * 40 + (floatCtrl.value * floatAmp);
        return Opacity(
          opacity: entrance.value,
          child: Transform.translate(
            offset: Offset(0, dy),
            child: child,
          ),
        );
      },
      child: _GlassModeCard(
        badge: badge,
        badgeColor: badgeColor,
        gradientMid: gradientMid,
        gradientEnd: gradientEnd,
        imageAsset: imageAsset,
        title: title,
        subtitle: subtitle,
        cta: cta,
        onTap: onTap,
      ),
    );
  }
}

class _GlassModeCard extends StatefulWidget {
  const _GlassModeCard({
    required this.badge,
    required this.badgeColor,
    required this.gradientMid,
    required this.gradientEnd,
    required this.imageAsset,
    required this.title,
    required this.subtitle,
    required this.cta,
    required this.onTap,
  });

  final String badge;
  final Color badgeColor;
  final Color gradientMid;
  final Color gradientEnd;
  final String imageAsset;
  final String title;
  final String subtitle;
  final String cta;
  final VoidCallback onTap;

  @override
  State<_GlassModeCard> createState() => _GlassModeCardState();
}

class _GlassModeCardState extends State<_GlassModeCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.95 : 1.0,
        duration: Duration(milliseconds: _pressed ? 120 : 180),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                const Color(0x26FFFFFF),
                widget.gradientMid,
                widget.gradientEnd,
              ],
            ),
            border: Border.all(
              color: const Color(0x4DFFFFFF),
              width: 1.5,
            ),
          ),
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: widget.badgeColor,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0x60FFFFFF)),
                  ),
                  child: Text(
                    widget.badge,
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: SizedBox(
                  width: double.infinity,
                  height: 136,
                  child: Image.asset(
                    widget.imageAsset,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                widget.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                widget.subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppTheme.subtleLavender,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 7),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(0x24FFFFFF),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0x55FFFFFF)),
                ),
                child: Text(
                  widget.cta,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
