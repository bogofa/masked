import 'dart:math';
import 'dart:typed_data';
import 'package:image/image.dart' as img;

class RegionCenter {
  const RegionCenter({
    required this.regionId,
    required this.x,
    required this.y,
    required this.label,
    required this.count,
  });

  final int regionId;
  final int x;
  final int y;
  final int label;
  final int count;
}

class NumberColorBuildRequest {
  const NumberColorBuildRequest({
    required this.rawImageBytes,
    required this.imageIdentifier,
    this.maxSegDim = 680,
  });

  final Uint8List rawImageBytes;
  final String imageIdentifier;
  final int maxSegDim;
}

class NumberColorPuzzle {
  const NumberColorPuzzle({
    required this.width,
    required this.height,
    required this.scaledRgba,
    required this.contourRgba,
    required this.boundaryRgba,
    required this.regionLabels,
    required this.regionPaletteMap,
    required this.paletteArgb,
    required this.centers,
  });

  final int width;
  final int height;
  final Uint8List scaledRgba;
  final Uint8List contourRgba;
  final Uint8List boundaryRgba;
  final Int32List regionLabels;
  final Int32List regionPaletteMap;
  final List<int> paletteArgb;
  final List<RegionCenter> centers;
}

int _colorDistanceSq(int c1, int c2) {
  final dr = ((c1 >> 16) & 0xFF) - ((c2 >> 16) & 0xFF);
  final dg = ((c1 >> 8) & 0xFF) - ((c2 >> 8) & 0xFF);
  final db = (c1 & 0xFF) - (c2 & 0xFF);
  return dr * dr + dg * dg + db * db;
}

/// Deterministic Java-compatible string hashCode for stable Voronoi seeds.
int _stableSeed(String s) {
  var h = 0;
  for (var i = 0; i < s.length; i++) {
    h = ((31 * h) + s.codeUnitAt(i)) & 0x7FFFFFFF;
  }
  return h;
}

