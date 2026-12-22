import 'package:camera/camera.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:form_ai/features/pose/data/datasources/camera_service.dart';
import 'package:form_ai/features/pose/domain/entities/camera_lens.dart';
import 'package:form_ai/features/pose/domain/entities/camera_permission_state.dart';
import 'package:form_ai/features/pose/domain/repositories/camera_permission_repository.dart';
import 'package:form_ai/features/pose/presentation/providers/camera_preview_controller.dart';
import 'package:form_ai/features/pose/presentation/providers/camera_preview_state.dart';
import 'package:material_ui/material_ui.dart';

class FakeCameraPermissionRepository implements CameraPermissionRepository {
  FakeCameraPermissionRepository({
    this.status = CameraPermissionState.unknown,
    this.requestResult = CameraPermissionState.granted,
  });

  CameraPermissionState status;
  CameraPermissionState requestResult;
  int checkCalls = 0;
  int requestCalls = 0;
  int openSettingsCalls = 0;

  @override
  Future<CameraPermissionState> checkStatus() async {
    checkCalls++;
    return status;
  }

  @override
  Future<CameraPermissionState> requestPermission() async {
    requestCalls++;
    status = requestResult;
    return requestResult;
  }

  @override
  Future<bool> openSettings() async {
    openSettingsCalls++;
    return true;
  }
}

class FakeCameraSession implements CameraSession {
  FakeCameraSession({
    required this.lens,
    this.onDispose,
    this.sensorOrientation = 90,
    this.deviceOrientation = DeviceOrientation.portraitUp,
  });

  @override
  final CameraLens lens;

  final void Function()? onDispose;

  @override
  double get aspectRatio => 16 / 9;

  @override
  final int sensorOrientation;

  @override
  final DeviceOrientation deviceOrientation;

  bool isDisposed = false;
  bool isStreaming = false;
  final List<DeviceOrientation> lockedOrientations = [];
  void Function(CameraImage image)? onFrame;

  @override
  Widget buildPreview() => SizedBox(key: ValueKey('preview-${lens.name}'));

  @override
  Future<void> startImageStream(void Function(CameraImage image) onFrame) async {
    isStreaming = true;
    this.onFrame = onFrame;
  }

  @override
  Future<void> stopImageStream() async {
    isStreaming = false;
    onFrame = null;
  }

  @override
  Future<void> lockOrientation(DeviceOrientation orientation) async {
    lockedOrientations.add(orientation);
  }

  void emitFrame(CameraImage image) {
    onFrame?.call(image);
  }

  @override
  Future<void> dispose() async {
    await stopImageStream();
    onDispose?.call();
    isDisposed = true;
  }
}

class FakeCameraService implements CameraService {
  FakeCameraService({
    this.lenses = const [CameraLens.front, CameraLens.back],
    this.throwOnOpen,
    this.onSessionDispose,
  });

  List<CameraLens> lenses;
  Object? throwOnOpen;
  void Function(CameraLens lens)? onSessionDispose;
  final List<CameraLens> openCalls = [];
  final List<FakeCameraSession> sessions = [];

  @override
  Future<List<CameraLens>> getAvailableLenses() async => lenses;

  @override
  Future<CameraSession> openCamera(CameraLens lens) async {
    openCalls.add(lens);
    if (throwOnOpen != null) {
      throw throwOnOpen!;
    }
    final session = FakeCameraSession(
      lens: lens,
      onDispose: () => onSessionDispose?.call(lens),
    );
    sessions.add(session);
    return session;
  }
}

Future<void> _flushMicrotasks() async {
  await Future<void>.delayed(Duration.zero);
  await Future<void>.delayed(Duration.zero);
}

