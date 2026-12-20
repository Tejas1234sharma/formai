/// Lightweight Result type for repository/use-case boundaries.
sealed class Result<T> {
  const Result();
}

/// Successful operation containing [value].
final class Success<T> extends Result<T> {
  const Success(this.value);

  final T value;
}

/// Failed operation containing [error].
final class Err<T> extends Result<T> {
  const Err(this.error);

  final Object error;
}
