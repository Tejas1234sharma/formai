// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'pose_detection_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$PoseOverlayState {

 PoseDetectionResult? get pose; double get fps; int get targetFps; bool get isActive;
/// Create a copy of PoseOverlayState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PoseOverlayStateCopyWith<PoseOverlayState> get copyWith => _$PoseOverlayStateCopyWithImpl<PoseOverlayState>(this as PoseOverlayState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as PoseOverlayState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PoseOverlayState&&(identical(other.pose, _this.pose) || other.pose == _this.pose)&&(identical(other.fps, _this.fps) || other.fps == _this.fps)&&(identical(other.targetFps, _this.targetFps) || other.targetFps == _this.targetFps)&&(identical(other.isActive, _this.isActive) || other.isActive == _this.isActive));
}


@override
int get hashCode {
  final _this = this as PoseOverlayState;
  return Object.hash(runtimeType,_this.pose,_this.fps,_this.targetFps,_this.isActive);
}

@override
String toString() {
  final _this = this as PoseOverlayState;
  return 'PoseOverlayState(pose: ${_this.pose}, fps: ${_this.fps}, targetFps: ${_this.targetFps}, isActive: ${_this.isActive})';
}


}

/// @nodoc
abstract mixin class $PoseOverlayStateCopyWith<$Res>  {
  factory $PoseOverlayStateCopyWith(PoseOverlayState value, $Res Function(PoseOverlayState) _then) = _$PoseOverlayStateCopyWithImpl;
@useResult
$Res call({
 PoseDetectionResult? pose, double fps, int targetFps, bool isActive
});




}
/// @nodoc
class _$PoseOverlayStateCopyWithImpl<$Res>
    implements $PoseOverlayStateCopyWith<$Res> {
  _$PoseOverlayStateCopyWithImpl(this._self, this._then);

  final PoseOverlayState _self;
  final $Res Function(PoseOverlayState) _then;

/// Create a copy of PoseOverlayState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? pose = freezed,Object? fps = null,Object? targetFps = null,Object? isActive = null,}) {
  return _then(PoseOverlayState(
pose: freezed == pose ? _self.pose : pose // ignore: cast_nullable_to_non_nullable
as PoseDetectionResult?,fps: null == fps ? _self.fps : fps // ignore: cast_nullable_to_non_nullable
as double,targetFps: null == targetFps ? _self.targetFps : targetFps // ignore: cast_nullable_to_non_nullable
as int,isActive: null == isActive ? _self.isActive : isActive // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [PoseOverlayState].
extension PoseOverlayStatePatterns on PoseOverlayState {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PoseOverlayState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PoseOverlayState() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PoseOverlayState value)  $default,){
final _that = this;
switch (_that) {
case _PoseOverlayState():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PoseOverlayState value)?  $default,){
final _that = this;
switch (_that) {
case _PoseOverlayState() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( PoseDetectionResult? pose,  double fps,  int targetFps,  bool isActive)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PoseOverlayState() when $default != null:
return $default(_that.pose,_that.fps,_that.targetFps,_that.isActive);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( PoseDetectionResult? pose,  double fps,  int targetFps,  bool isActive)  $default,) {final _that = this;
switch (_that) {
case _PoseOverlayState():
return $default(_that.pose,_that.fps,_that.targetFps,_that.isActive);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( PoseDetectionResult? pose,  double fps,  int targetFps,  bool isActive)?  $default,) {final _that = this;
switch (_that) {
case _PoseOverlayState() when $default != null:
return $default(_that.pose,_that.fps,_that.targetFps,_that.isActive);case _:
  return null;

}
}

}

/// @nodoc


class _PoseOverlayState implements PoseOverlayState {
  const _PoseOverlayState({this.pose, this.fps = 0.0, this.targetFps = 18, this.isActive = false});
  

@override final  PoseDetectionResult? pose;
@override@JsonKey() final  double fps;
@override@JsonKey() final  int targetFps;
@override@JsonKey() final  bool isActive;

/// Create a copy of PoseOverlayState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PoseOverlayStateCopyWith<_PoseOverlayState> get copyWith => __$PoseOverlayStateCopyWithImpl<_PoseOverlayState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _PoseOverlayState&&(identical(other.pose, pose) || other.pose == pose)&&(identical(other.fps, fps) || other.fps == fps)&&(identical(other.targetFps, targetFps) || other.targetFps == targetFps)&&(identical(other.isActive, isActive) || other.isActive == isActive));
}


@override
int get hashCode {
    return Object.hash(runtimeType,pose,fps,targetFps,isActive);
}

@override
String toString() {
    return 'PoseOverlayState(pose: $pose, fps: $fps, targetFps: $targetFps, isActive: $isActive)';
}


}

/// @nodoc
abstract mixin class _$PoseOverlayStateCopyWith<$Res> implements $PoseOverlayStateCopyWith<$Res> {
  factory _$PoseOverlayStateCopyWith(_PoseOverlayState value, $Res Function(_PoseOverlayState) _then) = __$PoseOverlayStateCopyWithImpl;
@override @useResult
$Res call({
 PoseDetectionResult? pose, double fps, int targetFps, bool isActive
});




}
/// @nodoc
class __$PoseOverlayStateCopyWithImpl<$Res>
    implements _$PoseOverlayStateCopyWith<$Res> {
  __$PoseOverlayStateCopyWithImpl(this._self, this._then);

  final _PoseOverlayState _self;
  final $Res Function(_PoseOverlayState) _then;

/// Create a copy of PoseOverlayState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? pose = freezed,Object? fps = null,Object? targetFps = null,Object? isActive = null,}) {
  return _then(_PoseOverlayState(
pose: freezed == pose ? _self.pose : pose // ignore: cast_nullable_to_non_nullable
as PoseDetectionResult?,fps: null == fps ? _self.fps : fps // ignore: cast_nullable_to_non_nullable
as double,targetFps: null == targetFps ? _self.targetFps : targetFps // ignore: cast_nullable_to_non_nullable
as int,isActive: null == isActive ? _self.isActive : isActive // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
