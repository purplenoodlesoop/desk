// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'presence.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$Presence {

/// desk is the app in front.
 bool get active; bool get fullScreen;/// A button of the mouse is held, in any app: something is being dragged.
 bool get dragging;/// An app is listening to the microphone: somebody dictates or calls.
 bool get listening;/// Since the last key, in any app.
 Duration get sinceKey;
/// Create a copy of Presence
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PresenceCopyWith<Presence> get copyWith => _$PresenceCopyWithImpl<Presence>(this as Presence, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as Presence;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Presence&&(identical(other.active, _this.active) || other.active == _this.active)&&(identical(other.fullScreen, _this.fullScreen) || other.fullScreen == _this.fullScreen)&&(identical(other.dragging, _this.dragging) || other.dragging == _this.dragging)&&(identical(other.listening, _this.listening) || other.listening == _this.listening)&&(identical(other.sinceKey, _this.sinceKey) || other.sinceKey == _this.sinceKey));
}


@override
int get hashCode {
  final _this = this as Presence;
  return Object.hash(runtimeType,_this.active,_this.fullScreen,_this.dragging,_this.listening,_this.sinceKey);
}

@override
String toString() {
  final _this = this as Presence;
  return 'Presence(active: ${_this.active}, fullScreen: ${_this.fullScreen}, dragging: ${_this.dragging}, listening: ${_this.listening}, sinceKey: ${_this.sinceKey})';
}


}

/// @nodoc
abstract mixin class $PresenceCopyWith<$Res>  {
  factory $PresenceCopyWith(Presence value, $Res Function(Presence) _then) = _$PresenceCopyWithImpl;
@useResult
$Res call({
 bool active, bool fullScreen, bool dragging, bool listening, Duration sinceKey
});




}
/// @nodoc
class _$PresenceCopyWithImpl<$Res>
    implements $PresenceCopyWith<$Res> {
  _$PresenceCopyWithImpl(this._self, this._then);

  final Presence _self;
  final $Res Function(Presence) _then;

/// Create a copy of Presence
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? active = null,Object? fullScreen = null,Object? dragging = null,Object? listening = null,Object? sinceKey = null,}) {
  return _then(Presence(
active: null == active ? _self.active : active // ignore: cast_nullable_to_non_nullable
as bool,fullScreen: null == fullScreen ? _self.fullScreen : fullScreen // ignore: cast_nullable_to_non_nullable
as bool,dragging: null == dragging ? _self.dragging : dragging // ignore: cast_nullable_to_non_nullable
as bool,listening: null == listening ? _self.listening : listening // ignore: cast_nullable_to_non_nullable
as bool,sinceKey: null == sinceKey ? _self.sinceKey : sinceKey // ignore: cast_nullable_to_non_nullable
as Duration,
  ));
}

}


/// Adds pattern-matching-related methods to [Presence].
extension PresencePatterns on Presence {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Presence value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Presence() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Presence value)  $default,){
final _that = this;
switch (_that) {
case _Presence():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Presence value)?  $default,){
final _that = this;
switch (_that) {
case _Presence() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool active,  bool fullScreen,  bool dragging,  bool listening,  Duration sinceKey)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Presence() when $default != null:
return $default(_that.active,_that.fullScreen,_that.dragging,_that.listening,_that.sinceKey);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool active,  bool fullScreen,  bool dragging,  bool listening,  Duration sinceKey)  $default,) {final _that = this;
switch (_that) {
case _Presence():
return $default(_that.active,_that.fullScreen,_that.dragging,_that.listening,_that.sinceKey);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool active,  bool fullScreen,  bool dragging,  bool listening,  Duration sinceKey)?  $default,) {final _that = this;
switch (_that) {
case _Presence() when $default != null:
return $default(_that.active,_that.fullScreen,_that.dragging,_that.listening,_that.sinceKey);case _:
  return null;

}
}

}

/// @nodoc


class _Presence extends Presence {
  const _Presence({required this.active, required this.fullScreen, required this.dragging, required this.listening, required this.sinceKey}): super._();
  

/// desk is the app in front.
@override final  bool active;
@override final  bool fullScreen;
/// A button of the mouse is held, in any app: something is being dragged.
@override final  bool dragging;
/// An app is listening to the microphone: somebody dictates or calls.
@override final  bool listening;
/// Since the last key, in any app.
@override final  Duration sinceKey;

/// Create a copy of Presence
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PresenceCopyWith<_Presence> get copyWith => __$PresenceCopyWithImpl<_Presence>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Presence&&(identical(other.active, active) || other.active == active)&&(identical(other.fullScreen, fullScreen) || other.fullScreen == fullScreen)&&(identical(other.dragging, dragging) || other.dragging == dragging)&&(identical(other.listening, listening) || other.listening == listening)&&(identical(other.sinceKey, sinceKey) || other.sinceKey == sinceKey));
}


@override
int get hashCode {
    return Object.hash(runtimeType,active,fullScreen,dragging,listening,sinceKey);
}

@override
String toString() {
    return 'Presence(active: $active, fullScreen: $fullScreen, dragging: $dragging, listening: $listening, sinceKey: $sinceKey)';
}


}

/// @nodoc
abstract mixin class _$PresenceCopyWith<$Res> implements $PresenceCopyWith<$Res> {
  factory _$PresenceCopyWith(_Presence value, $Res Function(_Presence) _then) = __$PresenceCopyWithImpl;
@override @useResult
$Res call({
 bool active, bool fullScreen, bool dragging, bool listening, Duration sinceKey
});




}
/// @nodoc
class __$PresenceCopyWithImpl<$Res>
    implements _$PresenceCopyWith<$Res> {
  __$PresenceCopyWithImpl(this._self, this._then);

  final _Presence _self;
  final $Res Function(_Presence) _then;

/// Create a copy of Presence
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? active = null,Object? fullScreen = null,Object? dragging = null,Object? listening = null,Object? sinceKey = null,}) {
  return _then(_Presence(
active: null == active ? _self.active : active // ignore: cast_nullable_to_non_nullable
as bool,fullScreen: null == fullScreen ? _self.fullScreen : fullScreen // ignore: cast_nullable_to_non_nullable
as bool,dragging: null == dragging ? _self.dragging : dragging // ignore: cast_nullable_to_non_nullable
as bool,listening: null == listening ? _self.listening : listening // ignore: cast_nullable_to_non_nullable
as bool,sinceKey: null == sinceKey ? _self.sinceKey : sinceKey // ignore: cast_nullable_to_non_nullable
as Duration,
  ));
}


}

// dart format on
