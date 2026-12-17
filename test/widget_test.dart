import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:pj_masks_coloring_book/data/repositories/coloring_repository.dart';
import 'package:pj_masks_coloring_book/domain/flood_fill_engine.dart';
import 'package:pj_masks_coloring_book/domain/number_color_engine.dart';
import 'package:pj_masks_coloring_book/ui/core/color_palettes.dart';
import 'package:pj_masks_coloring_book/ui/features/avatar_maker/avatar_maker_screen.dart';
import 'package:pj_masks_coloring_book/ui/features/home/home_screen.dart';
import 'package:pj_masks_coloring_book/ui/features/quiz/hero_quiz_screen.dart';

import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('FloodFillEngine', () {
    test('fills white interior while respecting black outline barrier', () {
      // 10x10 white canvas with a vertical black barrier at x = 5
      const w = 10;
      const h = 10;
      final rgba = Uint8List(w * h * 4);
      for (var y = 0; y < h; y++) {
        for (var x = 0; x < w; x++) {
          final i = (y * w + x) * 4;
          final isLine = x == 5;
          rgba[i] = isLine ? 0 : 255;
          rgba[i + 1] = isLine ? 0 : 255;
          rgba[i + 2] = isLine ? 0 : 255;
          rgba[i + 3] = 255;
        }
      }

      final res = performFloodFill(
        FloodFillRequest(
          rgbaBytes: rgba,
          width: w,
          height: h,
          startX: 2,
          startY: 5,
          fillR: 255,
          fillG: 0,
          fillB: 0,
          fillA: 255,
        ),
      );

      expect(res.changed, isTrue);
      // Left side (x = 2, y = 5) is filled red
      final leftIdx = (5 * w + 2) * 4;
      expect(res.rgbaBytes[leftIdx], 255);
      expect(res.rgbaBytes[leftIdx + 1], 0);
      expect(res.rgbaBytes[leftIdx + 2], 0);

      // Barrier (x = 5, y = 5) remains black
      final lineIdx = (5 * w + 5) * 4;
      expect(res.rgbaBytes[lineIdx], 0);

      // Right side (x = 8, y = 5) remains untouched white
      final rightIdx = (5 * w + 8) * 4;
      expect(res.rgbaBytes[rightIdx], 255);
      expect(res.rgbaBytes[rightIdx + 1], 255);
      expect(res.rgbaBytes[rightIdx + 2], 255);
    });

    test('refuses to fill directly on dark outline pixel', () {
      final rgba = Uint8List(4 * 4 * 4); // all black (0,0,0,0)
      for (var i = 3; i < rgba.length; i += 4) {
        rgba[i] = 255;
      }
      final res = performFloodFill(
        FloodFillRequest(
          rgbaBytes: rgba,
          width: 4,
          height: 4,
          startX: 1,
          startY: 1,
          fillR: 0,
          fillG: 255,
          fillB: 0,
          fillA: 255,
        ),
      );
      expect(res.changed, isFalse);
    });
  });

  group('NumberColorEngine', () {
    test('generates deterministic Voronoi puzzle and tracks completion', () {
      // Synthesize a colorful 64x64 PNG test image
      final testImg = img.Image(width: 64, height: 64);
      for (var y = 0; y < 64; y++) {
        for (var x = 0; x < 64; x++) {
          testImg.setPixelRgba(x, y, (x * 4) & 255, (y * 4) & 255, 180, 255);
        }
      }
      final pngBytes = Uint8List.fromList(img.encodePng(testImg));

      final puzzle = generateNumberColorPuzzle(
        NumberColorBuildRequest(
          rawImageBytes: pngBytes,
          imageIdentifier: 'sample_test_image',
          maxSegDim: 64,
        ),
      );

      expect(puzzle.width, 64);
      expect(puzzle.height, 64);
      expect(puzzle.paletteArgb.length, inInclusiveRange(40, 50));
      expect(puzzle.centers, isNotEmpty);

      final emptyRevealed = Uint8List(64 * 64 * 4);
      final completedNone = computeCompletedPaletteIndices(
        puzzle: puzzle,
        revealedRgba: emptyRevealed,
      );
      expect(completedNone, isEmpty);

      final highlight = buildHighlightRgba(
        puzzle: puzzle,
        selectedPaletteIdx: 0,
        revealedRgba: emptyRevealed,
      );
      expect(highlight.length, 64 * 64 * 4);
    });
  });

  test('Color palette contains all 81 original brush colors', () {
    expect(AppColorPalettes.paintBrushColors.length, 81);
  });

  testWidgets('HomeScreen displays all coloring modes and hero activities', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: HomeScreen(repository: ColoringRepository()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('✨ Coloring STUDIO'), findsOneWidget);
    expect(find.text('Classic Easy'), findsOneWidget);
    expect(find.text('Classic Hard'), findsOneWidget);
    expect(find.text('Color By Number'), findsOneWidget);
    expect(find.text('My Creations'), findsOneWidget);
    expect(find.text('Avatar Maker'), findsOneWidget);
    expect(find.text('Midnight Quiz'), findsOneWidget);
  });

  testWidgets('HeroQuizScreen supports trivia and personality quiz modes', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: HeroQuizScreen(repository: ColoringRepository()),
      ),
    );
    await tester.pump();

    expect(find.text('⚡ Midnight Hero Quiz'), findsOneWidget);
    expect(find.text('Question 1 / 8'), findsOneWidget);

    await tester.tap(find.text('Red + Blue'));
    await tester.pump();
    expect(find.text('Next Question →'), findsOneWidget);

    await tester.tap(find.text('🦸 Which Hero Are You?'));
    await tester.pump();
    expect(find.text('Step 1 of 5'), findsOneWidget);
  });

  testWidgets('AvatarMakerScreen renders and updates hero name and tabs', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: AvatarMakerScreen(repository: ColoringRepository()),
      ),
    );
    await tester.pump();

    expect(find.text('🎭 Hero Avatar Maker'), findsOneWidget);
    expect(find.text('Starlight Hero'), findsWidgets);

    await tester.enterText(find.byType(TextField), 'Neon Fox');
    await tester.pump();
    expect(find.text('Neon Fox'), findsWidgets);

    await tester.tap(find.text('🎭 Mask'));
    await tester.pump();
    expect(find.text('Choose Hero Mask'), findsOneWidget);
  });
}