/// Exact port of NumberEditorActivity.GenerateNumberColorTask.
NumberColorPuzzle generateNumberColorPuzzle(NumberColorBuildRequest req) {
  final decoded = img.decodeImage(req.rawImageBytes);
  if (decoded == null) {
    throw Exception('Failed to decode image for Color By Number');
  }

  final aspect = decoded.width / decoded.height;
  int sw;
  int sh;
  if (decoded.width > decoded.height) {
    sw = min(decoded.width, req.maxSegDim);
    sh = max(1, (sw / aspect).round());
  } else {
    sh = min(decoded.height, req.maxSegDim);
    sw = max(1, (sh * aspect).round());
  }

  final resized = img.copyResize(
    decoded,
    width: sw,
    height: sh,
    interpolation: img.Interpolation.linear,
  ).convert(numChannels: 4);

  final scaledRgba = Uint8List.fromList(resized.toUint8List());
  final pixelCount = sw * sh;
  final labels = Int32List(pixelCount);

  const cols = 10;
  const rows = 12;
  const totalRegions = cols * rows; // 120

  final random = Random(_stableSeed(req.imageIdentifier));
  final cellW = sw / cols;
  final cellH = sh / rows;

  final siteX = Float64List(totalRegions);
  final siteY = Float64List(totalRegions);
  for (var r = 0; r < rows; r++) {
    for (var c = 0; c < cols; c++) {
      final idx = r * cols + c;
      siteX[idx] = (c + 0.1 + random.nextDouble() * 0.8) * cellW;
      siteY[idx] = (r + 0.1 + random.nextDouble() * 0.8) * cellH;
    }
  }

  final sumR = List<int>.filled(totalRegions, 0);
  final sumG = List<int>.filled(totalRegions, 0);
  final sumB = List<int>.filled(totalRegions, 0);
  final sumX = List<int>.filled(totalRegions, 0);
  final sumY = List<int>.filled(totalRegions, 0);
  final counts = Int32List(totalRegions);

  for (var y = 0; y < sh; y++) {
    final cellRow = (y / cellH).floor().clamp(0, rows - 1);
    for (var x = 0; x < sw; x++) {
      final cellCol = (x / cellW).floor().clamp(0, cols - 1);
      var bestDist = double.maxFinite;
      var bestSite = 0;

      for (var dr = -1; dr <= 1; dr++) {
        final nr = cellRow + dr;
        if (nr < 0 || nr >= rows) continue;
        for (var dc = -1; dc <= 1; dc++) {
          final nc = cellCol + dc;
          if (nc < 0 || nc >= cols) continue;
          final siteIdx = nr * cols + nc;
          final dx = x - siteX[siteIdx];
          final dy = y - siteY[siteIdx];
          final dist = dx * dx + dy * dy;
          if (dist < bestDist) {
            bestDist = dist;
            bestSite = siteIdx;
          }
        }
      }

      final pIdx = y * sw + x;
      labels[pIdx] = bestSite;
      final bIdx = pIdx * 4;
      sumR[bestSite] += scaledRgba[bIdx];
      sumG[bestSite] += scaledRgba[bIdx + 1];
      sumB[bestSite] += scaledRgba[bIdx + 2];
      sumX[bestSite] += x;
      sumY[bestSite] += y;
      counts[bestSite]++;
    }
  }

  // Target palette size: 40..50 (matches random.nextInt(11) + 40 in APK)
  final targetColors = random.nextInt(11) + 40;

  final avgColors = Int32List(totalRegions);
  final activeRegions = <int>[];
  for (var i = 0; i < totalRegions; i++) {
    if (counts[i] > 0) {
      final r = (sumR[i] ~/ counts[i]).clamp(0, 255);
      final g = (sumG[i] ~/ counts[i]).clamp(0, 255);
      final b = (sumB[i] ~/ counts[i]).clamp(0, 255);
      avgColors[i] = 0xFF000000 | (r << 16) | (g << 8) | b;
      activeRegions.add(i);
    }
  }

  final palette = <int>[for (final r in activeRegions) avgColors[r]];
  final mapping = List<int>.generate(activeRegions.length, (i) => i);

  while (palette.length > targetColors) {
    var bestA = -1;
    var bestB = -1;
    var bestDist = 1 << 30;
    for (var i = 0; i < palette.length; i++) {
      for (var j = i + 1; j < palette.length; j++) {
        final d = _colorDistanceSq(palette[i], palette[j]);
        if (d < bestDist) {
          bestDist = d;
          bestA = i;
          bestB = j;
        }
      }
    }
    if (bestA == -1) break;
    for (var i = 0; i < mapping.length; i++) {
      if (mapping[i] == bestB) {
        mapping[i] = bestA;
      } else if (mapping[i] > bestB) {
        mapping[i] = mapping[i] - 1;
      }
    }
    palette.removeAt(bestB);
  }

  final regionPaletteMap = Int32List(totalRegions)..fillRange(0, totalRegions, -1);
  final centers = <RegionCenter>[];
  for (var i = 0; i < activeRegions.length; i++) {
    final regionId = activeRegions[i];
    final paletteIdx = mapping[i];
    regionPaletteMap[regionId] = paletteIdx;
    final cnt = counts[regionId];
    centers.add(
      RegionCenter(
        regionId: regionId,
        x: sumX[regionId] ~/ cnt,
        y: sumY[regionId] ~/ cnt,
        label: paletteIdx,
        count: cnt,
      ),
    );
  }

  // Generate contour (light grayscale) and boundary (#80404040) RGBA buffers
  final contourRgba = Uint8List(pixelCount * 4);
  final boundaryRgba = Uint8List(pixelCount * 4);

  for (var y = 0; y < sh; y++) {
    for (var x = 0; x < sw; x++) {
      final pIdx = y * sw + x;
      final bIdx = pIdx * 4;
      final r = scaledRgba[bIdx];
      final g = scaledRgba[bIdx + 1];
      final b = scaledRgba[bIdx + 2];
      final luma = (r * 0.299 + g * 0.587 + b * 0.114).floor();
      final gray = (luma * 0.3 + 180).floor().clamp(0, 255);
      contourRgba[bIdx] = gray;
      contourRgba[bIdx + 1] = gray;
      contourRgba[bIdx + 2] = gray;
      contourRgba[bIdx + 3] = 255;

      final label = labels[pIdx];
      var isBorder = x < sw - 1 && labels[pIdx + 1] != label;
      if (!isBorder && y < sh - 1 && labels[pIdx + sw] != label) {
        isBorder = true;
      }
      if (isBorder) {
        boundaryRgba[bIdx] = 0x40;
        boundaryRgba[bIdx + 1] = 0x40;
        boundaryRgba[bIdx + 2] = 0x40;
        boundaryRgba[bIdx + 3] = 0x80;
      }
    }
  }

  return NumberColorPuzzle(
    width: sw,
    height: sh,
    scaledRgba: scaledRgba,
    contourRgba: contourRgba,
    boundaryRgba: boundaryRgba,
    regionLabels: labels,
    regionPaletteMap: regionPaletteMap,
    paletteArgb: palette,
    centers: centers,
  );
}

