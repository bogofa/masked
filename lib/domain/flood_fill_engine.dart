import 'dart:collection';
import 'dart:typed_data';
import 'package:image/image.dart' as img;

class DecodedCanvasImage {
  const DecodedCanvasImage({
    required this.width,
    required this.height,
    required this.rgbaBytes,
  });

  final int width;
  final int height;
  final Uint8List rgbaBytes;
}

class FloodFillRequest {
  const FloodFillRequest({
    required this.rgbaBytes,
    required this.width,
    required this.height,
    required this.startX,
    required this.startY,
    required this.fillR,
    required this.fillG,
    required this.fillB,
    required this.fillA,
    this.tolerance = 48,
    this.outlineThreshold = 110,
  });

  final Uint8List rgbaBytes;
  final int width;
  final int height;
  final int startX;
  final int startY;
  final int fillR;
  final int fillG;
  final int fillB;
  final int fillA;
  final int tolerance;
  final int outlineThreshold;
}

class FloodFillResult {
  const FloodFillResult({
    required this.rgbaBytes,
    required this.changed,
  });

  final Uint8List rgbaBytes;
  final bool changed;
}

/// Top-level function suitable for `compute()` to decode image bytes into RGBA.
DecodedCanvasImage decodeCanvasImage(Uint8List rawBytes) {
  final decoded = img.decodeImage(rawBytes);
  if (decoded == null) {
    throw Exception('Unable to decode image');
  }

  const maxDim = 1024;
  img.Image resized = decoded;
  if (decoded.width > maxDim || decoded.height > maxDim) {
    if (decoded.width >= decoded.height) {
      resized = img.copyResize(
        decoded,
        width: maxDim,
        interpolation: img.Interpolation.linear,
      );
    } else {
      resized = img.copyResize(
        decoded,
        height: maxDim,
        interpolation: img.Interpolation.linear,
      );
    }
  }

  final rgba = resized.convert(numChannels: 4);
  final bytes = Uint8List.fromList(rgba.toUint8List());
  return DecodedCanvasImage(
    width: rgba.width,
    height: rgba.height,
    rgbaBytes: bytes,
  );
}

/// Top-level function suitable for `compute()` to encode RGBA bytes to PNG.
Uint8List encodeRgbaToPng(DecodedCanvasImage data) {
  final image = img.Image.fromBytes(
    width: data.width,
    height: data.height,
    bytes: data.rgbaBytes.buffer,
    numChannels: 4,
    order: img.ChannelOrder.rgba,
  );
  return Uint8List.fromList(img.encodePng(image));
}

