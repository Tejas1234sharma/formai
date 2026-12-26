import 'dart:async';

import 'package:chewie/chewie.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/motion.dart';
import '../../domain/entities/exercise_info.dart';
import 'exercise_visuals.dart';

/// Optional factory for creating a [VideoPlayerController] (overridden in tests).
typedef ExerciseVideoControllerFactory = VideoPlayerController Function(Uri uri);

enum _VideoLoadState { idle, loading, playing, error }

/// Minimalist 16:9 inline video guide card with lazy loading, looping playback,
/// loading spinner, offline/error retry state, and monochrome fallback.
class ExerciseVideoCard extends StatefulWidget {
  const ExerciseVideoCard({
    required this.info,
    this.controllerFactory,
    super.key,
  });

  final ExerciseInfo info;
  final ExerciseVideoControllerFactory? controllerFactory;

  @override
  State<ExerciseVideoCard> createState() => _ExerciseVideoCardState();
}

class _ExerciseVideoCardState extends State<ExerciseVideoCard>
    with WidgetsBindingObserver {
  VideoPlayerController? _videoController;
  ChewieController? _chewieController;
  _VideoLoadState _loadState = _VideoLoadState.idle;
  int _initToken = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didUpdateWidget(covariant ExerciseVideoCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.info.effectiveVideoUrl != widget.info.effectiveVideoUrl) {
      unawaited(_disposeControllers());
      _loadState = _VideoLoadState.idle;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.inactive:
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
      case AppLifecycleState.detached:
        _pausePlayback();
      case AppLifecycleState.resumed:
        break;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _initToken++;
    _chewieController?.dispose();
    _chewieController = null;
    final vc = _videoController;
    _videoController = null;
    if (vc != null) {
      unawaited(vc.dispose());
    }
    super.dispose();
  }

  void _pausePlayback() {
    final vc = _videoController;
    if (vc != null && vc.value.isInitialized && vc.value.isPlaying) {
      unawaited(vc.pause());
    }
  }

  Future<void> _disposeControllers() async {
    _initToken++;
    final chewie = _chewieController;
    final vc = _videoController;
    _chewieController = null;
    _videoController = null;
    chewie?.dispose();
    if (vc != null) {
      await vc.dispose();
    }
  }

  Future<void> _startPlayback() async {
    final rawUrl = widget.info.effectiveVideoUrl;
    if (rawUrl == null || _loadState == _VideoLoadState.loading) return;

    await _disposeControllers();
    final token = ++_initToken;

    if (!mounted) return;
    setState(() => _loadState = _VideoLoadState.loading);

    VideoPlayerController? videoController;
    try {
      final isAsset = rawUrl.startsWith('assets/');
      final factory = widget.controllerFactory;
      if (factory != null) {
        videoController = factory(Uri.parse(rawUrl));
      } else if (isAsset) {
        videoController = VideoPlayerController.asset(rawUrl);
      } else {
        final uri = Uri.parse(rawUrl);
        if (!uri.hasScheme || uri.host.isEmpty) {
          throw const FormatException('Invalid video URL');
        }
        videoController = VideoPlayerController.networkUrl(uri);
      }

      await videoController.initialize();
      if (!mounted || token != _initToken) {
        await videoController.dispose();
        return;
      }

      final aspect = videoController.value.aspectRatio;
      final chewieController = ChewieController(
        videoPlayerController: videoController,
        aspectRatio: aspect > 0 ? aspect : 16 / 9,
        autoPlay: true,
        looping: true,
        showControls: true,
        allowMuting: true,
        allowFullScreen: true,
        deviceOrientationsOnEnterFullScreen: const [
          DeviceOrientation.portraitUp,
        ],
        deviceOrientationsAfterFullScreen: const [
          DeviceOrientation.portraitUp,
        ],
        materialProgressColors: ChewieProgressColors(
          playedColor: AppColors.accent,
          handleColor: AppColors.accent,
          bufferedColor: Colors.white38,
          backgroundColor: Colors.white24,
        ),
        placeholder: const ColoredBox(color: Colors.black),
        errorBuilder: (context, errorMessage) => _ErrorSurface(
          onRetry: () => unawaited(_startPlayback()),
        ),
      );

      setState(() {
        _videoController = videoController;
        _chewieController = chewieController;
        _loadState = _VideoLoadState.playing;
      });
    } catch (_) {
      if (videoController != null) {
        await videoController.dispose();
      }
      if (!mounted || token != _initToken) return;
      setState(() => _loadState = _VideoLoadState.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final info = widget.info;

    return Container(
      key: const ValueKey('exercise-video-card'),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        border: Border.all(color: colorScheme.outline, width: 1),
      ),
      child: AspectRatio(
        aspectRatio: 16 / 9,
        child: !info.hasVideo
            ? _ComingSoonFallback(info: info)
            : switch (_loadState) {
                _VideoLoadState.idle => _ThumbnailPoster(
                  info: info,
                  onPlay: () => unawaited(_startPlayback()),
                ),
                _VideoLoadState.loading => _BufferingSurface(info: info),
                _VideoLoadState.error => _ErrorSurface(
                  onRetry: () => unawaited(_startPlayback()),
                ),
                _VideoLoadState.playing =>
                  _chewieController != null
                      ? ColoredBox(
                          color: Colors.black,
                          child: Chewie(controller: _chewieController!),
                        )
                      : _ErrorSurface(
                          onRetry: () => unawaited(_startPlayback()),
                        ),
              },
      ),
    );
  }
}

/// Opens a minimalist bottom sheet displaying the exercise's video guide card
/// without interrupting any active timer underneath.
Future<void> showExerciseVideoSheet(
  BuildContext context,
  ExerciseInfo info, {
  ExerciseVideoControllerFactory? controllerFactory,
}) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    sheetAnimationStyle: KinetiqMotion.sheetAnimationStyle,
    builder: (sheetContext) {
      final theme = Theme.of(sheetContext);
      return SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenHorizontal,
            0,
            AppSpacing.screenHorizontal,
            AppSpacing.s24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${info.name} Guide',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close guide',
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ExerciseVideoCard(
                info: info,
                controllerFactory: controllerFactory,
              ),
              if (info.tagline.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  info.tagline,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    },
  );
}

