import 'package:freezed_annotation/freezed_annotation.dart';

part 'failure.freezed.dart';

/// Shared application failure union type generated with Freezed.
@freezed
sealed class Failure with _$Failure {
  const factory Failure.network({required String message, int? statusCode}) =
      NetworkFailure;

  const factory Failure.unauthorized({
    @Default('Unauthorized access') String message,
  }) = UnauthorizedFailure;

  const factory Failure.cache({required String message}) = CacheFailure;

  const factory Failure.permission({required String message}) =
      PermissionFailure;

  const factory Failure.unexpected({
    @Default('An unexpected error occurred') String message,
    Object? cause,
  }) = UnexpectedFailure;
}
