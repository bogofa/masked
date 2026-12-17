import 'dart:async';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../../data/models/coloring_image.dart';
import '../../../data/repositories/coloring_repository.dart';
import '../../../data/services/rate_app_service.dart';
import '../../../domain/flood_fill_engine.dart';
import '../../core/app_theme.dart';
import '../../core/color_palettes.dart';
import '../../core/glass_widgets.dart';
import '../my_work/full_screen_preview.dart';

enum _EditorTool { bucket, brush, eraser }

class ClassicEditorScreen extends StatefulWidget {
  const ClassicEditorScreen({
    super.key,
    required this.repository,
    required this.image,
  });

  final ColoringRepository repository;
  final ColoringImage image;

  @override
  State<ClassicEditorScreen> createState() => _ClassicEditorScreenState();
}

class _ClassicEditorScreenState extends State<ClassicEditorScreen> {
  static const int _maxUndoSteps = 20;

  bool _loading = true;
  bool _filling = false;
  bool _saving = false;
  String? _error;

  int _imgWidth = 0;
  int _imgHeight = 0;
  Uint8List? _originalRgba;
  Uint8List? _currentRgba;
  ui.Image? _displayImage;

  final List<Uint8List> _undoStack = [];
  final List<Uint8List> _redoStack = [];

  Color _selectedColor = const Color(0xFFFF0000);
  int _selectedOpacity = 255;
  _EditorTool _tool = _EditorTool.bucket;
  double _brushRadius = 16;
  bool _hasUnsavedChanges = false;

  final TransformationController _transformController =
      TransformationController();
  Offset? _lastBrushPoint;
  bool _brushStrokeActive = false;

  @override
  void initState() {
    super.initState();
    _selectedColor = AppColorPalettes.paintBrushColors[13]; // vibrant red
    _loadImage();
  }

  @override
  void dispose() {
    _displayImage?.dispose();
    _transformController.dispose();
    super.dispose();
  }

  Future<void> _loadImage() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final rawBytes =
          await widget.repository.downloadImageBytes(widget.image.path);
      final decoded = await compute(decodeCanvasImage, rawBytes);

      _imgWidth = decoded.width;
      _imgHeight = decoded.height;
      _originalRgba = Uint8List.fromList(decoded.rgbaBytes);

      // Restore previous coloring progress if available with matching dimensions.
      Uint8List workingRgba = Uint8List.fromList(decoded.rgbaBytes);
      final savedProgressBytes =
          await widget.repository.loadProgressPng(widget.image.id);
      if (savedProgressBytes != null) {
        try {
          final progressDecoded =
              await compute(decodeCanvasImage, savedProgressBytes);
          if (progressDecoded.width == _imgWidth &&
              progressDecoded.height == _imgHeight) {
            workingRgba = progressDecoded.rgbaBytes;
          }
        } catch (_) {
          // Ignore corrupt cached progress
        }
      }

      _currentRgba = workingRgba;
      _undoStack
        ..clear()
        ..add(Uint8List.fromList(workingRgba));
      _redoStack.clear();

