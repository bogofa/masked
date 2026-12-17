import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../../data/models/coloring_image.dart';
import '../../../data/repositories/coloring_repository.dart';
import '../../../data/services/rate_app_service.dart';
import '../../../domain/flood_fill_engine.dart';
import '../../../domain/number_color_engine.dart';
import '../../core/app_theme.dart';
import '../../core/glass_widgets.dart';
import '../my_work/full_screen_preview.dart';

class NumberEditorScreen extends StatefulWidget {
  const NumberEditorScreen({
    super.key,
    required this.repository,
    required this.image,
  });

  final ColoringRepository repository;
  final ColoringImage image;

  @override
  State<NumberEditorScreen> createState() => _NumberEditorScreenState();
}

class _NumberEditorScreenState extends State<NumberEditorScreen> {
  bool _loading = true;
  bool _saving = false;
  String? _error;

  NumberColorPuzzle? _puzzle;
  Uint8List? _revealedRgba;
  Uint8List? _boundaryRgba;

  ui.Image? _contourUiImage;
  ui.Image? _boundaryUiImage;
  ui.Image? _revealedUiImage;
  ui.Image? _highlightUiImage;

  int _selectedPaletteIndex = 0;
  Set<int> _completedPaletteIndices = {};
  double _currentZoom = 1.0;

  final TransformationController _transformController =
      TransformationController();

  @override
  void initState() {
    super.initState();
    _transformController.addListener(_onTransformChanged);
    _preparePuzzle();
  }

  void _onTransformChanged() {
    final scale = _transformController.value.getMaxScaleOnAxis();
    if ((scale - _currentZoom).abs() > 0.05) {
      setState(() => _currentZoom = scale);
    }
  }

  @override
  void dispose() {
    _transformController.removeListener(_onTransformChanged);
    _transformController.dispose();
    _contourUiImage?.dispose();
    _boundaryUiImage?.dispose();
    _revealedUiImage?.dispose();
    _highlightUiImage?.dispose();
    super.dispose();
  }

  Future<void> _preparePuzzle() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final rawBytes =
          await widget.repository.downloadImageBytes(widget.image.path);
      final puzzle = await compute(
        generateNumberColorPuzzle,
        NumberColorBuildRequest(
          rawImageBytes: rawBytes,
          imageIdentifier: widget.image.id,
        ),
      );

      final w = puzzle.width;
      final h = puzzle.height;
      final boundaryRgba = Uint8List.fromList(puzzle.boundaryRgba);
      var revealedRgba = Uint8List(w * h * 4);

      // Restore previous progress if dimensions match
      final savedProgress =
          await widget.repository.loadProgressPng(widget.image.id);
      if (savedProgress != null) {
        try {
          final decodedProg = await compute(decodeCanvasImage, savedProgress);
          if (decodedProg.width == w && decodedProg.height == h) {
            revealedRgba = decodedProg.rgbaBytes;
            final revealedRegions = <int>{};
            for (var i = 0; i < puzzle.regionLabels.length; i++) {
              if (revealedRgba[i * 4 + 3] != 0) {
                revealedRegions.add(puzzle.regionLabels[i]);
              }
            }
            for (final reg in revealedRegions) {
              clearRegionBoundariesInPlace(
                puzzle: puzzle,
                boundaryRgba: boundaryRgba,
                regionId: reg,
              );
            }
          }
        } catch (_) {}
      }

      final completed = computeCompletedPaletteIndices(
        puzzle: puzzle,
        revealedRgba: revealedRgba,
      );

      var initialIndex = 0;
      for (var i = 0; i < puzzle.paletteArgb.length; i++) {
        if (!completed.contains(i)) {
          initialIndex = i;
          break;
        }
      }