/// Fast iterative scanline flood-fill preserving black outlines (matches WTDrawingView).
FloodFillResult performFloodFill(FloodFillRequest req) {
  final w = req.width;
  final h = req.height;
  final sx = req.startX;
  final sy = req.startY;
  if (sx < 0 || sx >= w || sy < 0 || sy >= h) {
    return FloodFillResult(rgbaBytes: req.rgbaBytes, changed: false);
  }

  final pixels = Uint8List.fromList(req.rgbaBytes);
  final startIdx = (sy * w + sx) * 4;
  final targetR = pixels[startIdx];
  final targetG = pixels[startIdx + 1];
  final targetB = pixels[startIdx + 2];

  // Do not fill dark line-art outlines (matching WTDrawingView threshold 110).
  if (targetR < req.outlineThreshold &&
      targetG < req.outlineThreshold &&
      targetB < req.outlineThreshold) {
    return FloodFillResult(rgbaBytes: req.rgbaBytes, changed: false);
  }

  // Alpha-blend the chosen color onto white if opacity < 255, matching paint feel.
  final alpha = req.fillA / 255.0;
  final outR = (req.fillR * alpha + 255 * (1.0 - alpha)).round().clamp(0, 255);
  final outG = (req.fillG * alpha + 255 * (1.0 - alpha)).round().clamp(0, 255);
  final outB = (req.fillB * alpha + 255 * (1.0 - alpha)).round().clamp(0, 255);

  if ((targetR - outR).abs() <= 2 &&
      (targetG - outG).abs() <= 2 &&
      (targetB - outB).abs() <= 2) {
    return FloodFillResult(rgbaBytes: req.rgbaBytes, changed: false);
  }

  final visited = Uint8List(w * h);
  final tol = req.tolerance;
  final outline = req.outlineThreshold;

  bool matchesTarget(int pixelPos) {
    if (visited[pixelPos] != 0) return false;
    final i = pixelPos * 4;
    final r = pixels[i];
    final g = pixels[i + 1];
    final b = pixels[i + 2];
    if (r < outline && g < outline && b < outline) return false;
    return (r - targetR).abs() <= tol &&
        (g - targetG).abs() <= tol &&
        (b - targetB).abs() <= tol;
  }

  final queue = Queue<int>();
  queue.add(sy * w + sx);

  while (queue.isNotEmpty) {
    final pos = queue.removeFirst();
    final y = pos ~/ w;
    var x = pos % w;

    while (x > 0 && matchesTarget(y * w + x - 1)) {
      x--;
    }

    var spanAbove = false;
    var spanBelow = false;

    while (x < w && matchesTarget(y * w + x)) {
      final pIdx = y * w + x;
      visited[pIdx] = 1;
      final byteIdx = pIdx * 4;
      pixels[byteIdx] = outR;
      pixels[byteIdx + 1] = outG;
      pixels[byteIdx + 2] = outB;
      pixels[byteIdx + 3] = 255;

      if (y > 0) {
        final above = (y - 1) * w + x;
        final aboveMatches = matchesTarget(above);
        if (!spanAbove && aboveMatches) {
          queue.add(above);
          spanAbove = true;
        } else if (spanAbove && !aboveMatches) {
          spanAbove = false;
        }
      }

      if (y < h - 1) {
        final below = (y + 1) * w + x;
        final belowMatches = matchesTarget(below);
        if (!spanBelow && belowMatches) {
          queue.add(below);
          spanBelow = true;
        } else if (spanBelow && !belowMatches) {
          spanBelow = false;
        }
      }

      x++;
    }
  }

  return FloodFillResult(rgbaBytes: pixels, changed: true);
}

/// Paints a circular brush stroke onto RGBA bytes while protecting dark outlines.
void paintBrushCircle({
  required Uint8List rgbaBytes,
  required Uint8List originalOutlineBytes,
  required int width,
  required int height,
  required int centerX,
  required int centerY,
  required int radius,
  required int fillR,
  required int fillG,
  required int fillB,
  required int fillA,
  required bool isEraser,
  int outlineThreshold = 110,
}) {
  final r2 = radius * radius;
  final minX = (centerX - radius).clamp(0, width - 1);
  final maxX = (centerX + radius).clamp(0, width - 1);
  final minY = (centerY - radius).clamp(0, height - 1);
  final maxY = (centerY + radius).clamp(0, height - 1);

  final alpha = fillA / 255.0;

  for (var y = minY; y <= maxY; y++) {
    final dy = y - centerY;
    for (var x = minX; x <= maxX; x++) {
      final dx = x - centerX;
      if (dx * dx + dy * dy > r2) continue;

      final idx = (y * width + x) * 4;
      final origR = originalOutlineBytes[idx];
      final origG = originalOutlineBytes[idx + 1];
      final origB = originalOutlineBytes[idx + 2];

      // Preserve original black line art.
      if (origR < outlineThreshold &&
          origG < outlineThreshold &&
          origB < outlineThreshold) {
        continue;
      }

      if (isEraser) {
        rgbaBytes[idx] = origR;
        rgbaBytes[idx + 1] = origG;
        rgbaBytes[idx + 2] = origB;
        rgbaBytes[idx + 3] = 255;
      } else {
        rgbaBytes[idx] =
            (fillR * alpha + rgbaBytes[idx] * (1.0 - alpha)).round().clamp(0, 255);
        rgbaBytes[idx + 1] =
            (fillG * alpha + rgbaBytes[idx + 1] * (1.0 - alpha)).round().clamp(0, 255);
        rgbaBytes[idx + 2] =
            (fillB * alpha + rgbaBytes[idx + 2] * (1.0 - alpha)).round().clamp(0, 255);
        rgbaBytes[idx + 3] = 255;
      }
    }
  }
}
