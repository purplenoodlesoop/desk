// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'pulse.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$Pulse {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is Pulse);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'Pulse()';
}


}

/// @nodoc
class $PulseCopyWith<$Res>  {
$PulseCopyWith(Pulse _, $Res Function(Pulse) __);
}


/// Adds pattern-matching-related methods to [Pulse].
extension PulsePatterns on Pulse {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( Quiet value)?  quiet,TResult Function( Waiting value)?  waiting,TResult Function( Running value)?  running,required TResult orElse(),}){
final _that = this;
switch (_that) {
case Quiet() when quiet != null:
return quiet(_that);case Waiting() when waiting != null:
return waiting(_that);case Running() when running != null:
return running(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( Quiet value)  quiet,required TResult Function( Waiting value)  waiting,required TResult Function( Running value)  running,}){
final _that = this;
switch (_that) {
case Quiet():
return quiet(_that);case Waiting():
return waiting(_that);case Running():
return running(_that);}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( Quiet value)?  quiet,TResult? Function( Waiting value)?  waiting,TResult? Function( Running value)?  running,}){
final _that = this;
switch (_that) {
case Quiet() when quiet != null:
return quiet(_that);case Waiting() when waiting != null:
return waiting(_that);case Running() when running != null:
return running(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function()?  quiet,TResult Function()?  waiting,TResult Function( Liveness liveness)?  running,required TResult orElse(),}) {final _that = this;
switch (_that) {
case Quiet() when quiet != null:
return quiet();case Waiting() when waiting != null:
return waiting();case Running() when running != null:
return running(_that.liveness);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function()  quiet,required TResult Function()  waiting,required TResult Function( Liveness liveness)  running,}) {final _that = this;
switch (_that) {
case Quiet():
return quiet();case Waiting():
return waiting();case Running():
return running(_that.liveness);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function()?  quiet,TResult? Function()?  waiting,TResult? Function( Liveness liveness)?  running,}) {final _that = this;
switch (_that) {
case Quiet() when quiet != null:
return quiet();case Waiting() when waiting != null:
return waiting();case Running() when running != null:
return running(_that.liveness);case _:
  return null;

}
}

}

/// @nodoc


class Quiet extends Pulse {
  const Quiet(): super._();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is Quiet);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'Pulse.quiet()';
}


}




/// @nodoc


class Waiting extends Pulse {
  const Waiting(): super._();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is Waiting);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'Pulse.waiting()';
}


}




/// @nodoc


class Running extends Pulse {
  const Running({required this.liveness}): super._();
  

 final  Liveness liveness;

/// Create a copy of Pulse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RunningCopyWith<Running> get copyWith => _$RunningCopyWithImpl<Running>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is Running&&(identical(other.liveness, liveness) || other.liveness == liveness));
}


@override
int get hashCode {
    return Object.hash(runtimeType,liveness);
}

@override
String toString() {
    return 'Pulse.running(liveness: $liveness)';
}


}

/// @nodoc
abstract mixin class $RunningCopyWith<$Res> implements $PulseCopyWith<$Res> {
  factory $RunningCopyWith(Running value, $Res Function(Running) _then) = _$RunningCopyWithImpl;
@useResult
$Res call({
 Liveness liveness
});




}
/// @nodoc
class _$RunningCopyWithImpl<$Res>
    implements $RunningCopyWith<$Res> {
  _$RunningCopyWithImpl(this._self, this._then);

  final Running _self;
  final $Res Function(Running) _then;

/// Create a copy of Pulse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? liveness = null,}) {
  return _then(Running(
liveness: null == liveness ? _self.liveness : liveness // ignore: cast_nullable_to_non_nullable
as Liveness,
  ));
}


}

// dart format on
