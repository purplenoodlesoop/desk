// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'machine.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$Machine {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is Machine);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'Machine()';
}


}

/// @nodoc
class $MachineCopyWith<$Res>  {
$MachineCopyWith(Machine _, $Res Function(Machine) __);
}


/// Adds pattern-matching-related methods to [Machine].
extension MachinePatterns on Machine {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( Local value)?  local,TResult Function( Remote value)?  remote,required TResult orElse(),}){
final _that = this;
switch (_that) {
case Local() when local != null:
return local(_that);case Remote() when remote != null:
return remote(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( Local value)  local,required TResult Function( Remote value)  remote,}){
final _that = this;
switch (_that) {
case Local():
return local(_that);case Remote():
return remote(_that);}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( Local value)?  local,TResult? Function( Remote value)?  remote,}){
final _that = this;
switch (_that) {
case Local() when local != null:
return local(_that);case Remote() when remote != null:
return remote(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function()?  local,TResult Function( String name,  Scope scope)?  remote,required TResult orElse(),}) {final _that = this;
switch (_that) {
case Local() when local != null:
return local();case Remote() when remote != null:
return remote(_that.name,_that.scope);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function()  local,required TResult Function( String name,  Scope scope)  remote,}) {final _that = this;
switch (_that) {
case Local():
return local();case Remote():
return remote(_that.name,_that.scope);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function()?  local,TResult? Function( String name,  Scope scope)?  remote,}) {final _that = this;
switch (_that) {
case Local() when local != null:
return local();case Remote() when remote != null:
return remote(_that.name,_that.scope);case _:
  return null;

}
}

}

/// @nodoc


class Local extends Machine {
  const Local(): super._();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is Local);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'Machine.local()';
}


}




/// @nodoc


class Remote extends Machine {
  const Remote({required this.name, required this.scope}): super._();
  

 final  String name;
 final  Scope scope;

/// Create a copy of Machine
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RemoteCopyWith<Remote> get copyWith => _$RemoteCopyWithImpl<Remote>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is Remote&&(identical(other.name, name) || other.name == name)&&(identical(other.scope, scope) || other.scope == scope));
}


@override
int get hashCode {
    return Object.hash(runtimeType,name,scope);
}

@override
String toString() {
    return 'Machine.remote(name: $name, scope: $scope)';
}


}

/// @nodoc
abstract mixin class $RemoteCopyWith<$Res> implements $MachineCopyWith<$Res> {
  factory $RemoteCopyWith(Remote value, $Res Function(Remote) _then) = _$RemoteCopyWithImpl;
@useResult
$Res call({
 String name, Scope scope
});




}
/// @nodoc
class _$RemoteCopyWithImpl<$Res>
    implements $RemoteCopyWith<$Res> {
  _$RemoteCopyWithImpl(this._self, this._then);

  final Remote _self;
  final $Res Function(Remote) _then;

/// Create a copy of Machine
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? name = null,Object? scope = null,}) {
  return _then(Remote(
name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,scope: null == scope ? _self.scope : scope // ignore: cast_nullable_to_non_nullable
as Scope,
  ));
}


}

// dart format on
