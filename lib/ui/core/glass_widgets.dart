import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'app_theme.dart';

/// Ambient radial glow orb matching bg_glow_orb_*.xml.
class GlowOrb extends StatelessWidget {
  const GlowOrb({
    super.key,
    required this.size,
    required this.innerColor,
    required this.midColor,
    this.opacity = 1.0,
  });

  final double size;
  final Color innerColor;
  final Color midColor;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Opacity(
        opacity: opacity,
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(
              colors: [
                innerColor,
                midColor,
                const Color(0x00140626),
              ],
              stops: const [0.0, 0.5, 1.0],
            ),
          ),
        ),
      ),
    );
  }
}

/// Reusable dark-purple gradient backdrop with ambient blurred orbs (MainActivity & Gallery).
class StudioBackdrop extends StatelessWidget {
  const StudioBackdrop({
    super.key,
    required this.child,
    this.includePeachOrb = false,
  });

  final Widget child;
  final bool includePeachOrb;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: AppTheme.homeBackgroundGradient,
      ),
      child: Stack(
        children: [
          const Positioned(
            top: -70,
            right: -80,
            child: GlowOrb(
              size: 320,
              innerColor: Color(0x55FF2A85),
              midColor: Color(0x26D60295),
              opacity: 0.45,
            ),
          ),
          const Positioned(
            top: 220,
            left: -80,
            child: GlowOrb(
              size: 280,
              innerColor: Color(0x4500F0FF),
              midColor: Color(0x200080FF),
              opacity: 0.34,
            ),
          ),
          const Positioned(
            bottom: -80,
            right: -90,
            child: GlowOrb(
              size: 340,
              innerColor: Color(0x509C27B0),
              midColor: Color(0x25673AB7),
              opacity: 0.48,
            ),
          ),
          if (includePeachOrb)
            const Positioned(
              top: -60,
              left: 0,
              right: 0,
              child: Center(
                child: GlowOrb(
                  size: 240,
                  innerColor: Color(0x40FF7043),
                  midColor: Color(0x18FF5252),
                  opacity: 0.24,
                ),
              ),
            ),
          child,
        ],
      ),
    );
  }
}

/// Circular glassmorphic icon button matching bg_glass_circle_btn.xml.
class GlassCircleButton extends StatelessWidget {
  const GlassCircleButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.size = 42,
    this.tooltip,
  });

  final IconData icon;
  final VoidCallback onTap;
  final double size;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final button = Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        splashColor: const Color(0x40FFFFFF),
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: const Color(0x24FFFFFF),
            border: Border.all(
              color: const Color(0x50FFFFFF),
              width: 1.5,
            ),
          ),
          child: Icon(icon, color: Colors.white, size: size * 0.5),
        ),
      ),
    );
    if (tooltip != null) {
      return Tooltip(message: tooltip!, child: button);
    }
    return button;
  }
}

/// Pill glass button matching bg_header_action_pill.xml.
class GlassActionPill extends StatelessWidget {
  const GlassActionPill({
    super.key,
    required this.label,
    required this.onTap,
  });

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        splashColor: const Color(0x40FFFFFF),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: const Color(0x20FFFFFF),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0x48FFFFFF), width: 1.0),
          ),
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}

/// Converts raw RGBA8888 pixel buffer directly into a GPU-ready `ui.Image`.
Future<ui.Image> rgbaToUiImage(Uint8List rgba, int width, int height) {
  final completer = Completer<ui.Image>();
  ui.decodeImageFromPixels(
    rgba,
    width,
    height,
    ui.PixelFormat.rgba8888,
    completer.complete,
  );
  return completer.future;
}
