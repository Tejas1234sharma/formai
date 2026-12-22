/// Pure-Dart exponential moving average filter for reducing joint-angle jitter.
class AngleSmoother {
  AngleSmoother({this.alpha = 0.4})
    : assert(alpha > 0 && alpha <= 1, 'alpha must be in (0, 1]');

  /// Smoothing weight applied to each new sample (`1.0` = no smoothing).
  final double alpha;

  double? _currentValue;

  /// Current smoothed angle, or `null` before any valid sample is added.
  double? get value => _currentValue;

  /// Adds a new [sample] and returns the updated smoothed value.
  ///
  /// When [sample] is `null` or non-finite, the filter preserves its current
  /// state and returns `null`.
  double? add(double? sample) {
    if (sample == null || !sample.isFinite) {
      return null;
    }

    final previous = _currentValue;
    if (previous == null) {
      _currentValue = sample;
      return sample;
    }

    final smoothed = alpha * sample + (1.0 - alpha) * previous;
    _currentValue = smoothed;
    return smoothed;
  }

  /// Clears stored smoothing history.
  void reset() {
    _currentValue = null;
  }
}

/// Adaptive exponential moving average filter that reduces jitter on small
/// angle changes while staying responsive during fast reps at low FPS.
class AdaptiveAngleSmoother {
  AdaptiveAngleSmoother({
    this.minAlpha = 0.35,
    this.maxAlpha = 0.85,
    this.lowDeltaDegrees = 8.0,
    this.highDeltaDegrees = 25.0,
  }) : assert(minAlpha > 0 && minAlpha <= maxAlpha && maxAlpha <= 1),
       assert(lowDeltaDegrees >= 0 && highDeltaDegrees > lowDeltaDegrees);

  /// Smoothing weight for small jittery changes (`<= lowDeltaDegrees`).
  final double minAlpha;

  /// Smoothing weight for large fast movement (`>= highDeltaDegrees`).
  final double maxAlpha;

  final double lowDeltaDegrees;
  final double highDeltaDegrees;

  double? _currentValue;

  /// Current smoothed angle, or `null` before any valid sample is added.
  double? get value => _currentValue;

  /// Adds a new [sample] using an adaptive smoothing factor based on the
  /// change magnitude from the previous smoothed value.
  double? add(double? sample) {
    if (sample == null || !sample.isFinite) {
      return null;
    }

    final previous = _currentValue;
    if (previous == null) {
      _currentValue = sample;
      return sample;
    }

    final delta = (sample - previous).abs();
    final t = ((delta - lowDeltaDegrees) / (highDeltaDegrees - lowDeltaDegrees))
        .clamp(0.0, 1.0);
    final alpha = minAlpha + (maxAlpha - minAlpha) * t;

    final smoothed = alpha * sample + (1.0 - alpha) * previous;
    _currentValue = smoothed;
    return smoothed;
  }

  /// Clears stored smoothing history.
  void reset() {
    _currentValue = null;
  }
}
