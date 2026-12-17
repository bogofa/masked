import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import '../../../data/repositories/coloring_repository.dart';
import '../../../data/services/rate_app_service.dart';
import '../../core/app_theme.dart';
import '../../core/glass_widgets.dart';
import '../my_work/my_work_screen.dart';

enum HeroHeadgear { foxEars, phoenixCrest, dinoSpikes, catEars, starAntenna }

enum HeroMaskStyle { domino, winged, visor, star, none }

enum HeroExpression { happy, determined, starry, wink }

enum HeroEmblem { star, lightning, moon, flame, shield }

enum HeroBackdrop { midnightSky, neonGrid, starryGalaxy, sunsetRooftop }

class HeroAvatarConfig {
  const HeroAvatarConfig({
    this.headgear = HeroHeadgear.foxEars,
    this.mask = HeroMaskStyle.domino,
    this.expression = HeroExpression.happy,
    this.emblem = HeroEmblem.star,
    this.backdrop = HeroBackdrop.midnightSky,
    this.suitColor = const Color(0xFF028BFF),
    this.accentColor = const Color(0xFF00F5FF),
    this.skinColor = const Color(0xFFF6C6A5),
    this.heroName = 'Starlight Hero',
  });

  final HeroHeadgear headgear;
  final HeroMaskStyle mask;
  final HeroExpression expression;
  final HeroEmblem emblem;
  final HeroBackdrop backdrop;
  final Color suitColor;
  final Color accentColor;
  final Color skinColor;
  final String heroName;

  HeroAvatarConfig copyWith({
    HeroHeadgear? headgear,
    HeroMaskStyle? mask,
    HeroExpression? expression,
    HeroEmblem? emblem,
    HeroBackdrop? backdrop,
    Color? suitColor,
    Color? accentColor,
    Color? skinColor,
    String? heroName,
  }) {
    return HeroAvatarConfig(
      headgear: headgear ?? this.headgear,
      mask: mask ?? this.mask,
      expression: expression ?? this.expression,
      emblem: emblem ?? this.emblem,
      backdrop: backdrop ?? this.backdrop,
      suitColor: suitColor ?? this.suitColor,
      accentColor: accentColor ?? this.accentColor,
      skinColor: skinColor ?? this.skinColor,
      heroName: heroName ?? this.heroName,
    );
  }
}

class AvatarMakerScreen extends StatefulWidget {
  const AvatarMakerScreen({super.key, required this.repository});

  final ColoringRepository repository;

  @override
  State<AvatarMakerScreen> createState() => _AvatarMakerScreenState();
}

class _AvatarMakerScreenState extends State<AvatarMakerScreen> {
  final GlobalKey _canvasKey = GlobalKey();
  final math.Random _rng = math.Random();
  late final TextEditingController _nameController;

  HeroAvatarConfig _config = const HeroAvatarConfig();
  int _activeTab = 0;
  bool _saving = false;

  static const _tabs = [
    '🎧 Ears',
    '🎭 Mask',
    '😊 Eyes',
    '⚡ Emblem',
    '🎨 Colors',
    '🌌 Scene',
  ];

  static const _suitColors = [
    Color(0xFF028BFF),
    Color(0xFFFF2A85),
    Color(0xFF10B981),
    Color(0xFF8B5CF6),
    Color(0xFFF97316),
    Color(0xFFEF4444),
    Color(0xFF06B6D4),
    Color(0xFFEC4899),
  ];

  static const _accentColors = [
    Color(0xFF00F5FF),
    Color(0xFFFACC15),
    Color(0xFFEA81FC),
    Color(0xFF4ADE80),
    Color(0xFFFF6B6B),
    Color(0xFFFFFFFF),
    Color(0xFF38BDF8),
    Color(0xFFFB923C),
  ];

  static const _skinColors = [
    Color(0xFFFDE2CE),
    Color(0xFFF6C6A5),
    Color(0xFFE2A87D),
    Color(0xFFC68652),
    Color(0xFF8D5524),
    Color(0xFFD8D4FF), // fun cosmic skin!
  ];

