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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( Quiet value)?  quiet,TResult Function( Waiting value)?  waiting,TResult Function( Running value)?  running,TResult Function( Busy value)?  busy,required TResult orElse(),}){
final _that = this;
switch (_that) {
case Quiet() when quiet != null:
return quiet(_that);case Waiting() when waiting != null:
return waiting(_that);case Running() when running != null:
return running(_that);case Busy() when busy != null:
return busy(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( Quiet value)  quiet,required TResult Function( Waiting value)  waiting,required TResult Function( Running value)  running,required TResult Function( Busy value)  busy,}){
final _that = this;
switch (_that) {
case Quiet():
return quiet(_that);case Waiting():
return waiting(_that);case Running():
return running(_that);case Busy():
return busy(_that);}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( Quiet value)?  quiet,TResult? Function( Waiting value)?  waiting,TResult? Function( Running value)?  running,TResult? Function( Busy value)?  busy,}){
final _that = this;
switch (_that) {
case Quiet() when quiet != null:
return quiet(_that);case Waiting() when waiting != null:
return waiting(_that);case Running() when running != null:
return running(_that);case Busy() when busy != null:
return busy(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function()?  quiet,TResult Function()?  waiting,TResult Function( Liveness liveness,  String task,  int background)?  running,TResult Function( int count,  bool agents,  String first)?  busy,required TResult orElse(),}) {final _that = this;
switch (_that) {
case Quiet() when quiet != null:
return quiet();case Waiting() when waiting != null:
return waiting();case Running() when running != null:
return running(_that.liveness,_that.task,_that.background);case Busy() when busy != null:
return busy(_that.count,_that.agents,_that.first);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function()  quiet,required TResult Function()  waiting,required TResult Function( Liveness liveness,  String task,  int background)  running,required TResult Function( int count,  bool agents,  String first)  busy,}) {final _that = this;
switch (_that) {
case Quiet():
return quiet();case Waiting():
return waiting();case Running():
return running(_that.liveness,_that.task,_that.background);case Busy():
return busy(_that.count,_that.agents,_that.first);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function()?  quiet,TResult? Function()?  waiting,TResult? Function( Liveness liveness,  String task,  int background)?  running,TResult? Function( int count,  bool agents,  String first)?  busy,}) {final _that = this;
switch (_that) {
case Quiet() when quiet != null:
return quiet();case Waiting() when waiting != null:
return waiting();case Running() when running != null:
return running(_that.liveness,_that.task,_that.background);case Busy() when busy != null:
return busy(_that.count,_that.agents,_that.first);case _:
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
  const Running({required this.liveness, required this.task, required this.background}): super._();
  

 final  Liveness liveness;
 final  String task;
 final  int background;

/// Create a copy of Pulse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RunningCopyWith<Running> get copyWith => _$RunningCopyWithImpl<Running>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is Running&&(identical(other.liveness, liveness) || other.liveness == liveness)&&(identical(other.task, task) || other.task == task)&&(identical(other.background, background) || other.background == background));
}


@override
int get hashCode {
    return Object.hash(runtimeType,liveness,task,background);
}

@override
String toString() {
    return 'Pulse.running(liveness: $liveness, task: $task, background: $background)';
}


}

/// @nodoc
abstract mixin class $RunningCopyWith<$Res> implements $PulseCopyWith<$Res> {
  factory $RunningCopyWith(Running value, $Res Function(Running) _then) = _$RunningCopyWithImpl;
@useResult
$Res call({
 Liveness liveness, String task, int background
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
@pragma('vm:prefer-inline') $Res call({Object? liveness = null,Object? task = null,Object? background = null,}) {
  return _then(Running(
liveness: null == liveness ? _self.liveness : liveness // ignore: cast_nullable_to_non_nullable
as Liveness,task: null == task ? _self.task : task // ignore: cast_nullable_to_non_nullable
as String,background: null == background ? _self.background : background // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

/// @nodoc


class Busy extends Pulse {
  const Busy({required this.count, required this.agents, required this.first}): super._();
  

 final  int count;
 final  bool agents;
 final  String first;

/// Create a copy of Pulse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BusyCopyWith<Busy> get copyWith => _$BusyCopyWithImpl<Busy>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is Busy&&(identical(other.count, count) || other.count == count)&&(identical(other.agents, agents) || other.agents == agents)&&(identical(other.first, first) || other.first == first));
}


@override
int get hashCode {
    return Object.hash(runtimeType,count,agents,first);
}

@override
String toString() {
    return 'Pulse.busy(count: $count, agents: $agents, first: $first)';
}


}

/// @nodoc
abstract mixin class $BusyCopyWith<$Res> implements $PulseCopyWith<$Res> {
  factory $BusyCopyWith(Busy value, $Res Function(Busy) _then) = _$BusyCopyWithImpl;
@useResult
$Res call({
 int count, bool agents, String first
});




}
/// @nodoc
class _$BusyCopyWithImpl<$Res>
    implements $BusyCopyWith<$Res> {
  _$BusyCopyWithImpl(this._self, this._then);

  final Busy _self;
  final $Res Function(Busy) _then;

/// Create a copy of Pulse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? count = null,Object? agents = null,Object? first = null,}) {
  return _then(Busy(
count: null == count ? _self.count : count // ignore: cast_nullable_to_non_nullable
as int,agents: null == agents ? _self.agents : agents // ignore: cast_nullable_to_non_nullable
as bool,first: null == first ? _self.first : first // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
