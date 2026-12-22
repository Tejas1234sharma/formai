import 'package:flutter_test/flutter_test.dart';
import 'package:form_ai/features/pose/presentation/utils/pose_coordinate_transformer.dart';

void main() {
  group('PoseCoordinateTransformer', () {
    test('swaps width and height for 90 and 270 degree rotation on Android', () {
      final rotated90 = PoseCoordinateTransformer.rotatedImageSize(
        imageWidth: 640,
        imageHeight: 480,
        rotationDegrees: 90,
        swapDimensionsForRotation: true,
      );
      expect(rotated90.width, 480);
      expect(rotated90.height, 640);

      final rotated270 = PoseCoordinateTransformer.rotatedImageSize(
        imageWidth: 640,
        imageHeight: 480,
        rotationDegrees: 270,
        swapDimensionsForRotation: true,
      );
      expect(rotated270.width, 480);
      expect(rotated270.height, 640);

      final notSwappedIos = PoseCoordinateTransformer.rotatedImageSize(
        imageWidth: 480,
        imageHeight: 640,
        rotationDegrees: 90,
        swapDimensionsForRotation: false,
      );
      expect(notSwappedIos.width, 480);
      expect(notSwappedIos.height, 640);
    });

    test('maps back camera coordinates cleanly without mirroring', () {
      // Rotated image size is 480x640, exact match to viewport 480x640.
      final mapped = PoseCoordinateTransformer.mapToViewport(
        x: 120,
        y: 200,
        imageWidth: 640,
        imageHeight: 480,
        rotationDegrees: 90,
        swapDimensionsForRotation: true,
        isMirrored: false,
        viewportWidth: 480,
        viewportHeight: 640,
      );
      expect(mapped.dx, closeTo(120, 0.001));
      expect(mapped.dy, closeTo(200, 0.001));
    });

    test('mirrors x coordinate horizontally for front camera', () {
      final mapped = PoseCoordinateTransformer.mapToViewport(
        x: 120,
        y: 200,
        imageWidth: 640,
        imageHeight: 480,
        rotationDegrees: 270,
        swapDimensionsForRotation: true,
        isMirrored: true,
        viewportWidth: 480,
        viewportHeight: 640,
      );
      expect(mapped.dx, closeTo(360, 0.001));
      expect(mapped.dy, closeTo(200, 0.001));
    });

    test('applies BoxFit.cover horizontal crop offset for taller screens', () {
      // Rotated image: 480x640 (ratio 0.75).
      // Viewport: 360x800 (ratio 0.45, taller).
      // scale = max(360/480=0.75, 800/640=1.25) = 1.25.
      // scaledWidth = 600, offsetX = (360 - 600)/2 = -120.
      final center = PoseCoordinateTransformer.mapToViewport(
        x: 240,
        y: 320,
        imageWidth: 640,
        imageHeight: 480,
        rotationDegrees: 90,
        swapDimensionsForRotation: true,
        isMirrored: false,
        viewportWidth: 360,
        viewportHeight: 800,
      );
      expect(center.dx, closeTo(180, 0.001));
      expect(center.dy, closeTo(400, 0.001));

      final leftEdge = PoseCoordinateTransformer.mapToViewport(
        x: 0,
        y: 0,
        imageWidth: 640,
        imageHeight: 480,
        rotationDegrees: 90,
        swapDimensionsForRotation: true,
        isMirrored: false,
        viewportWidth: 360,
        viewportHeight: 800,
      );
      expect(leftEdge.dx, closeTo(-120, 0.001));
      expect(leftEdge.dy, closeTo(0, 0.001));
    });

    test('applies BoxFit.cover vertical crop offset for wider screens', () {
      // Rotated image: 480x640 (ratio 0.75).
      // Viewport: 960x640 (wider).
      // scale = max(960/480=2.0, 640/640=1.0) = 2.0.
      // scaledHeight = 1280, offsetY = (640 - 1280)/2 = -320.
      final center = PoseCoordinateTransformer.mapToViewport(
        x: 240,
        y: 320,
        imageWidth: 640,
        imageHeight: 480,
        rotationDegrees: 90,
        swapDimensionsForRotation: true,
        isMirrored: false,
        viewportWidth: 960,
        viewportHeight: 640,
      );
      expect(center.dx, closeTo(480, 0.001));
      expect(center.dy, closeTo(320, 0.001));
    });

    test('maps horizontal body inside portrait preview (back & mirrored front)', () {
      // Phone stays portrait (Android rotation 90° back, 270° front):
      // Raw frame 640x480 -> rotated portrait 480x640.
      // Viewport 360x800 (portrait): scale = 800/640 = 1.25, offsetX = (360-600)/2 = -120.
      // Horizontal body spans x=120..360 at y=400.
      final backShoulder = PoseCoordinateTransformer.mapToViewport(
        x: 120,
        y: 400,
        imageWidth: 640,
        imageHeight: 480,
        rotationDegrees: 90,
        swapDimensionsForRotation: true,
        isMirrored: false,
        viewportWidth: 360,
        viewportHeight: 800,
      );
      final backAnkle = PoseCoordinateTransformer.mapToViewport(
        x: 360,
        y: 400,
        imageWidth: 640,
        imageHeight: 480,
        rotationDegrees: 90,
        swapDimensionsForRotation: true,
        isMirrored: false,
        viewportWidth: 360,
        viewportHeight: 800,
      );
      expect(backShoulder.dx, closeTo(30, 0.001));
      expect(backAnkle.dx, closeTo(330, 0.001));
      expect(backShoulder.dy, closeTo(500, 0.001));
      expect(backAnkle.dy, closeTo(500, 0.001));

      // Front camera mirrors x: 480 - 120 = 360 -> 360*1.25 - 120 = 330.
      final frontShoulder = PoseCoordinateTransformer.mapToViewport(
        x: 120,
        y: 400,
        imageWidth: 640,
        imageHeight: 480,
        rotationDegrees: 270,
        swapDimensionsForRotation: true,
        isMirrored: true,
        viewportWidth: 360,
        viewportHeight: 800,
      );
      expect(frontShoulder.dx, closeTo(330, 0.001));
      expect(frontShoulder.dy, closeTo(500, 0.001));
    });

    test('maps horizontal landscape coordinates for back and mirrored front', () {
      // In landscapeLeft, Android compensated rotation is 0° (no swap).
      // Image: 640x480 (ratio 4/3). Viewport: 800x480 (wider).
      // scale = max(800/640 = 1.25, 480/480 = 1.0) = 1.25.
      // scaledHeight = 600, offsetY = (480 - 600)/2 = -60.
      final back = PoseCoordinateTransformer.mapToViewport(
        x: 320,
        y: 240,
        imageWidth: 640,
        imageHeight: 480,
        rotationDegrees: 0,
        swapDimensionsForRotation: true,
        isMirrored: false,
        viewportWidth: 800,
        viewportHeight: 480,
      );
      expect(back.dx, closeTo(400, 0.001));
      expect(back.dy, closeTo(240, 0.001));

      final front = PoseCoordinateTransformer.mapToViewport(
        x: 160,
        y: 240,
        imageWidth: 640,
        imageHeight: 480,
        rotationDegrees: 0,
        swapDimensionsForRotation: true,
        isMirrored: true,
        viewportWidth: 800,
        viewportHeight: 480,
      );
      // Mirrored x = 640 - 160 = 480 -> 480 * 1.25 = 600.
      expect(front.dx, closeTo(600, 0.001));
      expect(front.dy, closeTo(240, 0.001));
    });

    test('returns (0, 0) for zero-sized image or viewport', () {
      final result = PoseCoordinateTransformer.mapToViewport(
        x: 10,
        y: 20,
        imageWidth: 0,
        imageHeight: 0,
        rotationDegrees: 90,
        swapDimensionsForRotation: true,
        isMirrored: false,
        viewportWidth: 360,
        viewportHeight: 800,
      );
      expect(result.dx, 0);
      expect(result.dy, 0);
    });
  });
}