      final contourImg = await rgbaToUiImage(puzzle.contourRgba, w, h);
      final boundaryImg = await rgbaToUiImage(boundaryRgba, w, h);
      final revealedImg = await rgbaToUiImage(revealedRgba, w, h);
      final highlightBytes = buildHighlightRgba(
        puzzle: puzzle,
        selectedPaletteIdx: initialIndex,
        revealedRgba: revealedRgba,
      );
      final highlightImg = await rgbaToUiImage(highlightBytes, w, h);

      if (!mounted) {
        contourImg.dispose();
        boundaryImg.dispose();
        revealedImg.dispose();
        highlightImg.dispose();
        return;
      }

      setState(() {
        _puzzle = puzzle;
        _revealedRgba = revealedRgba;
        _boundaryRgba = boundaryRgba;
        _contourUiImage = contourImg;
        _boundaryUiImage = boundaryImg;
        _revealedUiImage = revealedImg;
        _highlightUiImage = highlightImg;
        _selectedPaletteIndex = initialIndex;
        _completedPaletteIndices = completed;
        _loading = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'Failed to build Color By Number puzzle.\n$e';
        });
      }
    }
  }

  Future<void> _selectPaletteIndex(int idx) async {
    final puzzle = _puzzle;
    final revealed = _revealedRgba;
    if (puzzle == null || revealed == null) return;

    final highlightBytes = buildHighlightRgba(
      puzzle: puzzle,
      selectedPaletteIdx: idx,
      revealedRgba: revealed,
    );
    final newHighlight =
        await rgbaToUiImage(highlightBytes, puzzle.width, puzzle.height);
    if (!mounted) {
      newHighlight.dispose();
      return;
    }
    final old = _highlightUiImage;
    setState(() {
      _selectedPaletteIndex = idx;
      _highlightUiImage = newHighlight;
    });
    old?.dispose();
  }

  Future<void> _handleTap(Offset localPos, Size canvasSize) async {
    final puzzle = _puzzle;
    final revealed = _revealedRgba;
    final boundary = _boundaryRgba;
    if (puzzle == null || revealed == null || boundary == null) return;

    final sx = (localPos.dx / canvasSize.width * puzzle.width).floor();
    final sy = (localPos.dy / canvasSize.height * puzzle.height).floor();
    if (sx < 0 || sx >= puzzle.width || sy < 0 || sy >= puzzle.height) return;

    final pixelIdx = sy * puzzle.width + sx;
    final regionId = puzzle.regionLabels[pixelIdx];
    if (regionId < 0) return;

    final paletteIdx = puzzle.regionPaletteMap[regionId];
    if (paletteIdx != _selectedPaletteIndex) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            duration: const Duration(milliseconds: 1200),
            content: Text(
              'Select number ${paletteIdx + 1} to color this part!',
            ),
          ),
        );
      return;
    }

    // Already revealed?
    if (revealed[pixelIdx * 4 + 3] != 0) return;

    // Reveal every pixel in this Voronoi region!
    final labels = puzzle.regionLabels;
    final scaled = puzzle.scaledRgba;
    for (var i = 0; i < labels.length; i++) {
      if (labels[i] == regionId) {
        final b = i * 4;
        revealed[b] = scaled[b];
        revealed[b + 1] = scaled[b + 1];
        revealed[b + 2] = scaled[b + 2];
        revealed[b + 3] = 255;
      }
    }

    clearRegionBoundariesInPlace(
      puzzle: puzzle,
      boundaryRgba: boundary,
      regionId: regionId,
    );

    final completed = computeCompletedPaletteIndices(
      puzzle: puzzle,
      revealedRgba: revealed,
    );

    final newRevealedImg =
        await rgbaToUiImage(revealed, puzzle.width, puzzle.height);
    final newBoundaryImg =
        await rgbaToUiImage(boundary, puzzle.width, puzzle.height);
    final highlightBytes = buildHighlightRgba(
      puzzle: puzzle,
      selectedPaletteIdx: _selectedPaletteIndex,
      revealedRgba: revealed,
    );
    final newHighlightImg =
        await rgbaToUiImage(highlightBytes, puzzle.width, puzzle.height);

    if (!mounted) {
      newRevealedImg.dispose();
      newBoundaryImg.dispose();
      newHighlightImg.dispose();
      return;
    }

    final oldRev = _revealedUiImage;
    final oldBound = _boundaryUiImage;
    final oldHigh = _highlightUiImage;
    final justFinishedAll =
        completed.length == puzzle.paletteArgb.length &&
        _completedPaletteIndices.length < puzzle.paletteArgb.length;

    setState(() {
      _revealedUiImage = newRevealedImg;
      _boundaryUiImage = newBoundaryImg;
      _highlightUiImage = newHighlightImg;
      _completedPaletteIndices = completed;
    });

    oldRev?.dispose();
    oldBound?.dispose();
    oldHigh?.dispose();

    // Save progress PNG in background
    _saveProgressInBackground(puzzle.width, puzzle.height, revealed);

    if (justFinishedAll) {
      _showCompletionCelebration();
    } else if (completed.contains(_selectedPaletteIndex)) {
      // Auto-advance to the next incomplete number for effortless play!
      for (var i = 0; i < puzzle.paletteArgb.length; i++) {
        if (!completed.contains(i)) {
          _selectPaletteIndex(i);
          break;
        }
      }
    }
  }

  Future<void> _saveProgressInBackground(
    int w,
    int h,
    Uint8List revealedRgba,
  ) async {
    try {
      final copy = Uint8List.fromList(revealedRgba);
      final png = await compute(
        encodeRgbaToPng,
        DecodedCanvasImage(width: w, height: h, rgbaBytes: copy),
      );
      await widget.repository.saveProgressPng(widget.image.id, png);
    } catch (_) {}
  }

  void _showCompletionCelebration() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('🎉 Masterpiece Complete!'),
        content: const Text(
          'You colored every single number! Would you like to save and share your artwork?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Keep Viewing'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              _saveArtwork();
            },
            child: const Text('Save & Share'),
          ),
        ],
      ),
    );
  }

  Future<void> _saveArtwork() async {
    final puzzle = _puzzle;
    final revealed = _revealedRgba;
    if (puzzle == null || revealed == null || _saving) return;
    setState(() => _saving = true);
    try {
      // Composite contour + revealed so uncolored areas stay crisp light grayscale
      final composite = Uint8List.fromList(puzzle.contourRgba);
      for (var i = 0; i < revealed.length; i += 4) {
        if (revealed[i + 3] != 0) {
          composite[i] = revealed[i];
          composite[i + 1] = revealed[i + 1];
          composite[i + 2] = revealed[i + 2];
          composite[i + 3] = 255;
        }
      }
      final png = await compute(
        encodeRgbaToPng,
        DecodedCanvasImage(
          width: puzzle.width,
          height: puzzle.height,
          rgbaBytes: composite,
        ),
      );
      final savedPath = await widget.repository.saveMasterpiece(png);
      unawaited(RateAppService.instance.recordPositiveMilestoneAndMaybePrompt());
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => FullScreenPreviewScreen(
            repository: widget.repository,
            filePath: savedPath,
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<bool> _confirmExit() async {
    final exit = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirm'),
        content: const Text(
          'Do you want to exit? Your Color By Number progress is saved.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Exit'),
          ),
        ],
      ),
    );
    return exit == true;
  }

  @override
  Widget build(BuildContext context) {
    final puzzle = _puzzle;
    final totalColors = puzzle?.paletteArgb.length ?? 0;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final ok = await _confirmExit();
        if (ok && context.mounted) Navigator.of(context).pop();
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Stack(
          children: [
            Column(
              children: [
                // Curved Header matching activity_number_editor.xml
                Container(
                  height: 112,
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    image: DecorationImage(
                      image: AssetImage('assets/images/ic_header_bg.png'),
                      fit: BoxFit.fill,
                    ),
                  ),
                  child: SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: Row(
                        children: [
                          GestureDetector(
                            onTap: () async {
                              final navigator = Navigator.of(context);
                              final ok = await _confirmExit();
                              if (ok && mounted) navigator.pop();
                            },
                            child: const Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.arrow_back_ios_new_rounded,
                                  color: Colors.white,
                                  size: 24,
                                ),
                                SizedBox(height: 2),
                                Text(
                                  'Back',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Text(
                                  'Color By Number',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                if (totalColors > 0)
                                  Text(
                                    '${_completedPaletteIndices.length} / $totalColors colors done',
                                    style: const TextStyle(
                                      color: Color(0xFFE0F2FE),
                                      fontSize: 12,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          GestureDetector(
                            onTap: _puzzle != null ? _saveArtwork : null,
                            child: const Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.save_alt_rounded,
                                  color: Colors.white,
                                  size: 24,
                                ),
                                SizedBox(height: 2),
                                Text(
                                  'Save',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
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
                // Main Interactive Color-By-Number Canvas
                Expanded(child: _buildCanvasArea()),
                // Curved Footer Palette matching activity_number_editor.xml
                _buildBottomPalette(puzzle),
              ],
            ),
            if (_saving)
              Container(
                color: const Color(0x88000000),
                child: const Center(
                  child: CircularProgressIndicator(color: AppTheme.neonCyan),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildCanvasArea() {
    if (_loading) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: AppTheme.neonBlue),
            SizedBox(height: 12),
            Text(
              'Generating numbered canvas...',
              style: TextStyle(color: Color(0xFF4B5563), fontSize: 13),
            ),
          ],
        ),
      );
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 48, color: Colors.grey),
              const SizedBox(height: 10),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xFF4B5563)),
              ),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: _preparePuzzle,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    final puzzle = _puzzle;
    final contour = _contourUiImage;
    final boundary = _boundaryUiImage;
    final revealed = _revealedUiImage;
    final highlight = _highlightUiImage;
    if (puzzle == null ||
        contour == null ||
        boundary == null ||
        revealed == null ||
        highlight == null) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.all(10),
      child: Center(
        child: InteractiveViewer(
          transformationController: _transformController,
          minScale: 0.7,
          maxScale: 6.0,
          child: AspectRatio(
            aspectRatio: puzzle.width / puzzle.height,
            child: LayoutBuilder(
              builder: (_, constraints) {
                final size = constraints.biggest;
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapUp: (details) =>
                      _handleTap(details.localPosition, size),
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x18000000),
                          blurRadius: 10,
                          offset: Offset(0, 3),
                        ),
                      ],
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: CustomPaint(
                      size: size,
                      painter: _NumberCanvasPainter(
                        puzzle: puzzle,
                        contourImage: contour,
                        boundaryImage: boundary,
                        revealedImage: revealed,
                        highlightImage: highlight,
                        revealedRgba: _revealedRgba!,
                        zoomScale: _currentZoom,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBottomPalette(NumberColorPuzzle? puzzle) {
    final colors = puzzle?.paletteArgb ?? const <int>[];
    return Container(
      height: 106,
      width: double.infinity,
      decoration: const BoxDecoration(
        image: DecorationImage(
          image: AssetImage('assets/images/ic_footer_bg.png'),
          fit: BoxFit.fill,
        ),
      ),
      child: SafeArea(
        top: false,
        child: colors.isEmpty
            ? const SizedBox.shrink()
            : ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                itemCount: colors.length,
                itemBuilder: (_, index) {
                  final color = Color(colors[index]);
                  final isSelected = index == _selectedPaletteIndex;
                  final isCompleted = _completedPaletteIndices.contains(index);
                  final r = (color.r * 255.0).round() & 0xFF;
                  final g = (color.g * 255.0).round() & 0xFF;
                  final b = (color.b * 255.0).round() & 0xFF;
                  final darkness =
                      1.0 - (0.299 * r + 0.587 * g + 0.114 * b) / 255.0;
                  final textColor =
                      darkness < 0.5 ? Colors.black : Colors.white;

                  return GestureDetector(
                    onTap: () => _selectPaletteIndex(index),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 7),
                      child: Center(
                        child: SizedBox(
                          width: 66,
                          height: 66,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              if (isSelected)
                                Container(
                                  width: 66,
                                  height: 66,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Colors.black.withAlpha(55),
                                    border: Border.all(
                                      color: Colors.white,
                                      width: 2.5,
                                    ),
                                  ),
                                ),
                              Container(
                                width: 54,
                                height: 54,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: color,
                                  border: Border.all(
                                    color: const Color(0x66FFFFFF),
                                    width: 1.5,
                                  ),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Color(0x33000000),
                                      blurRadius: 4,
                                      offset: Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: isCompleted
                                    ? Icon(
                                        Icons.check_rounded,
                                        color: textColor,
                                        size: 26,
                                      )
                                    : Text(
                                        '${index + 1}',
                                        style: TextStyle(
                                          fontSize: 17,
                                          fontWeight: FontWeight.bold,
                                          color: textColor,
                                        ),
                                      ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
      ),
    );
  }
}

class _NumberCanvasPainter extends CustomPainter {
  const _NumberCanvasPainter({
    required this.puzzle,
    required this.contourImage,
    required this.boundaryImage,
    required this.revealedImage,
    required this.highlightImage,
    required this.revealedRgba,
    required this.zoomScale,
  });

  final NumberColorPuzzle puzzle;
  final ui.Image contourImage;
  final ui.Image boundaryImage;
  final ui.Image revealedImage;
  final ui.Image highlightImage;
  final Uint8List revealedRgba;
  final double zoomScale;

  @override
  void paint(Canvas canvas, Size size) {
    final src = Rect.fromLTWH(
      0,
      0,
      puzzle.width.toDouble(),
      puzzle.height.toDouble(),
    );
    final dst = Rect.fromLTWH(0, 0, size.width, size.height);
    final paint = Paint()..filterQuality = FilterQuality.medium;

    // 1. Contour grayscale guide
    canvas.drawImageRect(contourImage, src, dst, paint);
    // 2. Voronoi boundary outlines
    canvas.drawImageRect(boundaryImage, src, dst, paint);
    // 3. Highlighted dotted overlay for selected color
    canvas.drawImageRect(highlightImage, src, dst, paint);
    // 4. Revealed full-color sections
    canvas.drawImageRect(revealedImage, src, dst, paint);

    // 5. Crisp centered numbers for every unrevealed region (matches NumbersOverlayView)
    final scaleX = size.width / puzzle.width;
    final scaleY = size.height / puzzle.height;

    for (final center in puzzle.centers) {
      final pIdx = center.y * puzzle.width + center.x;
      if (pIdx < 0 || pIdx * 4 + 3 >= revealedRgba.length) continue;
      if (revealedRgba[pIdx * 4 + 3] != 0) continue;

      final sqrtCount = math.sqrt(center.count.toDouble());
      if (sqrtCount * zoomScale <= 4.0) continue;

      final rawFontSize =
          (0.28 * sqrtCount).clamp(9.0, 22.0) / math.pow(zoomScale, 0.25);

      final tp = TextPainter(
        text: TextSpan(
          text: '${center.label + 1}',
          style: TextStyle(
            color: Colors.black87,
            fontSize: rawFontSize,
            fontWeight: FontWeight.bold,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      final dx = center.x * scaleX - tp.width / 2;
      final dy = center.y * scaleY - tp.height / 2;
      tp.paint(canvas, Offset(dx, dy));
    }
  }

  @override
  bool shouldRepaint(covariant _NumberCanvasPainter oldDelegate) {
    return oldDelegate.revealedImage != revealedImage ||
        oldDelegate.boundaryImage != boundaryImage ||
        oldDelegate.highlightImage != highlightImage ||
        oldDelegate.zoomScale != zoomScale;
  }
}
