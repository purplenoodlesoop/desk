// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'fault.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$Fault {

 String get what; Failure get failure;
/// Create a copy of Fault
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$FaultCopyWith<Fault> get copyWith => _$FaultCopyWithImpl<Fault>(this as Fault, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as Fault;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Fault&&(identical(other.what, _this.what) || other.what == _this.what)&&(identical(other.failure, _this.failure) || other.failure == _this.failure));
}


@override
int get hashCode {
  final _this = this as Fault;
  return Object.hash(runtimeType,_this.what,_this.failure);
}

@override
String toString() {
  final _this = this as Fault;
  return 'Fault(what: ${_this.what}, failure: ${_this.failure})';
}


}

/// @nodoc
abstract mixin class $FaultCopyWith<$Res>  {
  factory $FaultCopyWith(Fault value, $Res Function(Fault) _then) = _$FaultCopyWithImpl;
@useResult
$Res call({
 String what, Failure failure
});


$FailureCopyWith<$Res> get failure;

}
/// @nodoc
class _$FaultCopyWithImpl<$Res>
    implements $FaultCopyWith<$Res> {
  _$FaultCopyWithImpl(this._self, this._then);

  final Fault _self;
  final $Res Function(Fault) _then;

/// Create a copy of Fault
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? what = null,Object? failure = null,}) {
  return _then(Fault(
what: null == what ? _self.what : what // ignore: cast_nullable_to_non_nullable
as String,failure: null == failure ? _self.failure : failure // ignore: cast_nullable_to_non_nullable
as Failure,
  ));
}
/// Create a copy of Fault
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$FailureCopyWith<$Res> get failure {
  
  return $FailureCopyWith<$Res>(_self.failure, (value) {
    return _then(_self.copyWith(failure: value));
  });
}
}


/// Adds pattern-matching-related methods to [Fault].
extension FaultPatterns on Fault {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Fault value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Fault() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Fault value)  $default,){
final _that = this;
switch (_that) {
case _Fault():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Fault value)?  $default,){
final _that = this;
switch (_that) {
case _Fault() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String what,  Failure failure)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Fault() when $default != null:
return $default(_that.what,_that.failure);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String what,  Failure failure)  $default,) {final _that = this;
switch (_that) {
case _Fault():
return $default(_that.what,_that.failure);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String what,  Failure failure)?  $default,) {final _that = this;
switch (_that) {
case _Fault() when $default != null:
return $default(_that.what,_that.failure);case _:
  return null;

}
}

}

/// @nodoc


class _Fault implements Fault {
  const _Fault({required this.what, required this.failure});
  

@override final  String what;
@override final  Failure failure;

/// Create a copy of Fault
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$FaultCopyWith<_Fault> get copyWith => __$FaultCopyWithImpl<_Fault>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Fault&&(identical(other.what, what) || other.what == what)&&(identical(other.failure, failure) || other.failure == failure));
}


@override
int get hashCode {
    return Object.hash(runtimeType,what,failure);
}

@override
String toString() {
    return 'Fault(what: $what, failure: $failure)';
}


}

/// @nodoc
abstract mixin class _$FaultCopyWith<$Res> implements $FaultCopyWith<$Res> {
  factory _$FaultCopyWith(_Fault value, $Res Function(_Fault) _then) = __$FaultCopyWithImpl;
@override @useResult
$Res call({
 String what, Failure failure
});


@override $FailureCopyWith<$Res> get failure;

}
/// @nodoc
class __$FaultCopyWithImpl<$Res>
    implements _$FaultCopyWith<$Res> {
  __$FaultCopyWithImpl(this._self, this._then);

  final _Fault _self;
  final $Res Function(_Fault) _then;

/// Create a copy of Fault
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? what = null,Object? failure = null,}) {
  return _then(_Fault(
what: null == what ? _self.what : what // ignore: cast_nullable_to_non_nullable
as String,failure: null == failure ? _self.failure : failure // ignore: cast_nullable_to_non_nullable
as Failure,
  ));
}

/// Create a copy of Fault
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$FailureCopyWith<$Res> get failure {
  
  return $FailureCopyWith<$Res>(_self.failure, (value) {
    return _then(_self.copyWith(failure: value));
  });
}
}

// dart format on
