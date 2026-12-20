import 'dart:math' as math;

/// Pure-Dart utility that maps ML Kit image-space pose coordinates into a
/// viewport rendered with `BoxFit.cover`, handling rotation and front-camera
/// mirroring.
abstract final class PoseCoordinateTransformer {
  /// Returns the upright image dimensions after accounting for rotation.
  static ({double width, double height}) rotatedImageSize({
    required double imageWidth,
    required double imageHeight,
    required int rotationDegrees,
    required bool swapDimensionsForRotation,
  }) {
    final normalizedRotation = ((rotationDegrees % 360) + 360) % 360;
    final shouldSwap =
        swapDimensionsForRotation &&
        (normalizedRotation == 90 || normalizedRotation == 270);

    if (shouldSwap) {
      return (width: imageHeight, height: imageWidth);
    }
    return (width: imageWidth, height: imageHeight);
  }

  /// Transforms a landmark point `(x, y)` from rotated image pixel coordinates
  /// into `(dx, dy)` inside a viewport of `(viewportWidth, viewportHeight)`
  /// that uses `BoxFit.cover`.
  static ({double dx, double dy}) mapToViewport({
    required double x,
    required double y,
    required double imageWidth,
    required double imageHeight,
    required int rotationDegrees,
    required bool swapDimensionsForRotation,
    required bool isMirrored,
    required double viewportWidth,
    required double viewportHeight,
  }) {
    final rotated = rotatedImageSize(
      imageWidth: imageWidth,
      imageHeight: imageHeight,
      rotationDegrees: rotationDegrees,
      swapDimensionsForRotation: swapDimensionsForRotation,
    );

    if (rotated.width <= 0 ||
        rotated.height <= 0 ||
        viewportWidth <= 0 ||
        viewportHeight <= 0) {
      return (dx: 0, dy: 0);
    }

    final scaleX = viewportWidth / rotated.width;
    final scaleY = viewportHeight / rotated.height;
    final scale = math.max(scaleX, scaleY);

    final scaledWidth = rotated.width * scale;
    final scaledHeight = rotated.height * scale;
    final offsetX = (viewportWidth - scaledWidth) / 2.0;
    final offsetY = (viewportHeight - scaledHeight) / 2.0;

    final adjustedX = isMirrored ? rotated.width - x : x;

    return (dx: adjustedX * scale + offsetX, dy: y * scale + offsetY);
  }
}
