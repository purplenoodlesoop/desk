// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'project_drag.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ProjectDrag {

 String get id;
/// Create a copy of ProjectDrag
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ProjectDragCopyWith<ProjectDrag> get copyWith => _$ProjectDragCopyWithImpl<ProjectDrag>(this as ProjectDrag, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as ProjectDrag;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ProjectDrag&&(identical(other.id, _this.id) || other.id == _this.id));
}


@override
int get hashCode {
  final _this = this as ProjectDrag;
  return Object.hash(runtimeType,_this.id);
}

@override
String toString() {
  final _this = this as ProjectDrag;
  return 'ProjectDrag(id: ${_this.id})';
}


}

/// @nodoc
abstract mixin class $ProjectDragCopyWith<$Res>  {
  factory $ProjectDragCopyWith(ProjectDrag value, $Res Function(ProjectDrag) _then) = _$ProjectDragCopyWithImpl;
@useResult
$Res call({
 String id
});




}
/// @nodoc
class _$ProjectDragCopyWithImpl<$Res>
    implements $ProjectDragCopyWith<$Res> {
  _$ProjectDragCopyWithImpl(this._self, this._then);

  final ProjectDrag _self;
  final $Res Function(ProjectDrag) _then;

/// Create a copy of ProjectDrag
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,}) {
  return _then(ProjectDrag(
null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [ProjectDrag].
extension ProjectDragPatterns on ProjectDrag {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ProjectDrag value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ProjectDrag() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ProjectDrag value)  $default,){
final _that = this;
switch (_that) {
case _ProjectDrag():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ProjectDrag value)?  $default,){
final _that = this;
switch (_that) {
case _ProjectDrag() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ProjectDrag() when $default != null:
return $default(_that.id);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id)  $default,) {final _that = this;
switch (_that) {
case _ProjectDrag():
return $default(_that.id);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id)?  $default,) {final _that = this;
switch (_that) {
case _ProjectDrag() when $default != null:
return $default(_that.id);case _:
  return null;

}
}

}

/// @nodoc


class _ProjectDrag implements ProjectDrag {
  const _ProjectDrag(this.id);
  

@override final  String id;

/// Create a copy of ProjectDrag
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ProjectDragCopyWith<_ProjectDrag> get copyWith => __$ProjectDragCopyWithImpl<_ProjectDrag>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _ProjectDrag&&(identical(other.id, id) || other.id == id));
}


@override
int get hashCode {
    return Object.hash(runtimeType,id);
}

@override
String toString() {
    return 'ProjectDrag(id: $id)';
}


}

/// @nodoc
abstract mixin class _$ProjectDragCopyWith<$Res> implements $ProjectDragCopyWith<$Res> {
  factory _$ProjectDragCopyWith(_ProjectDrag value, $Res Function(_ProjectDrag) _then) = __$ProjectDragCopyWithImpl;
@override @useResult
$Res call({
 String id
});




}
/// @nodoc
class __$ProjectDragCopyWithImpl<$Res>
    implements _$ProjectDragCopyWith<$Res> {
  __$ProjectDragCopyWithImpl(this._self, this._then);

  final _ProjectDrag _self;
  final $Res Function(_ProjectDrag) _then;

/// Create a copy of ProjectDrag
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,}) {
  return _then(_ProjectDrag(
null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