void main() {
  group('CameraPreviewController', () {
    test('shows explanation first when permission is unknown', () async {
      final permissionRepo = FakeCameraPermissionRepository(
        status: CameraPermissionState.unknown,
      );
      final cameraService = FakeCameraService();
      final container = ProviderContainer(
        overrides: [
          cameraPermissionRepositoryProvider.overrideWithValue(permissionRepo),
          cameraServiceProvider.overrideWithValue(cameraService),
        ],
      );
      addTearDown(container.dispose);

      container.listen(cameraPreviewControllerProvider, (_, _) {});
      await _flushMicrotasks();

      expect(
        container.read(cameraPreviewControllerProvider),
        isA<CameraPermissionExplanation>(),
      );
      expect(permissionRepo.requestCalls, 0);
      expect(cameraService.openCalls, isEmpty);
    });

    test(
      'opens front camera after user grants permission from explanation',
      () async {
        final permissionRepo = FakeCameraPermissionRepository(
          status: CameraPermissionState.denied,
          requestResult: CameraPermissionState.granted,
        );
        final cameraService = FakeCameraService();
        final container = ProviderContainer(
          overrides: [
            cameraPermissionRepositoryProvider.overrideWithValue(
              permissionRepo,
            ),
            cameraServiceProvider.overrideWithValue(cameraService),
          ],
        );
        addTearDown(container.dispose);

        container.listen(cameraPreviewControllerProvider, (_, _) {});
        await _flushMicrotasks();
        expect(
          container.read(cameraPreviewControllerProvider),
          isA<CameraPermissionExplanation>(),
        );

        await container
            .read(cameraPreviewControllerProvider.notifier)
            .requestCameraPermission();

        final state = container.read(cameraPreviewControllerProvider);
        expect(state, isA<CameraReady>());
        final ready = state as CameraReady;
        expect(ready.activeLens, CameraLens.front);
        expect(ready.canSwitchCamera, isTrue);
        expect(cameraService.openCalls, [CameraLens.front]);
      },
    );

    test('reports denied and permanently denied states', () async {
      final permissionRepo = FakeCameraPermissionRepository(
        status: CameraPermissionState.denied,
        requestResult: CameraPermissionState.denied,
      );
      final cameraService = FakeCameraService();
      final container = ProviderContainer(
        overrides: [
          cameraPermissionRepositoryProvider.overrideWithValue(permissionRepo),
          cameraServiceProvider.overrideWithValue(cameraService),
        ],
      );
      addTearDown(container.dispose);

      container.listen(cameraPreviewControllerProvider, (_, _) {});
      await _flushMicrotasks();

      await container
          .read(cameraPreviewControllerProvider.notifier)
          .requestCameraPermission();

      final denied = container.read(cameraPreviewControllerProvider);
      expect(denied, isA<CameraPermissionDenied>());
      expect((denied as CameraPermissionDenied).isPermanentlyDenied, isFalse);

      permissionRepo.requestResult = CameraPermissionState.permanentlyDenied;
      await container
          .read(cameraPreviewControllerProvider.notifier)
          .requestCameraPermission();

      final permDenied = container.read(cameraPreviewControllerProvider);
      expect(permDenied, isA<CameraPermissionDenied>());
      expect(
        (permDenied as CameraPermissionDenied).isPermanentlyDenied,
        isTrue,
      );
    });

    test('switches camera and disposes previous session', () async {
      final permissionRepo = FakeCameraPermissionRepository(
        status: CameraPermissionState.granted,
      );
      final cameraService = FakeCameraService();
      final container = ProviderContainer(
        overrides: [
          cameraPermissionRepositoryProvider.overrideWithValue(permissionRepo),
          cameraServiceProvider.overrideWithValue(cameraService),
        ],
      );
      addTearDown(container.dispose);

      container.listen(cameraPreviewControllerProvider, (_, _) {});
      await _flushMicrotasks();

      final firstSession = cameraService.sessions.single;
      await container
          .read(cameraPreviewControllerProvider.notifier)
          .switchCamera();

      expect(firstSession.isDisposed, isTrue);
      final state = container.read(cameraPreviewControllerProvider);
      expect(state, isA<CameraReady>());
      expect((state as CameraReady).activeLens, CameraLens.back);
      expect(cameraService.openCalls, [CameraLens.front, CameraLens.back]);
    });

    test('pause releases camera and resume reopens it', () async {
      final permissionRepo = FakeCameraPermissionRepository(
        status: CameraPermissionState.granted,
      );
      final cameraService = FakeCameraService();
      final container = ProviderContainer(
        overrides: [
          cameraPermissionRepositoryProvider.overrideWithValue(permissionRepo),
          cameraServiceProvider.overrideWithValue(cameraService),
        ],
      );
      addTearDown(container.dispose);

      container.listen(cameraPreviewControllerProvider, (_, _) {});
      await _flushMicrotasks();

      final controller = container.read(
        cameraPreviewControllerProvider.notifier,
      );
      final firstSession = cameraService.sessions.single;

      await controller.pauseCamera();
      expect(firstSession.isDisposed, isTrue);

      await controller.resumeCamera();
      expect(cameraService.sessions.length, 2);
      expect(cameraService.sessions.last.isDisposed, isFalse);
      expect(
        container.read(cameraPreviewControllerProvider),
        isA<CameraReady>(),
      );
    });

    test('shows error when no camera is available', () async {
      final permissionRepo = FakeCameraPermissionRepository(
        status: CameraPermissionState.granted,
      );
      final cameraService = FakeCameraService(lenses: const []);
      final container = ProviderContainer(
        overrides: [
          cameraPermissionRepositoryProvider.overrideWithValue(permissionRepo),
          cameraServiceProvider.overrideWithValue(cameraService),
        ],
      );
      addTearDown(container.dispose);

      container.listen(cameraPreviewControllerProvider, (_, _) {});
      await _flushMicrotasks();

      expect(
        container.read(cameraPreviewControllerProvider),
        isA<CameraPreviewError>(),
      );
    });

    test('disposes active camera session when container disposes', () async {
      final permissionRepo = FakeCameraPermissionRepository(
        status: CameraPermissionState.granted,
      );
      final cameraService = FakeCameraService();
      final container = ProviderContainer(
        overrides: [
          cameraPermissionRepositoryProvider.overrideWithValue(permissionRepo),
          cameraServiceProvider.overrideWithValue(cameraService),
        ],
      );

      container.listen(cameraPreviewControllerProvider, (_, _) {});
      await _flushMicrotasks();

      final session = cameraService.sessions.single;
      container.dispose();
      await _flushMicrotasks();
      expect(session.isDisposed, isTrue);
    });

    test(
      'replaces CameraReady before disposing session on switch and pause',
      () async {
        final permissionRepo = FakeCameraPermissionRepository(
          status: CameraPermissionState.granted,
        );
        final statesDuringDispose = <CameraPreviewState>[];
        late ProviderContainer container;
        final cameraService = FakeCameraService(
          onSessionDispose: (_) {
            statesDuringDispose.add(
              container.read(cameraPreviewControllerProvider),
            );
          },
        );
        container = ProviderContainer(
          overrides: [
            cameraPermissionRepositoryProvider.overrideWithValue(
              permissionRepo,
            ),
            cameraServiceProvider.overrideWithValue(cameraService),
          ],
        );
        addTearDown(container.dispose);

        container.listen(cameraPreviewControllerProvider, (_, _) {});
        await _flushMicrotasks();

        final controller = container.read(
          cameraPreviewControllerProvider.notifier,
        );
        await controller.switchCamera();
        await controller.pauseCamera();

        expect(statesDuringDispose, hasLength(2));
        expect(statesDuringDispose[0], isNot(isA<CameraReady>()));
        expect(statesDuringDispose[1], isNot(isA<CameraReady>()));
      },
    );

    test(
      're-checks permission on resume after returning from permanently denied',
      () async {
        final permissionRepo = FakeCameraPermissionRepository(
          status: CameraPermissionState.permanentlyDenied,
        );
        final cameraService = FakeCameraService();
        final container = ProviderContainer(
          overrides: [
            cameraPermissionRepositoryProvider.overrideWithValue(
              permissionRepo,
            ),
            cameraServiceProvider.overrideWithValue(cameraService),
          ],
        );
        addTearDown(container.dispose);

        container.listen(cameraPreviewControllerProvider, (_, _) {});
        await _flushMicrotasks();

        expect(
          container.read(cameraPreviewControllerProvider),
          isA<CameraPermissionDenied>(),
        );

        permissionRepo.status = CameraPermissionState.granted;
        await container
            .read(cameraPreviewControllerProvider.notifier)
            .resumeCamera();

        expect(
          container.read(cameraPreviewControllerProvider),
          isA<CameraReady>(),
        );
      },
    );
  });
}
