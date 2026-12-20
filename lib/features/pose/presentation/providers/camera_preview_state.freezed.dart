// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'camera_preview_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$CameraPreviewState {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is CameraPreviewState);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'CameraPreviewState()';
}


}

/// @nodoc
class $CameraPreviewStateCopyWith<$Res>  {
$CameraPreviewStateCopyWith(CameraPreviewState _, $Res Function(CameraPreviewState) __);
}


/// Adds pattern-matching-related methods to [CameraPreviewState].
extension CameraPreviewStatePatterns on CameraPreviewState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( CameraCheckingPermission value)?  checkingPermission,TResult Function( CameraPermissionExplanation value)?  explanation,TResult Function( CameraPermissionDenied value)?  permissionDenied,TResult Function( CameraInitializing value)?  initializing,TResult Function( CameraReady value)?  ready,TResult Function( CameraPreviewError value)?  error,required TResult orElse(),}){
final _that = this;
switch (_that) {
case CameraCheckingPermission() when checkingPermission != null:
return checkingPermission(_that);case CameraPermissionExplanation() when explanation != null:
return explanation(_that);case CameraPermissionDenied() when permissionDenied != null:
return permissionDenied(_that);case CameraInitializing() when initializing != null:
return initializing(_that);case CameraReady() when ready != null:
return ready(_that);case CameraPreviewError() when error != null:
return error(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( CameraCheckingPermission value)  checkingPermission,required TResult Function( CameraPermissionExplanation value)  explanation,required TResult Function( CameraPermissionDenied value)  permissionDenied,required TResult Function( CameraInitializing value)  initializing,required TResult Function( CameraReady value)  ready,required TResult Function( CameraPreviewError value)  error,}){
final _that = this;
switch (_that) {
case CameraCheckingPermission():
return checkingPermission(_that);case CameraPermissionExplanation():
return explanation(_that);case CameraPermissionDenied():
return permissionDenied(_that);case CameraInitializing():
return initializing(_that);case CameraReady():
return ready(_that);case CameraPreviewError():
return error(_that);}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( CameraCheckingPermission value)?  checkingPermission,TResult? Function( CameraPermissionExplanation value)?  explanation,TResult? Function( CameraPermissionDenied value)?  permissionDenied,TResult? Function( CameraInitializing value)?  initializing,TResult? Function( CameraReady value)?  ready,TResult? Function( CameraPreviewError value)?  error,}){
final _that = this;
switch (_that) {
case CameraCheckingPermission() when checkingPermission != null:
return checkingPermission(_that);case CameraPermissionExplanation() when explanation != null:
return explanation(_that);case CameraPermissionDenied() when permissionDenied != null:
return permissionDenied(_that);case CameraInitializing() when initializing != null:
return initializing(_that);case CameraReady() when ready != null:
return ready(_that);case CameraPreviewError() when error != null:
return error(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function()?  checkingPermission,TResult Function()?  explanation,TResult Function( bool isPermanentlyDenied,  bool isRestricted)?  permissionDenied,TResult Function( CameraLens targetLens)?  initializing,TResult Function( CameraSession session,  CameraLens activeLens,  bool canSwitchCamera,  bool isSwitching)?  ready,TResult Function( String message)?  error,required TResult orElse(),}) {final _that = this;
switch (_that) {
case CameraCheckingPermission() when checkingPermission != null:
return checkingPermission();case CameraPermissionExplanation() when explanation != null:
return explanation();case CameraPermissionDenied() when permissionDenied != null:
return permissionDenied(_that.isPermanentlyDenied,_that.isRestricted);case CameraInitializing() when initializing != null:
return initializing(_that.targetLens);case CameraReady() when ready != null:
return ready(_that.session,_that.activeLens,_that.canSwitchCamera,_that.isSwitching);case CameraPreviewError() when error != null:
return error(_that.message);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function()  checkingPermission,required TResult Function()  explanation,required TResult Function( bool isPermanentlyDenied,  bool isRestricted)  permissionDenied,required TResult Function( CameraLens targetLens)  initializing,required TResult Function( CameraSession session,  CameraLens activeLens,  bool canSwitchCamera,  bool isSwitching)  ready,required TResult Function( String message)  error,}) {final _that = this;
switch (_that) {
case CameraCheckingPermission():
return checkingPermission();case CameraPermissionExplanation():
return explanation();case CameraPermissionDenied():
return permissionDenied(_that.isPermanentlyDenied,_that.isRestricted);case CameraInitializing():
return initializing(_that.targetLens);case CameraReady():
return ready(_that.session,_that.activeLens,_that.canSwitchCamera,_that.isSwitching);case CameraPreviewError():
return error(_that.message);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function()?  checkingPermission,TResult? Function()?  explanation,TResult? Function( bool isPermanentlyDenied,  bool isRestricted)?  permissionDenied,TResult? Function( CameraLens targetLens)?  initializing,TResult? Function( CameraSession session,  CameraLens activeLens,  bool canSwitchCamera,  bool isSwitching)?  ready,TResult? Function( String message)?  error,}) {final _that = this;
switch (_that) {
case CameraCheckingPermission() when checkingPermission != null:
return checkingPermission();case CameraPermissionExplanation() when explanation != null:
return explanation();case CameraPermissionDenied() when permissionDenied != null:
return permissionDenied(_that.isPermanentlyDenied,_that.isRestricted);case CameraInitializing() when initializing != null:
return initializing(_that.targetLens);case CameraReady() when ready != null:
return ready(_that.session,_that.activeLens,_that.canSwitchCamera,_that.isSwitching);case CameraPreviewError() when error != null:
return error(_that.message);case _:
  return null;

}
}

}