/// Builds the blue dotted highlight layer (#880091EA) for the selected palette index.
Uint8List buildHighlightRgba({
  required NumberColorPuzzle puzzle,
  required int selectedPaletteIdx,
  required Uint8List revealedRgba,
}) {
  final w = puzzle.width;
  final h = puzzle.height;
  final out = Uint8List(w * h * 4);
  if (selectedPaletteIdx < 0) return out;

  final labels = puzzle.regionLabels;
  final map = puzzle.regionPaletteMap;

  for (var y = 0; y < h; y++) {
    final dy = (y % 8) - 4.0;
    final dy2 = dy * dy;
    for (var x = 0; x < w; x++) {
      final pIdx = y * w + x;
      final bIdx = pIdx * 4;
      if (revealedRgba[bIdx + 3] != 0) continue;
      final reg = labels[pIdx];
      if (reg >= 0 && map[reg] == selectedPaletteIdx) {
        final dx = (x % 8) - 4.0;
        // (8 / 3.5)^2 = 5.224
        if (dx * dx + dy2 < 5.23) {
          out[bIdx] = 0x00;
          out[bIdx + 1] = 0x91;
          out[bIdx + 2] = 0xEA;
          out[bIdx + 3] = 0x88;
        }
      }
    }
  }
  return out;
}

/// Clears boundary pixels belonging to a revealed region.
void clearRegionBoundariesInPlace({
  required NumberColorPuzzle puzzle,
  required Uint8List boundaryRgba,
  required int regionId,
}) {
  final w = puzzle.width;
  final h = puzzle.height;
  final labels = puzzle.regionLabels;

  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final pIdx = y * w + x;
      final cur = labels[pIdx];
      var clear = cur == regionId;
      if (!clear && x < w - 1) {
        final right = labels[pIdx + 1];
        if ((cur == regionId && right != regionId) ||
            (right == regionId && cur != regionId)) {
          clear = true;
        }
      }
      if (!clear && y < h - 1) {
        final down = labels[pIdx + w];
        if ((cur == regionId && down != regionId) ||
            (down == regionId && cur != regionId)) {
          clear = true;
        }
      }
      if (clear) {
        final bIdx = pIdx * 4;
        boundaryRgba[bIdx] = 0;
        boundaryRgba[bIdx + 1] = 0;
        boundaryRgba[bIdx + 2] = 0;
        boundaryRgba[bIdx + 3] = 0;
      }
    }
  }
}

/// Computes which palette indices are 100% revealed.
Set<int> computeCompletedPaletteIndices({
  required NumberColorPuzzle puzzle,
  required Uint8List revealedRgba,
}) {
  final paletteCount = puzzle.paletteArgb.length;
  final remaining = Int32List(paletteCount);
  final labels = puzzle.regionLabels;
  final map = puzzle.regionPaletteMap;

  for (var i = 0; i < labels.length; i++) {
    final reg = labels[i];
    if (reg >= 0) {
      final pIdx = map[reg];
      if (pIdx >= 0 && pIdx < paletteCount && revealedRgba[i * 4 + 3] == 0) {
        remaining[pIdx]++;
      }
    }
  }

  final completed = <int>{};
  for (var i = 0; i < paletteCount; i++) {
    if (remaining[i] == 0) completed.add(i);
  }
  return completed;
}
