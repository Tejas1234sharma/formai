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