/// @nodoc


class CameraCheckingPermission implements CameraPreviewState {
  const CameraCheckingPermission();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is CameraCheckingPermission);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'CameraPreviewState.checkingPermission()';
}


}




/// @nodoc


class CameraPermissionExplanation implements CameraPreviewState {
  const CameraPermissionExplanation();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is CameraPermissionExplanation);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'CameraPreviewState.explanation()';
}


}




/// @nodoc


class CameraPermissionDenied implements CameraPreviewState {
  const CameraPermissionDenied({required this.isPermanentlyDenied, required this.isRestricted});
  

 final  bool isPermanentlyDenied;
 final  bool isRestricted;

/// Create a copy of CameraPreviewState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CameraPermissionDeniedCopyWith<CameraPermissionDenied> get copyWith => _$CameraPermissionDeniedCopyWithImpl<CameraPermissionDenied>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is CameraPermissionDenied&&(identical(other.isPermanentlyDenied, isPermanentlyDenied) || other.isPermanentlyDenied == isPermanentlyDenied)&&(identical(other.isRestricted, isRestricted) || other.isRestricted == isRestricted));
}


@override
int get hashCode {
    return Object.hash(runtimeType,isPermanentlyDenied,isRestricted);
}

@override
String toString() {
    return 'CameraPreviewState.permissionDenied(isPermanentlyDenied: $isPermanentlyDenied, isRestricted: $isRestricted)';
}


}

/// @nodoc
abstract mixin class $CameraPermissionDeniedCopyWith<$Res> implements $CameraPreviewStateCopyWith<$Res> {
  factory $CameraPermissionDeniedCopyWith(CameraPermissionDenied value, $Res Function(CameraPermissionDenied) _then) = _$CameraPermissionDeniedCopyWithImpl;
@useResult
$Res call({
 bool isPermanentlyDenied, bool isRestricted
});




}
/// @nodoc
class _$CameraPermissionDeniedCopyWithImpl<$Res>
    implements $CameraPermissionDeniedCopyWith<$Res> {
  _$CameraPermissionDeniedCopyWithImpl(this._self, this._then);

  final CameraPermissionDenied _self;
  final $Res Function(CameraPermissionDenied) _then;

/// Create a copy of CameraPreviewState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? isPermanentlyDenied = null,Object? isRestricted = null,}) {
  return _then(CameraPermissionDenied(
isPermanentlyDenied: null == isPermanentlyDenied ? _self.isPermanentlyDenied : isPermanentlyDenied // ignore: cast_nullable_to_non_nullable
as bool,isRestricted: null == isRestricted ? _self.isRestricted : isRestricted // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

/// @nodoc


class CameraInitializing implements CameraPreviewState {
  const CameraInitializing({required this.targetLens});
  

 final  CameraLens targetLens;

/// Create a copy of CameraPreviewState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CameraInitializingCopyWith<CameraInitializing> get copyWith => _$CameraInitializingCopyWithImpl<CameraInitializing>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is CameraInitializing&&(identical(other.targetLens, targetLens) || other.targetLens == targetLens));
}


@override
int get hashCode {
    return Object.hash(runtimeType,targetLens);
}

@override
String toString() {
    return 'CameraPreviewState.initializing(targetLens: $targetLens)';
}


}

/// @nodoc
abstract mixin class $CameraInitializingCopyWith<$Res> implements $CameraPreviewStateCopyWith<$Res> {
  factory $CameraInitializingCopyWith(CameraInitializing value, $Res Function(CameraInitializing) _then) = _$CameraInitializingCopyWithImpl;
@useResult
$Res call({
 CameraLens targetLens
});




}
/// @nodoc
class _$CameraInitializingCopyWithImpl<$Res>
    implements $CameraInitializingCopyWith<$Res> {
  _$CameraInitializingCopyWithImpl(this._self, this._then);

  final CameraInitializing _self;
  final $Res Function(CameraInitializing) _then;

/// Create a copy of CameraPreviewState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? targetLens = null,}) {
  return _then(CameraInitializing(
targetLens: null == targetLens ? _self.targetLens : targetLens // ignore: cast_nullable_to_non_nullable
as CameraLens,
  ));
}


}

/// @nodoc


class CameraReady implements CameraPreviewState {
  const CameraReady({required this.session, required this.activeLens, required this.canSwitchCamera, this.isSwitching = false});
  

 final  CameraSession session;
 final  CameraLens activeLens;
 final  bool canSwitchCamera;
@JsonKey() final  bool isSwitching;

/// Create a copy of CameraPreviewState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CameraReadyCopyWith<CameraReady> get copyWith => _$CameraReadyCopyWithImpl<CameraReady>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is CameraReady&&(identical(other.session, session) || other.session == session)&&(identical(other.activeLens, activeLens) || other.activeLens == activeLens)&&(identical(other.canSwitchCamera, canSwitchCamera) || other.canSwitchCamera == canSwitchCamera)&&(identical(other.isSwitching, isSwitching) || other.isSwitching == isSwitching));
}


@override
int get hashCode {
    return Object.hash(runtimeType,session,activeLens,canSwitchCamera,isSwitching);
}

@override
String toString() {
    return 'CameraPreviewState.ready(session: $session, activeLens: $activeLens, canSwitchCamera: $canSwitchCamera, isSwitching: $isSwitching)';
}


}