  static const _randomNames = [
    'Starlight Fox',
    'Nova Phoenix',
    'Thunder Dino',
    'Comet Dash',
    'Moonbeam Kid',
    'Neon Guardian',
    'Sky Striker',
    'Aurora Ranger',
  ];

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: _config.heroName);
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _randomize() {
    final name = _randomNames[_rng.nextInt(_randomNames.length)];
    _nameController.text = name;
    setState(() {
      _config = HeroAvatarConfig(
        headgear:
            HeroHeadgear.values[_rng.nextInt(HeroHeadgear.values.length)],
        mask: HeroMaskStyle.values[_rng.nextInt(HeroMaskStyle.values.length)],
        expression:
            HeroExpression.values[_rng.nextInt(HeroExpression.values.length)],
        emblem: HeroEmblem.values[_rng.nextInt(HeroEmblem.values.length)],
        backdrop:
            HeroBackdrop.values[_rng.nextInt(HeroBackdrop.values.length)],
        suitColor: _suitColors[_rng.nextInt(_suitColors.length)],
        accentColor: _accentColors[_rng.nextInt(_accentColors.length)],
        skinColor: _skinColors[_rng.nextInt(_skinColors.length)],
        heroName: name,
      );
    });
  }

  Future<void> _saveAvatar() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final boundary =
          _canvasKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) {
        throw StateError('Avatar canvas not ready');
      }
      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) {
        throw StateError('Failed to encode PNG');
      }
      final Uint8List pngBytes = byteData.buffer.asUint8List();
      await widget.repository.saveMasterpiece(pngBytes);
      unawaited(RateAppService.instance.recordPositiveMilestoneAndMaybePrompt());
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Saved "${_config.heroName}" to My Creations!'),
          action: SnackBarAction(
            label: 'View',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => MyWorkScreen(repository: widget.repository),
                ),
              );
            },
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save avatar: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: StudioBackdrop(
        includePeachOrb: true,
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 680),
                      child: Column(
                        children: [
                          _buildPreviewCard(),
                          const SizedBox(height: 14),
                          _buildNameAndActionsRow(),
                          const SizedBox(height: 14),
                          _buildCategoryTabs(),
                          const SizedBox(height: 12),
                          _buildOptionPanel(),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Row(
        children: [
          GlassCircleButton(
            icon: Icons.arrow_back_ios_new_rounded,
            tooltip: 'Back',
            onTap: () => Navigator.of(context).pop(),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '🎭 Hero Avatar Maker',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                Text(
                  'Design your own Midnight Hero card',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppTheme.headerSubtitle,
                  ),
                ),
              ],
            ),
          ),
          GlassActionPill(
            label: _saving ? 'Saving...' : '💾 Save',
            onTap: _saveAvatar,
          ),
        ],
      ),
    );
  }

  Widget _buildPreviewCard() {
    return RepaintBoundary(
      key: _canvasKey,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Container(
          width: 280,
          height: 280,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0x66FFFFFF), width: 2),
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _HeroAvatarPainter(config: _config),
                ),
              ),
              Positioned(
                left: 12,
                right: 12,
                bottom: 10,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0x990B0217),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: _config.accentColor, width: 1.2),
                  ),
                  child: Text(
                    _config.heroName.trim().isEmpty
                        ? 'Midnight Hero'
                        : _config.heroName.trim(),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNameAndActionsRow() {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _nameController,
            maxLength: 22,
            style: const TextStyle(color: Colors.white, fontSize: 14),
            decoration: InputDecoration(
              counterText: '',
              hintText: 'Enter Hero Name...',
              hintStyle: const TextStyle(color: AppTheme.subtleLavender),
              filled: true,
              fillColor: const Color(0x22FFFFFF),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: Color(0x50FFFFFF)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: Color(0x50FFFFFF)),
              ),
            ),
            onChanged: (value) {
              setState(() => _config = _config.copyWith(heroName: value));
            },
          ),
        ),
        const SizedBox(width: 10),
        ElevatedButton.icon(
          onPressed: _randomize,
          icon: const Icon(Icons.casino_rounded, size: 18),
          label: const Text('Surprise'),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.neonPink,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryTabs() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: List.generate(_tabs.length, (i) {
          final selected = i == _activeTab;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(_tabs[i]),
              selected: selected,
              onSelected: (_) => setState(() => _activeTab = i),
              selectedColor: AppTheme.neonBlue,
              backgroundColor: const Color(0x24FFFFFF),
              labelStyle: TextStyle(
                color: Colors.white,
                fontWeight: selected ? FontWeight.bold : FontWeight.w500,
              ),
              side: BorderSide(
                color: selected ? AppTheme.neonCyan : const Color(0x45FFFFFF),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildOptionPanel() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0x20FFFFFF),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0x45FFFFFF)),
      ),
      child: switch (_activeTab) {
        0 => _buildChoiceWrap<HeroHeadgear>(
            title: 'Choose Hero Crest / Ears',
            values: HeroHeadgear.values,
            current: _config.headgear,
            labelOf: (v) => switch (v) {
              HeroHeadgear.foxEars => '🦊 Fox Ears',
              HeroHeadgear.phoenixCrest => '🦅 Phoenix Crest',
              HeroHeadgear.dinoSpikes => '🦖 Dino Spikes',
              HeroHeadgear.catEars => '🐱 Cat Ears',
              HeroHeadgear.starAntenna => '📡 Star Antenna',
            },
            onSelect: (v) => setState(() => _config = _config.copyWith(headgear: v)),
          ),
        1 => _buildChoiceWrap<HeroMaskStyle>(
            title: 'Choose Hero Mask',
            values: HeroMaskStyle.values,
            current: _config.mask,
            labelOf: (v) => switch (v) {
              HeroMaskStyle.domino => '🎭 Domino',
              HeroMaskStyle.winged => '🦋 Winged',
              HeroMaskStyle.visor => '🕶️ Cyber Visor',
              HeroMaskStyle.star => '⭐ Star Mask',
              HeroMaskStyle.none => '🙂 No Mask',
            },
            onSelect: (v) => setState(() => _config = _config.copyWith(mask: v)),
          ),
        2 => _buildChoiceWrap<HeroExpression>(
            title: 'Choose Expression',
            values: HeroExpression.values,
            current: _config.expression,
            labelOf: (v) => switch (v) {
              HeroExpression.happy => '😄 Happy',
              HeroExpression.determined => '😤 Brave',
              HeroExpression.starry => '🤩 Starry',
              HeroExpression.wink => '😉 Wink',
            },
            onSelect: (v) =>
                setState(() => _config = _config.copyWith(expression: v)),
          ),
        3 => _buildChoiceWrap<HeroEmblem>(
            title: 'Choose Chest Emblem',
            values: HeroEmblem.values,
            current: _config.emblem,
            labelOf: (v) => switch (v) {
              HeroEmblem.star => '⭐ Star',
              HeroEmblem.lightning => '⚡ Bolt',
              HeroEmblem.moon => '🌙 Moon',
              HeroEmblem.flame => '🔥 Flame',
              HeroEmblem.shield => '🛡️ Shield',
            },
            onSelect: (v) => setState(() => _config = _config.copyWith(emblem: v)),
          ),
        4 => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildColorRow(
                label: 'Suit Color',
                colors: _suitColors,
                selected: _config.suitColor,
                onSelect: (c) =>
                    setState(() => _config = _config.copyWith(suitColor: c)),
              ),
              const SizedBox(height: 14),
              _buildColorRow(
                label: 'Cape & Mask Accent',
                colors: _accentColors,
                selected: _config.accentColor,
                onSelect: (c) =>
                    setState(() => _config = _config.copyWith(accentColor: c)),
              ),
              const SizedBox(height: 14),
              _buildColorRow(
                label: 'Face Tone',
                colors: _skinColors,
                selected: _config.skinColor,
                onSelect: (c) =>
                    setState(() => _config = _config.copyWith(skinColor: c)),
              ),
            ],
          ),
        _ => _buildChoiceWrap<HeroBackdrop>(
            title: 'Choose Scene Backdrop',
            values: HeroBackdrop.values,
            current: _config.backdrop,
            labelOf: (v) => switch (v) {
              HeroBackdrop.midnightSky => '🌙 Midnight Sky',
              HeroBackdrop.neonGrid => '🌆 Neon Grid',
              HeroBackdrop.starryGalaxy => '🌌 Starry Galaxy',
              HeroBackdrop.sunsetRooftop => '🌇 Sunset Rooftop',
            },
            onSelect: (v) =>
                setState(() => _config = _config.copyWith(backdrop: v)),
          ),
      },
    );
  }

  Widget _buildChoiceWrap<T>({
    required String title,
    required List<T> values,
    required T current,
    required String Function(T) labelOf,
    required ValueChanged<T> onSelect,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: AppTheme.lavenderText,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: values.map((v) {
            final selected = v == current;
            return ChoiceChip(
              label: Text(labelOf(v)),
              selected: selected,
              onSelected: (_) => onSelect(v),
              selectedColor: AppTheme.neonPink,
              backgroundColor: const Color(0x28FFFFFF),
              labelStyle: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
              side: BorderSide(
                color: selected ? Colors.white : const Color(0x45FFFFFF),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildColorRow({
    required String label,
    required List<Color> colors,
    required Color selected,
    required ValueChanged<Color> onSelect,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: AppTheme.lavenderText,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: colors.map((c) {
            final isSelected = c.toARGB32() == selected.toARGB32();
            return GestureDetector(
              onTap: () => onSelect(c),
              child: Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: c,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isSelected ? Colors.white : const Color(0x55FFFFFF),
                    width: isSelected ? 3 : 1.5,
                  ),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: c.withValues(alpha: 0.7),
                            blurRadius: 10,
                          ),
                        ]
                      : null,
                ),
                child: isSelected
                    ? const Icon(Icons.check, size: 18, color: Colors.black87)
                    : null,
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}

class _HeroAvatarPainter extends CustomPainter {
  _HeroAvatarPainter({required this.config});

  final HeroAvatarConfig config;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;
    final cy = h * 0.44;

    _paintBackdrop(canvas, size);
    _paintCape(canvas, size, cx, cy);
    _paintSuit(canvas, size, cx, cy);
    _paintEmblem(canvas, Offset(cx, h * 0.74), w * 0.085);
    _paintHeadgearBack(canvas, cx, cy, w);
    _paintHead(canvas, cx, cy, w);
    _paintMask(canvas, cx, cy, w);
    _paintEyesAndMouth(canvas, cx, cy, w);
  }

  void _paintBackdrop(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final gradientColors = switch (config.backdrop) {
      HeroBackdrop.midnightSky => const [
          Color(0xFF1A0B3B),
          Color(0xFF2E1065),
          Color(0xFF0F172A),
        ],
      HeroBackdrop.neonGrid => const [
          Color(0xFF090D2E),
          Color(0xFF1E1B4B),
          Color(0xFF311042),
        ],
      HeroBackdrop.starryGalaxy => const [
          Color(0xFF0F0524),
          Color(0xFF4C1D95),
          Color(0xFF831843),
        ],
      HeroBackdrop.sunsetRooftop => const [
          Color(0xFF3B0764),
          Color(0xFF9D174D),
          Color(0xFFF97316),
        ],
    };

    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: gradientColors,
        ).createShader(rect),
    );

    if (config.backdrop == HeroBackdrop.neonGrid) {
      final gridPaint = Paint()
        ..color = config.accentColor.withValues(alpha: 0.22)
        ..strokeWidth = 1.2;
      for (var x = 0.0; x <= size.width; x += size.width / 8) {
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
      }
      for (var y = 0.0; y <= size.height; y += size.height / 8) {
        canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
      }
    }

    // Moon & stars
    final starPaint = Paint()..color = Colors.white.withValues(alpha: 0.8);
    const stars = [
      Offset(0.14, 0.14),
      Offset(0.26, 0.22),
      Offset(0.82, 0.18),
      Offset(0.74, 0.11),
      Offset(0.12, 0.42),
      Offset(0.89, 0.40),
    ];
    for (final s in stars) {
      canvas.drawCircle(
        Offset(size.width * s.dx, size.height * s.dy),
        2.5,
        starPaint,
      );
    }

    canvas.drawCircle(
      Offset(size.width * 0.83, size.height * 0.18),
      size.width * 0.07,
      Paint()..color = const Color(0xFFFEF08A).withValues(alpha: 0.85),
    );
  }

  void _paintCape(Canvas canvas, Size size, double cx, double cy) {
    final capePath = Path()
      ..moveTo(cx - size.width * 0.16, cy + size.height * 0.14)
      ..quadraticBezierTo(
        cx - size.width * 0.34,
        size.height * 0.68,
        cx - size.width * 0.30,
        size.height * 0.98,
      )
      ..lineTo(cx + size.width * 0.30, size.height * 0.98)
      ..quadraticBezierTo(
        cx + size.width * 0.34,
        size.height * 0.68,
        cx + size.width * 0.16,
        cy + size.height * 0.14,
      )
      ..close();
    canvas.drawPath(
      capePath,
      Paint()..color = config.accentColor.withValues(alpha: 0.9),
    );
  }

  void _paintSuit(Canvas canvas, Size size, double cx, double cy) {
    final bodyPath = Path()
      ..moveTo(cx - size.width * 0.20, size.height * 0.98)
      ..quadraticBezierTo(
        cx - size.width * 0.22,
        cy + size.height * 0.14,
        cx,
        cy + size.height * 0.14,
      )
      ..quadraticBezierTo(
        cx + size.width * 0.22,
        cy + size.height * 0.14,
        cx + size.width * 0.20,
        size.height * 0.98,
      )
      ..close();
    canvas.drawPath(bodyPath, Paint()..color = config.suitColor);

    // Belt/collar accent
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(cx, cy + size.height * 0.16),
          width: size.width * 0.19,
          height: size.height * 0.045,
        ),
        const Radius.circular(10),
      ),
      Paint()..color = config.accentColor,
    );
  }

  void _paintEmblem(Canvas canvas, Offset center, double radius) {
    canvas.drawCircle(
      center,
      radius * 1.15,
      Paint()..color = const Color(0xCC0F172A),
    );
    canvas.drawCircle(
      center,
      radius * 1.15,
      Paint()
        ..color = config.accentColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );

    final emblemPaint = Paint()..color = config.accentColor;
    switch (config.emblem) {
      case HeroEmblem.star:
        _drawStar(canvas, center, radius * 0.8, emblemPaint);
      case HeroEmblem.lightning:
        final bolt = Path()
          ..moveTo(center.dx + radius * 0.15, center.dy - radius * 0.75)
          ..lineTo(center.dx - radius * 0.45, center.dy + radius * 0.05)
          ..lineTo(center.dx + radius * 0.02, center.dy + radius * 0.05)
          ..lineTo(center.dx - radius * 0.15, center.dy + radius * 0.75)
          ..lineTo(center.dx + radius * 0.45, center.dy - radius * 0.05)
          ..lineTo(center.dx - radius * 0.02, center.dy - radius * 0.05)
          ..close();
        canvas.drawPath(bolt, emblemPaint);
      case HeroEmblem.moon:
        canvas.drawCircle(center, radius * 0.65, emblemPaint);
        canvas.drawCircle(
          center.translate(radius * 0.28, -radius * 0.1),
          radius * 0.55,
          Paint()..color = const Color(0xCC0F172A),
        );
      case HeroEmblem.flame:
        final flame = Path()
          ..moveTo(center.dx, center.dy - radius * 0.75)
          ..quadraticBezierTo(
            center.dx + radius * 0.65,
            center.dy - radius * 0.1,
            center.dx,
            center.dy + radius * 0.72,
          )
          ..quadraticBezierTo(
            center.dx - radius * 0.65,
            center.dy - radius * 0.1,
            center.dx,
            center.dy - radius * 0.75,
          )
          ..close();
        canvas.drawPath(flame, emblemPaint);
      case HeroEmblem.shield:
        final shield = Path()
          ..moveTo(center.dx - radius * 0.55, center.dy - radius * 0.55)
          ..lineTo(center.dx + radius * 0.55, center.dy - radius * 0.55)
          ..lineTo(center.dx + radius * 0.50, center.dy + radius * 0.1)
          ..lineTo(center.dx, center.dy + radius * 0.7)
          ..lineTo(center.dx - radius * 0.50, center.dy + radius * 0.1)
          ..close();
        canvas.drawPath(shield, emblemPaint);
    }
  }

  void _paintHeadgearBack(Canvas canvas, double cx, double cy, double w) {
    final r = w * 0.21;
    final suitPaint = Paint()..color = config.suitColor;
    final accentPaint = Paint()..color = config.accentColor;

    switch (config.headgear) {
      case HeroHeadgear.foxEars:
        for (final sign in [-1.0, 1.0]) {
          final ear = Path()
            ..moveTo(cx + sign * r * 0.35, cy - r * 0.75)
            ..lineTo(cx + sign * r * 0.95, cy - r * 1.55)
            ..lineTo(cx + sign * r * 0.95, cy - r * 0.45)
            ..close();
          canvas.drawPath(ear, suitPaint);
          final inner = Path()
            ..moveTo(cx + sign * r * 0.48, cy - r * 0.78)
            ..lineTo(cx + sign * r * 0.85, cy - r * 1.32)
            ..lineTo(cx + sign * r * 0.85, cy - r * 0.58)
            ..close();
          canvas.drawPath(inner, accentPaint);
        }
      case HeroHeadgear.catEars:
        for (final sign in [-1.0, 1.0]) {
          final ear = Path()
            ..moveTo(cx + sign * r * 0.30, cy - r * 0.75)
            ..quadraticBezierTo(
              cx + sign * r * 0.82,
              cy - r * 1.48,
              cx + sign * r * 0.92,
              cy - r * 0.50,
            )
            ..close();
          canvas.drawPath(ear, suitPaint);
        }
      case HeroHeadgear.phoenixCrest:
        for (var i = -1; i <= 1; i++) {
          final feather = Path()
            ..moveTo(cx + i * r * 0.25, cy - r * 0.85)
            ..quadraticBezierTo(
              cx + i * r * 0.65,
              cy - r * 1.65,
              cx + i * r * 0.15,
              cy - r * 1.25,
            )
            ..close();
          canvas.drawPath(feather, i == 0 ? accentPaint : suitPaint);
        }
      case HeroHeadgear.dinoSpikes:
        for (var i = -1; i <= 1; i++) {
          final spike = Path()
            ..moveTo(cx + i * r * 0.42 - r * 0.16, cy - r * 0.82)
            ..lineTo(cx + i * r * 0.48, cy - r * 1.45)
            ..lineTo(cx + i * r * 0.42 + r * 0.16, cy - r * 0.82)
            ..close();
          canvas.drawPath(spike, accentPaint);
        }
      case HeroHeadgear.starAntenna:
        canvas.drawLine(
          Offset(cx, cy - r * 0.9),
          Offset(cx, cy - r * 1.45),
          Paint()
            ..color = config.accentColor
            ..strokeWidth = 4
            ..strokeCap = StrokeCap.round,
        );
        _drawStar(canvas, Offset(cx, cy - r * 1.52), r * 0.28, accentPaint);
    }
  }

  void _paintHead(Canvas canvas, double cx, double cy, double w) {
    final r = w * 0.21;
    // Helmet / cowl rim
    canvas.drawCircle(
      Offset(cx, cy),
      r * 1.05,
      Paint()..color = config.suitColor,
    );
    // Face
    canvas.drawCircle(
      Offset(cx, cy + r * 0.08),
      r * 0.86,
      Paint()..color = config.skinColor,
    );
  }

  void _paintMask(Canvas canvas, double cx, double cy, double w) {
    final r = w * 0.21;
    final maskPaint = Paint()..color = config.suitColor.withValues(alpha: 0.95);
    final eyeY = cy - r * 0.03;

    switch (config.mask) {
      case HeroMaskStyle.domino:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(cx, eyeY),
              width: r * 1.45,
              height: r * 0.52,
            ),
            Radius.circular(r * 0.26),
          ),
          maskPaint,
        );
      case HeroMaskStyle.winged:
        final p = Path()
          ..moveTo(cx - r * 0.95, eyeY - r * 0.35)
          ..quadraticBezierTo(cx, eyeY - r * 0.12, cx + r * 0.95, eyeY - r * 0.35)
          ..lineTo(cx + r * 0.72, eyeY + r * 0.26)
          ..quadraticBezierTo(cx, eyeY + r * 0.12, cx - r * 0.72, eyeY + r * 0.26)
          ..close();
        canvas.drawPath(p, maskPaint);
      case HeroMaskStyle.visor:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(cx, eyeY),
              width: r * 1.50,
              height: r * 0.44,
            ),
            Radius.circular(r * 0.14),
          ),
          Paint()..color = config.accentColor.withValues(alpha: 0.85),
        );
      case HeroMaskStyle.star:
        _drawStar(
          canvas,
          Offset(cx - r * 0.34, eyeY),
          r * 0.34,
          maskPaint,
        );
        _drawStar(
          canvas,
          Offset(cx + r * 0.34, eyeY),
          r * 0.34,
          maskPaint,
        );
      case HeroMaskStyle.none:
        break;
    }
  }

  void _paintEyesAndMouth(Canvas canvas, double cx, double cy, double w) {
    final r = w * 0.21;
    final eyeY = cy - r * 0.03;
    final eyeOffset = r * 0.34;
    final whitePaint = Paint()..color = Colors.white;
    final pupilPaint = Paint()..color = const Color(0xFF111827);

    for (final sign in [-1.0, 1.0]) {
      final ex = cx + sign * eyeOffset;
      if (config.expression == HeroExpression.wink && sign > 0) {
        canvas.drawArc(
          Rect.fromCenter(
            center: Offset(ex, eyeY + 2),
            width: r * 0.28,
            height: r * 0.18,
          ),
          math.pi,
          math.pi,
          false,
          Paint()
            ..color = Colors.white
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3
            ..strokeCap = StrokeCap.round,
        );
      } else {
        canvas.drawCircle(Offset(ex, eyeY), r * 0.16, whitePaint);
        canvas.drawCircle(Offset(ex, eyeY), r * 0.09, pupilPaint);
        canvas.drawCircle(
          Offset(ex - r * 0.04, eyeY - r * 0.04),
          r * 0.03,
          whitePaint,
        );
        if (config.expression == HeroExpression.starry) {
          _drawStar(
            canvas,
            Offset(ex, eyeY),
            r * 0.08,
            Paint()..color = config.accentColor,
          );
        }
      }
    }

    // Mouth
    final mouthPaint = Paint()
      ..color = const Color(0xFF1F2937)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;

    final mouthCenter = Offset(cx, cy + r * 0.42);
    if (config.expression == HeroExpression.determined) {
      canvas.drawLine(
        mouthCenter.translate(-r * 0.20, 0),
        mouthCenter.translate(r * 0.20, -r * 0.05),
        mouthPaint,
      );
    } else {
      canvas.drawArc(
        Rect.fromCenter(
          center: mouthCenter,
          width: r * 0.46,
          height: r * 0.28,
        ),
        0.15,
        math.pi - 0.3,
        false,
        mouthPaint,
      );
    }
  }

  void _drawStar(Canvas canvas, Offset center, double radius, Paint paint) {
    final path = Path();
    const points = 5;
    final inner = radius * 0.45;
    for (var i = 0; i < points * 2; i++) {
      final r = i.isEven ? radius : inner;
      final angle = -math.pi / 2 + (i * math.pi / points);
      final x = center.dx + r * math.cos(angle);
      final y = center.dy + r * math.sin(angle);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _HeroAvatarPainter oldDelegate) =>
      oldDelegate.config != config;
}
