import 'package:flutter/material.dart';
import '../../../data/repositories/coloring_repository.dart';
import '../../core/app_theme.dart';
import '../../core/glass_widgets.dart';
import '../home/home_screen.dart';
import '../intro/intro_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.repository});

  final ColoringRepository repository;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late final AnimationController _progressController;
  late final AnimationController _floatController;
  late final AnimationController _haloController;
  late final AnimationController _orbController;

  int _statusBracket = 0;

  static const _statusMessages = [
    '🎨 Preparing magic canvas...',
    '✨ Mixing rainbow colors...',
    '🖌️ Sharpening glowing brushes...',
    '🌟 Midnight Heroes are getting ready...',
    '🚀 Ready to create masterpiece!',
  ];

  @override
  void initState() {
    super.initState();

    // Warm up catalog cache in parallel with splash animation.
    widget.repository.getCatalog();

    _progressController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3000),
    )..addListener(() {
        final pct = (_progressController.value * 100).round();
        final bracket = pct < 20
            ? 0
            : pct < 45
                ? 1
                : pct < 70
                    ? 2
                    : pct < 90
                        ? 3
                        : 4;
        if (bracket != _statusBracket) {
          setState(() => _statusBracket = bracket);
        }
      });

    _progressController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _navigateNext();
      }
    });

    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);

    _haloController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);

    _orbController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 5500),
    )..repeat(reverse: true);

    _progressController.forward();
  }

  Future<void> _navigateNext() async {
    if (!mounted) return;
    final firstTime = await widget.repository.isFirstTime();
    if (!mounted) return;
    final next = firstTime
        ? IntroScreen(repository: widget.repository)
        : HomeScreen(repository: widget.repository);
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (_, _, _) => next,
        transitionsBuilder: (_, anim, _, child) =>
            FadeTransition(opacity: anim, child: child),
        transitionDuration: const Duration(milliseconds: 350),
      ),
    );
  }

  @override
  void dispose() {
    _progressController.dispose();
    _floatController.dispose();
    _haloController.dispose();
    _orbController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: AppTheme.homeBackgroundGradient,
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Splash artwork background at 0.28 alpha
            Opacity(
              opacity: 0.28,
              child: Image.asset(
                'assets/images/splash.png',
                fit: BoxFit.cover,
              ),
            ),
            // Vertical dark scrim (bg_splash_scrim.xml)
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0x50000000),
                    Color(0xB0090217),
                    Color(0xF20A0218),
                  ],
                ),
              ),
            ),
            // Floating Cyan Orb
            AnimatedBuilder(
              animation: _orbController,
              builder: (_, child) => Positioned(
                top: -60 + (_orbController.value * 24 - 12),
                left: -60,
                child: child!,
              ),
              child: const GlowOrb(
                size: 280,
                innerColor: Color(0x4500F0FF),
                midColor: Color(0x200080FF),
                opacity: 0.45,
              ),
            ),
            // Floating Magenta Orb
            AnimatedBuilder(
              animation: _orbController,
              builder: (_, child) => Positioned(
                top: 80,
                right: -80 + (_orbController.value * 22 - 11),
                child: child!,
              ),
              child: const GlowOrb(
                size: 300,
                innerColor: Color(0x55FF2A85),
                midColor: Color(0x26D60295),
                opacity: 0.40,
              ),
            ),
            // Bottom Purple Orb
            const Positioned(
              bottom: -80,
              left: 0,
              right: 0,
              child: Center(
                child: GlowOrb(
                  size: 320,
                  innerColor: Color(0x509C27B0),
                  midColor: Color(0x25673AB7),
                  opacity: 0.55,
                ),
              ),
            ),
            // Main foreground layout
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Spacer(flex: 2),
                    _buildHeroSection(),
                    const Spacer(flex: 1),
                    _buildLoadingCard(),
                    const SizedBox(height: 28),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeroSection() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 210,
          height: 190,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Pulsing halo
              AnimatedBuilder(
                animation: _haloController,
                builder: (_, _) {
                  final scale = 0.95 + (_haloController.value * 0.23);
                  final opacity = 0.35 + (_haloController.value * 0.30);
                  return Transform.scale(
                    scale: scale,
                    child: Opacity(
                      opacity: opacity,
                      child: Container(
                        width: 176,
                        height: 176,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const RadialGradient(
                            colors: [
                              Color(0x33EA81FC),
                              Color(0x22BA4FEF),
                              Color(0x117928CA),
                            ],
                          ),
                          border: Border.all(
                            color: const Color(0x55FFFFFF),
                            width: 2,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
              // Floating Mascot Circle
              AnimatedBuilder(
                animation: _floatController,
                builder: (_, child) => Transform.translate(
                  offset: Offset(0, -6 + (_floatController.value * 12)),
                  child: child,
                ),
                child: Container(
                  width: 140,
                  height: 140,
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0x26FFFFFF),
                    border: Border.all(
                      color: const Color(0x5500F5FF),
                      width: 2,
                    ),
                  ),
                  child: ClipOval(
                    child: Image.asset(
                      'assets/images/c1.png',
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              ),
              // Sparkles
              Positioned(
                top: 4,
                right: 14,
                child: AnimatedBuilder(
                  animation: _haloController,
                  builder: (_, child) => Transform.scale(
                    scale: 0.85 + _haloController.value * 0.3,
                    child: child,
                  ),
                  child: const Icon(
                    Icons.auto_awesome,
                    color: AppTheme.neonCyan,
                    size: 24,
                  ),
                ),
              ),
              const Positioned(
                bottom: 8,
                left: 14,
                child: Icon(
                  Icons.auto_awesome,
                  color: AppTheme.neonPink,
                  size: 18,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        // Studio badge pill
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
          decoration: BoxDecoration(
            color: const Color(0x25FFFFFF),
            borderRadius: BorderRadius.circular(100),
            border: Border.all(color: const Color(0x40FFFFFF)),
          ),
          child: const Text(
            '✨ KIDS CREATIVE STUDIO ✨',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: AppTheme.neonCyan,
              letterSpacing: 0.8,
            ),
          ),
        ),
        const SizedBox(height: 10),
        // App Title in CarterOne with cyan glow shadow
        const Text(
          'Midnight Heroes\nColoring Book',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'CarterOne',
            fontSize: 28,
            height: 1.15,
            color: Colors.white,
            shadows: [
              Shadow(
                color: Color(0x8000E5FF),
                offset: Offset(0, 4),
                blurRadius: 16,
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        const Text(
          'Night Hero Coloring Adventure',
          style: TextStyle(
            fontSize: 13,
            color: AppTheme.subtleLavender,
            letterSpacing: 0.5,
          ),
        ),
      ],
    );
  }

  Widget _buildLoadingCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      decoration: BoxDecoration(
        color: const Color(0x301A0B36),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0x45FFFFFF), width: 1.5),
      ),
      child: AnimatedBuilder(
        animation: _progressController,
        builder: (_, _) {
          final progress = Curves.easeInOut.transform(_progressController.value);
          final percent = (progress * 100).round();

          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      child: Align(
                        key: ValueKey(_statusBracket),
                        alignment: Alignment.centerLeft,
                        child: Text(
                          _statusMessages[_statusBracket],
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(100),
                      gradient: const LinearGradient(
                        colors: [Color(0x3300E5FF), Color(0x33FF2A85)],
                      ),
                      border: Border.all(color: const Color(0x8000E5FF)),
                    ),
                    child: Text(
                      '$percent%',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.neonCyan,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              // Gradient progress bar with glowing tip dot
              LayoutBuilder(
                builder: (_, constraints) {
                  final trackWidth = constraints.maxWidth;
                  final fillWidth = (trackWidth * progress).clamp(0.0, trackWidth);
                  return SizedBox(
                    height: 20,
                    child: Stack(
                      alignment: Alignment.centerLeft,
                      children: [
                        Container(
                          height: 16,
                          width: trackWidth,
                          decoration: BoxDecoration(
                            color: const Color(0xFF2E1245),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: const Color(0x40FFFFFF)),
                          ),
                        ),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: Container(
                            height: 16,
                            width: fillWidth,
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Color(0xFF00E5FF),
                                  Color(0xFF028BFF),
                                  Color(0xFFFF2A85),
                                ],
                              ),
                            ),
                          ),
                        ),
                        if (percent > 2)
                          Positioned(
                            left: (fillWidth - 10).clamp(0.0, trackWidth - 20),
                            child: Container(
                              width: 20,
                              height: 20,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                color: Colors.white,
                                boxShadow: [
                                  BoxShadow(
                                    color: Color(0xCC00F5FF),
                                    blurRadius: 10,
                                    spreadRadius: 2,
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 14),
              const Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  _SplashTagPill('🎨 500+ Artworks'),
                  _SplashTagPill('✨ Magic Glow'),
                  _SplashTagPill('🌈 Offline Play'),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SplashTagPill extends StatelessWidget {
  const _SplashTagPill(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0x20FFFFFF),
        borderRadius: BorderRadius.circular(100),
        border: Border.all(color: const Color(0x30FFFFFF)),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: AppTheme.lavenderText,
        ),
      ),
    );
  }
}