/// @nodoc
abstract mixin class $CameraReadyCopyWith<$Res> implements $CameraPreviewStateCopyWith<$Res> {
  factory $CameraReadyCopyWith(CameraReady value, $Res Function(CameraReady) _then) = _$CameraReadyCopyWithImpl;
@useResult
$Res call({
 CameraSession session, CameraLens activeLens, bool canSwitchCamera, bool isSwitching
});




}
/// @nodoc
class _$CameraReadyCopyWithImpl<$Res>
    implements $CameraReadyCopyWith<$Res> {
  _$CameraReadyCopyWithImpl(this._self, this._then);

  final CameraReady _self;
  final $Res Function(CameraReady) _then;

/// Create a copy of CameraPreviewState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? session = null,Object? activeLens = null,Object? canSwitchCamera = null,Object? isSwitching = null,}) {
  return _then(CameraReady(
session: null == session ? _self.session : session // ignore: cast_nullable_to_non_nullable
as CameraSession,activeLens: null == activeLens ? _self.activeLens : activeLens // ignore: cast_nullable_to_non_nullable
as CameraLens,canSwitchCamera: null == canSwitchCamera ? _self.canSwitchCamera : canSwitchCamera // ignore: cast_nullable_to_non_nullable
as bool,isSwitching: null == isSwitching ? _self.isSwitching : isSwitching // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

/// @nodoc


class CameraPreviewError implements CameraPreviewState {
  const CameraPreviewError({required this.message});
  

 final  String message;

/// Create a copy of CameraPreviewState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CameraPreviewErrorCopyWith<CameraPreviewError> get copyWith => _$CameraPreviewErrorCopyWithImpl<CameraPreviewError>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is CameraPreviewError&&(identical(other.message, message) || other.message == message));
}


@override
int get hashCode {
    return Object.hash(runtimeType,message);
}

@override
String toString() {
    return 'CameraPreviewState.error(message: $message)';
}


}

/// @nodoc
abstract mixin class $CameraPreviewErrorCopyWith<$Res> implements $CameraPreviewStateCopyWith<$Res> {
  factory $CameraPreviewErrorCopyWith(CameraPreviewError value, $Res Function(CameraPreviewError) _then) = _$CameraPreviewErrorCopyWithImpl;
@useResult
$Res call({
 String message
});




}
/// @nodoc
class _$CameraPreviewErrorCopyWithImpl<$Res>
    implements $CameraPreviewErrorCopyWith<$Res> {
  _$CameraPreviewErrorCopyWithImpl(this._self, this._then);

  final CameraPreviewError _self;
  final $Res Function(CameraPreviewError) _then;

/// Create a copy of CameraPreviewState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? message = null,}) {
  return _then(CameraPreviewError(
message: null == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