class _ComingSoonFallback extends StatelessWidget {
  const _ComingSoonFallback({required this.info});

  final ExerciseInfo info;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return ColoredBox(
      key: const ValueKey('exercise-video-fallback'),
      color: colorScheme.surfaceContainerHigh,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerLow,
                  shape: BoxShape.circle,
                  border: Border.all(color: colorScheme.outline, width: 1),
                ),
                child: Icon(
                  ExerciseVisuals.iconForInfo(info),
                  size: 30,
                  color: colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Video guide coming soon',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ThumbnailPoster extends StatelessWidget {
  const _ThumbnailPoster({required this.info, required this.onPlay});

  final ExerciseInfo info;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final thumbnailUrl = info.effectiveVideoThumbnailUrl;

    return Material(
      color: colorScheme.surfaceContainerHigh,
      child: InkWell(
        key: const ValueKey('exercise-video-play-button'),
        onTap: onPlay,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (thumbnailUrl != null)
              thumbnailUrl.startsWith('assets/')
                  ? Image.asset(
                      thumbnailUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) =>
                          _IconPosterBackground(info: info),
                    )
                  : Image.network(
                      thumbnailUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) =>
                          _IconPosterBackground(info: info),
                      loadingBuilder: (_, child, progress) {
                        if (progress == null) return child;
                        return _IconPosterBackground(info: info);
                      },
                    )
            else
              _IconPosterBackground(info: info),
            if (thumbnailUrl != null)
              ColoredBox(color: Colors.black.withValues(alpha: 0.28)),
            Center(
              child: Container(
                width: 64,
                height: 64,
                decoration: const BoxDecoration(
                  color: AppColors.accent,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.play_arrow_rounded,
                  size: 38,
                  color: Colors.white,
                ),
              ),
            ),
            Positioned(
              left: 12,
              bottom: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: colorScheme.outline, width: 1),
                ),
                child: Text(
                  'Video guide',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colorScheme.onSurface,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _IconPosterBackground extends StatelessWidget {
  const _IconPosterBackground({required this.info});

  final ExerciseInfo info;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return ColoredBox(
      color: colorScheme.surfaceContainerHigh,
      child: Center(
        child: Icon(
          ExerciseVisuals.iconForInfo(info),
          size: 88,
          color: colorScheme.onSurface.withValues(alpha: 0.08),
        ),
      ),
    );
  }
}

class _BufferingSurface extends StatelessWidget {
  const _BufferingSurface({required this.info});

  final ExerciseInfo info;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return ColoredBox(
      key: const ValueKey('exercise-video-loading'),
      color: colorScheme.surfaceContainerHigh,
      child: Stack(
        fit: StackFit.expand,
        children: [
          _IconPosterBackground(info: info),
          const Center(
            child: CircularProgressIndicator(color: AppColors.accent),
          ),
        ],
      ),
    );
  }
}

class _ErrorSurface extends StatelessWidget {
  const _ErrorSurface({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return ColoredBox(
      key: const ValueKey('exercise-video-error'),
      color: colorScheme.surfaceContainerHigh,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.error_outline_rounded,
                size: 28,
                color: colorScheme.onSurfaceVariant,
              ),
              const SizedBox(height: 8),
              Text(
                'Unable to load video guide',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text(
                'Check your connection and try again.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                key: const ValueKey('exercise-video-retry-button'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 40),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                ),
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