      await _refreshDisplayImage();
      if (mounted) setState(() => _loading = false);
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = 'Could not load image.\n$e';
        });
      }
    }
  }

  Future<void> _refreshDisplayImage() async {
    final rgba = _currentRgba;
    if (rgba == null) return;
    final uiImg = await rgbaToUiImage(rgba, _imgWidth, _imgHeight);
    if (!mounted) {
      uiImg.dispose();
      return;
    }
    final old = _displayImage;
    setState(() => _displayImage = uiImg);
    old?.dispose();
  }

  void _pushUndoSnapshot() {
    final current = _currentRgba;
    if (current == null) return;
    if (_undoStack.length >= _maxUndoSteps) {
      _undoStack.removeAt(0);
    }
    _undoStack.add(Uint8List.fromList(current));
    _redoStack.clear();
  }

  Future<void> _undo() async {
    if (_undoStack.length <= 1) return;
    final popped = _undoStack.removeLast();
    _redoStack.add(popped);
    _currentRgba = Uint8List.fromList(_undoStack.last);
    await _refreshDisplayImage();
  }

  Future<void> _redo() async {
    if (_redoStack.isEmpty) return;
    final restored = _redoStack.removeLast();
    _undoStack.add(restored);
    _currentRgba = Uint8List.fromList(restored);
    await _refreshDisplayImage();
  }

  Future<void> _clearCanvas() async {
    final orig = _originalRgba;
    if (orig == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear Canvas?'),
        content: const Text('Reset this drawing back to its blank outlines?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    _currentRgba = Uint8List.fromList(orig);
    _pushUndoSnapshot();
    _hasUnsavedChanges = true;
    await _refreshDisplayImage();
    await widget.repository.deleteProgressPng(widget.image.id);
  }

  Future<void> _handleTapFill(Offset localPos, Size canvasSize) async {
    if (_filling || _currentRgba == null) return;
    final px = (localPos.dx / canvasSize.width * _imgWidth).floor();
    final py = (localPos.dy / canvasSize.height * _imgHeight).floor();
    if (px < 0 || px >= _imgWidth || py < 0 || py >= _imgHeight) return;

    setState(() => _filling = true);
    try {
      final isErase = _tool == _EditorTool.eraser;
      final fillColor = isErase ? Colors.white : _selectedColor;
      final req = FloodFillRequest(
        rgbaBytes: _currentRgba!,
        width: _imgWidth,
        height: _imgHeight,
        startX: px,
        startY: py,
        fillR: (fillColor.r * 255.0).round() & 0xFF,
        fillG: (fillColor.g * 255.0).round() & 0xFF,
        fillB: (fillColor.b * 255.0).round() & 0xFF,
        fillA: isErase ? 255 : _selectedOpacity,
      );

      final result = await compute(performFloodFill, req);
      if (result.changed && mounted) {
        _currentRgba = result.rgbaBytes;
        _pushUndoSnapshot();
        _hasUnsavedChanges = true;
        await _refreshDisplayImage();
      }
    } finally {
      if (mounted) setState(() => _filling = false);
    }
  }

  void _startBrushStroke(Offset localPos, Size canvasSize) {
    if (_currentRgba == null || _originalRgba == null) return;
    _brushStrokeActive = true;
    _lastBrushPoint = localPos;
    _applyBrushSegment(localPos, localPos, canvasSize);
  }

  void _updateBrushStroke(Offset localPos, Size canvasSize) {
    if (!_brushStrokeActive || _lastBrushPoint == null) return;
    _applyBrushSegment(_lastBrushPoint!, localPos, canvasSize);
    _lastBrushPoint = localPos;
  }

  void _endBrushStroke() {
    if (!_brushStrokeActive) return;
    _brushStrokeActive = false;
    _lastBrushPoint = null;
    _pushUndoSnapshot();
    _hasUnsavedChanges = true;
  }

  Future<void> _applyBrushSegment(
    Offset from,
    Offset to,
    Size canvasSize,
  ) async {
    final rgba = _currentRgba;
    final orig = _originalRgba;
    if (rgba == null || orig == null) return;

    final sx = _imgWidth / canvasSize.width;
    final sy = _imgHeight / canvasSize.height;
    final p1 = Offset(from.dx * sx, from.dy * sy);
    final p2 = Offset(to.dx * sx, to.dy * sy);
    final dist = (p2 - p1).distance;
    final radiusPx = (_brushRadius * sx).round().clamp(3, 60);
    final steps = (dist / (radiusPx * 0.35)).ceil().clamp(1, 80);

    final r = (_selectedColor.r * 255.0).round() & 0xFF;
    final g = (_selectedColor.g * 255.0).round() & 0xFF;
    final b = (_selectedColor.b * 255.0).round() & 0xFF;
    final isEraser = _tool == _EditorTool.eraser;

    for (var i = 0; i <= steps; i++) {
      final t = i / steps;
      final cx = (p1.dx + (p2.dx - p1.dx) * t).round();
      final cy = (p1.dy + (p2.dy - p1.dy) * t).round();
      paintBrushCircle(
        rgbaBytes: rgba,
        originalOutlineBytes: orig,
        width: _imgWidth,
        height: _imgHeight,
        centerX: cx,
        centerY: cy,
        radius: radiusPx,
        fillR: r,
        fillG: g,
        fillB: b,
        fillA: _selectedOpacity,
        isEraser: isEraser,
      );
    }
    await _refreshDisplayImage();
  }

  Future<void> _saveProgress() async {
    final rgba = _currentRgba;
    if (rgba == null || !_hasUnsavedChanges) return;
    try {
      final png = await compute(
        encodeRgbaToPng,
        DecodedCanvasImage(
          width: _imgWidth,
          height: _imgHeight,
          rgbaBytes: rgba,
        ),
      );
      await widget.repository.saveProgressPng(widget.image.id, png);
    } catch (_) {
      // Non-fatal
    }
  }

  Future<void> _saveMasterpiece() async {
    final rgba = _currentRgba;
    if (rgba == null || _saving) return;
    setState(() => _saving = true);
    try {
      final png = await compute(
        encodeRgbaToPng,
        DecodedCanvasImage(
          width: _imgWidth,
          height: _imgHeight,
          rgbaBytes: rgba,
        ),
      );
      await widget.repository.saveProgressPng(widget.image.id, png);
      final savedPath = await widget.repository.saveMasterpiece(png);
      _hasUnsavedChanges = false;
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
          SnackBar(content: Text('Failed to save artwork: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<bool> _confirmExit() async {
    await _saveProgress();
    if (!mounted) return true;
    final exit = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirm'),
        content: const Text(
          'Do you want to exit? Your coloring progress has been saved automatically.',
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
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final shouldPop = await _confirmExit();
        if (shouldPop && context.mounted) {
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF9FBFD),
        body: SafeArea(
          child: Stack(
            children: [
              Column(
                children: [
                  _buildTopBar(),
                  Expanded(child: _buildCanvasArea()),
                  _buildControlPanel(),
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
      ),
    );
  }

  Widget _buildTopBar() {
    return Material(
      elevation: 4,
      color: Colors.white,
      child: Container(
        height: 62,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          children: [
            _topIconBtn(
              icon: Icons.arrow_back_ios_new_rounded,
              color: const Color(0xFF1F2937),
              tooltip: 'Back',
              onTap: () async {
                final ok = await _confirmExit();
                if (ok && mounted) Navigator.of(context).pop();
              },
            ),
            const Spacer(),
            _topIconBtn(
              icon: Icons.undo_rounded,
              color: _undoStack.length > 1
                  ? AppTheme.neonBlue
                  : Colors.grey.shade400,
              tooltip: 'Undo',
              onTap: _undoStack.length > 1 ? _undo : null,
            ),
            const SizedBox(width: 8),
            _topIconBtn(
              icon: Icons.delete_sweep_rounded,
              color: Colors.redAccent,
              tooltip: 'Clear Canvas',
              onTap: _displayImage != null ? _clearCanvas : null,
            ),
            const SizedBox(width: 8),
            _topIconBtn(
              icon: Icons.redo_rounded,
              color: _redoStack.isNotEmpty
                  ? AppTheme.neonBlue
                  : Colors.grey.shade400,
              tooltip: 'Redo',
              onTap: _redoStack.isNotEmpty ? _redo : null,
            ),
            const Spacer(),
            _topIconBtn(
              icon: Icons.check_circle_rounded,
              color: const Color(0xFF16A34A),
              tooltip: 'Save Artwork',
              onTap: _displayImage != null ? _saveMasterpiece : null,
            ),
          ],
        ),
      ),
    );
  }

  Widget _topIconBtn({
    required IconData icon,
    required Color color,
    required String tooltip,
    required VoidCallback? onTap,
  }) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onTap,
      icon: Icon(icon, color: color, size: 28),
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
              'Loading coloring page...',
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
              const Icon(Icons.wifi_off_rounded, size: 48, color: Colors.grey),
              const SizedBox(height: 10),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xFF4B5563)),
              ),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: _loadImage,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    final uiImg = _displayImage;
    if (uiImg == null) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.all(12),
      child: Center(
        child: InteractiveViewer(
          transformationController: _transformController,
          minScale: 1.0,
          maxScale: 5.0,
          panEnabled: _tool == _EditorTool.bucket,
          child: AspectRatio(
            aspectRatio: _imgWidth / _imgHeight,
            child: LayoutBuilder(
              builder: (_, constraints) {
                final canvasSize = constraints.biggest;
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapUp: _tool == _EditorTool.bucket
                      ? (details) =>
                          _handleTapFill(details.localPosition, canvasSize)
                      : null,
                  onPanStart: _tool != _EditorTool.bucket
                      ? (details) =>
                          _startBrushStroke(details.localPosition, canvasSize)
                      : null,
                  onPanUpdate: _tool != _EditorTool.bucket
                      ? (details) =>
                          _updateBrushStroke(details.localPosition, canvasSize)
                      : null,
                  onPanEnd:
                      _tool != _EditorTool.bucket ? (_) => _endBrushStroke() : null,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x18000000),
                          blurRadius: 12,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: CustomPaint(
                      painter: _UiImagePainter(uiImg),
                      size: canvasSize,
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

  Widget _buildControlPanel() {
    return Container(
      color: const Color(0xFFF5F7FA),
      padding: const EdgeInsets.fromLTRB(0, 8, 0, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Tool selector row + Opacity / Brush Size slider
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              children: [
                _toolChip(
                  tool: _EditorTool.bucket,
                  icon: Icons.format_color_fill_rounded,
                  label: 'Fill',
                ),
                const SizedBox(width: 6),
                _toolChip(
                  tool: _EditorTool.brush,
                  icon: Icons.brush_rounded,
                  label: 'Brush',
                ),
                const SizedBox(width: 6),
                _toolChip(
                  tool: _EditorTool.eraser,
                  icon: Icons.auto_fix_normal_rounded,
                  label: 'Erase',
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Row(
                    children: [
                      const Icon(
                        Icons.opacity_rounded,
                        size: 16,
                        color: Color(0xFF4B5563),
                      ),
                      Expanded(
                        child: SliderTheme(
                          data: SliderTheme.of(context).copyWith(
                            trackHeight: 4,
                            thumbShape: const RoundSliderThumbShape(
                              enabledThumbRadius: 7,
                            ),
                            activeTrackColor: AppTheme.neonBlue,
                            inactiveTrackColor: const Color(0xFFCBD5E1),
                            thumbColor: AppTheme.neonBlue,
                          ),
                          child: Slider(
                            min: 40,
                            max: 255,
                            value: _selectedOpacity.toDouble(),
                            onChanged: (v) =>
                                setState(() => _selectedOpacity = v.round()),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (_tool != _EditorTool.bucket)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  const Text(
                    'Size',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF4B5563),
                    ),
                  ),
                  Expanded(
                    child: Slider(
                      min: 6,
                      max: 42,
                      value: _brushRadius,
                      activeColor: const Color(0xFF7C3AED),
                      onChanged: (v) => setState(() => _brushRadius = v),
                    ),
                  ),
                  Text(
                    '${_brushRadius.round()}',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF4B5563),
                    ),
                  ),
                ],
              ),
            ),
          // 81-Color Horizontal Palette matching item_color_palette.xml
          SizedBox(
            height: 56,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: AppColorPalettes.paintBrushColors.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, index) {
                final color = AppColorPalettes.paintBrushColors[index];
                final isSelected =
                    _tool != _EditorTool.eraser && _selectedColor == color;
                final isLight = color.computeLuminance() > 0.65;
                return GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedColor = color;
                      if (_tool == _EditorTool.eraser) {
                        _tool = _EditorTool.bucket;
                      }
                    });
                  },
                  child: Center(
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      width: isSelected ? 46 : 40,
                      height: isSelected ? 46 : 40,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: color,
                        border: Border.all(
                          color: isSelected
                              ? Colors.black87
                              : const Color(0x30000000),
                          width: isSelected ? 2.5 : 1.0,
                        ),
                        boxShadow: isSelected
                            ? [
                                BoxShadow(
                                  color: color.withAlpha(110),
                                  blurRadius: 8,
                                  spreadRadius: 1,
                                ),
                              ]
                            : null,
                      ),
                      child: isSelected
                          ? Icon(
                              Icons.check_rounded,
                              size: 22,
                              color: isLight ? Colors.black87 : Colors.white,
                            )
                          : null,
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _toolChip({
    required _EditorTool tool,
    required IconData icon,
    required String label,
  }) {
    final active = _tool == tool;
    return GestureDetector(
      onTap: () => setState(() => _tool = tool),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: active ? AppTheme.neonBlue : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: active ? AppTheme.neonBlue : const Color(0xFFD1D5DB),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 16,
              color: active ? Colors.white : const Color(0xFF374151),
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: active ? Colors.white : const Color(0xFF374151),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _UiImagePainter extends CustomPainter {
  const _UiImagePainter(this.image);

  final ui.Image image;

  @override
  void paint(Canvas canvas, Size size) {
    final src = Rect.fromLTWH(
      0,
      0,
      image.width.toDouble(),
      image.height.toDouble(),
    );
    final dst = Rect.fromLTWH(0, 0, size.width, size.height);
    canvas.drawImageRect(image, src, dst, Paint()..filterQuality = FilterQuality.medium);
  }

  @override
  bool shouldRepaint(covariant _UiImagePainter oldDelegate) =>
      oldDelegate.image != image;
}
