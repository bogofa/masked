import 'package:flutter/material.dart';
import '../../../data/repositories/coloring_repository.dart';
import '../../core/app_theme.dart';
import '../../core/glass_widgets.dart';
import '../home/home_screen.dart';

class _IntroStepData {
  const _IntroStepData({
    required this.badge,
    required this.tag,
    required this.title,
    required this.desc,
    required this.tip,
    required this.imageAsset,
    required this.buttonLabel,
  });

  final String badge;
  final String tag;
  final String title;
  final String desc;
  final String tip;
  final String imageAsset;
  final String buttonLabel;
}

class IntroScreen extends StatefulWidget {
  const IntroScreen({super.key, required this.repository});

  final ColoringRepository repository;

  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen>
    with SingleTickerProviderStateMixin {
  int _currentIndex = 0;
  late final AnimationController _floatController;

  static const List<_IntroStepData> _steps = [
    _IntroStepData(
      badge: 'TUTORIAL 1 OF 4',
      tag: 'STEP 1 • COLORING MODES',
      title: 'Choose Your Style',
      desc:
          'Pick from favorite cartoon characters and themed drawings in Easy, Hard, and Color by Number modes!',
      tip:
          'Easy mode has large friendly outlines; Hard mode offers intricate detail.',
      imageAsset: 'assets/images/c1.png',
      buttonLabel: 'Next',
    ),
    _IntroStepData(
      badge: 'TUTORIAL 2 OF 4',
      tag: 'STEP 2 • COLOR BY NUMBER',
      title: 'Tap & Paint by Numbers',
      desc:
          'Select a numbered color palette and tap matching sections on canvas to bring the art alive effortlessly.',
      tip:
          'Matching sections are softly highlighted so you never miss a spot!',
      imageAsset: 'assets/images/c3.png',
      buttonLabel: 'Next',
    ),
    _IntroStepData(
      badge: 'TUTORIAL 3 OF 4',
      tag: 'STEP 3 • GLITTER & MAGIC BRUSHES',
      title: 'Sparkle & Magic Tools',
      desc:
          'Express yourself with 81 vibrant colors, adjustable opacity, precision bucket fills, freehand brush, and quick zoom.',
      tip:
          'Pinch with two fingers to zoom in and paint intricate details seamlessly.',
      imageAsset: 'assets/images/c4.png',
      buttonLabel: 'Next',
    ),
    _IntroStepData(
      badge: 'TUTORIAL 4 OF 4',
      tag: 'STEP 4 • SHOWCASE YOUR ART',
      title: 'Ready to Create?',
      desc:
          'Save your creations to your private gallery, export in crystal clear HD, and share with your friends!',
      tip: 'Your artistic adventure starts now. Have lots of fun!',
      imageAsset: 'assets/images/c2.png',
      buttonLabel: 'Start Coloring!',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _floatController.dispose();
    super.dispose();
  }

  Future<void> _goNext() async {
    if (_currentIndex < _steps.length - 1) {
      setState(() => _currentIndex++);
    } else {
      await _finishOnboarding();
    }
  }

  Future<void> _finishOnboarding() async {
    await widget.repository.markOnboardingComplete();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => HomeScreen(repository: widget.repository),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final step = _steps[_currentIndex];

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: AppTheme.introBackgroundGradient,
        ),
        child: Stack(
          children: [
            const Positioned(
              top: -60,
              right: -60,
              child: GlowOrb(
                size: 260,
                innerColor: Color(0x33EA81FC),
                midColor: Color(0x22BA4FEF),
                opacity: 0.45,
              ),
            ),
            const Positioned(
              bottom: -60,
              left: -80,
              child: GlowOrb(
                size: 300,
                innerColor: Color(0x33EA81FC),
                midColor: Color(0x22BA4FEF),
                opacity: 0.30,
              ),
            ),
            SafeArea(
              child: Column(
                children: [
                  // Header (step badge + next button + indicators)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0x25FFFFFF),
                                borderRadius: BorderRadius.circular(100),
                                border: Border.all(
                                  color: const Color(0x40FFFFFF),
                                ),
                              ),
                              child: Text(
                                step.badge,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.lavenderText,
                                ),
                              ),
                            ),
                            GestureDetector(
                              onTap: _goNext,
                              child: Container(
                                height: 38,
                                constraints: const BoxConstraints(minWidth: 96),
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 18),
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(100),
                                  gradient: const LinearGradient(
                                    begin: Alignment.bottomLeft,
                                    end: Alignment.topRight,
                                    colors: [
                                      Color(0xFFEA81FC),
                                      Color(0xFFBA4FEF),
                                      Color(0xFF7928CA),
                                    ],
                                  ),
                                  border: Border.all(
                                    color: const Color(0x80FFFFFF),
                                    width: 1.5,
                                  ),
                                ),
                                child: Text(
                                  step.buttonLabel,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(_steps.length, (i) {
                            final active = i == _currentIndex;
                            return AnimatedContainer(
                              duration: const Duration(milliseconds: 250),
                              margin: const EdgeInsets.symmetric(horizontal: 3),
                              width: active ? 24 : 8,
                              height: 8,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(100),
                                gradient: active
                                    ? const LinearGradient(
                                        colors: [
                                          Color(0xFFEA81FC),
                                          Color(0xFFA855F7),
                                        ],
                                      )
                                    : null,
                                color: active ? null : const Color(0x40FFFFFF),
                                border: active
                                    ? null
                                    : Border.all(
                                        color: const Color(0x25FFFFFF),
                                      ),
                              ),
                            );
                          }),
                        ),
                      ],
                    ),
                  ),
                  // Content Card
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 10,
                      ),
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 300),
                        transitionBuilder: (child, anim) => FadeTransition(
                          opacity: anim,
                          child: ScaleTransition(
                            scale: Tween<double>(begin: 0.96, end: 1.0)
                                .animate(anim),
                            child: child,
                          ),
                        ),
                        child: Container(
                          key: ValueKey(_currentIndex),
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 24,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0x24FFFFFF),
                            borderRadius: BorderRadius.circular(26),
                            border: Border.all(
                              color: const Color(0x48FFFFFF),
                              width: 1.5,
                            ),
                          ),
                          child: Column(
                            children: [
                              AnimatedBuilder(
                                animation: _floatController,
                                builder: (_, child) => Transform.translate(
                                  offset: Offset(
                                    0,
                                    -6 + (_floatController.value * 12),
                                  ),
                                  child: child,
                                ),
                                child: Container(
                                  width: 190,
                                  height: 190,
                                  padding: const EdgeInsets.all(14),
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
                                  child: ClipOval(
                                    child: Image.asset(
                                      step.imageAsset,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 18),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(12),
                                  gradient: const LinearGradient(
                                    colors: [
                                      Color(0x40EA81FC),
                                      Color(0x25BA4FEF),
                                    ],
                                  ),
                                  border: Border.all(
                                    color: const Color(0x80EA81FC),
                                  ),
                                ),
                                child: Text(
                                  step.tag,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFFF3E8FF),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                step.title,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 23,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                step.desc,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 14,
                                  height: 1.35,
                                  color: Color(0xFFD1D5DB),
                                ),
                              ),
                              const SizedBox(height: 18),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0x25FFFFFF),
                                  borderRadius: BorderRadius.circular(100),
                                  border: Border.all(
                                    color: const Color(0x40FFFFFF),
                                  ),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Text('💡 ',
                                        style: TextStyle(fontSize: 13)),
                                    Flexible(
                                      child: Text(
                                        step.tip,
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontStyle: FontStyle.italic,
                                          color: Color(0xFFE9D5FF),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: _finishOnboarding,
                    child: const Text(
                      'Skip Tutorial',
                      style: TextStyle(
                        color: AppTheme.subtleLavender,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
