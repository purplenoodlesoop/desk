// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'run.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$Run {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is Run);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'Run()';
}


}

/// @nodoc
class $RunCopyWith<$Res>  {
$RunCopyWith(Run _, $Res Function(Run) __);
}


/// Adds pattern-matching-related methods to [Run].
extension RunPatterns on Run {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( Single value)?  single,TResult Function( Group value)?  group,required TResult orElse(),}){
final _that = this;
switch (_that) {
case Single() when single != null:
return single(_that);case Group() when group != null:
return group(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( Single value)  single,required TResult Function( Group value)  group,}){
final _that = this;
switch (_that) {
case Single():
return single(_that);case Group():
return group(_that);}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( Single value)?  single,TResult? Function( Group value)?  group,}){
final _that = this;
switch (_that) {
case Single() when single != null:
return single(_that);case Group() when group != null:
return group(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function( Tab tab)?  single,TResult Function( Split group)?  group,required TResult orElse(),}) {final _that = this;
switch (_that) {
case Single() when single != null:
return single(_that.tab);case Group() when group != null:
return group(_that.group);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function( Tab tab)  single,required TResult Function( Split group)  group,}) {final _that = this;
switch (_that) {
case Single():
return single(_that.tab);case Group():
return group(_that.group);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function( Tab tab)?  single,TResult? Function( Split group)?  group,}) {final _that = this;
switch (_that) {
case Single() when single != null:
return single(_that.tab);case Group() when group != null:
return group(_that.group);case _:
  return null;

}
}

}

/// @nodoc


class Single implements Run {
  const Single(this.tab);
  

 final  Tab tab;

/// Create a copy of Run
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SingleCopyWith<Single> get copyWith => _$SingleCopyWithImpl<Single>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is Single&&(identical(other.tab, tab) || other.tab == tab));
}


@override
int get hashCode {
    return Object.hash(runtimeType,tab);
}

@override
String toString() {
    return 'Run.single(tab: $tab)';
}


}

/// @nodoc
abstract mixin class $SingleCopyWith<$Res> implements $RunCopyWith<$Res> {
  factory $SingleCopyWith(Single value, $Res Function(Single) _then) = _$SingleCopyWithImpl;
@useResult
$Res call({
 Tab tab
});




}
/// @nodoc
class _$SingleCopyWithImpl<$Res>
    implements $SingleCopyWith<$Res> {
  _$SingleCopyWithImpl(this._self, this._then);

  final Single _self;
  final $Res Function(Single) _then;

/// Create a copy of Run
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? tab = null,}) {
  return _then(Single(
null == tab ? _self.tab : tab // ignore: cast_nullable_to_non_nullable
as Tab,
  ));
}


}

/// @nodoc


class Group implements Run {
  const Group(this.group);
  

 final  Split group;

/// Create a copy of Run
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$GroupCopyWith<Group> get copyWith => _$GroupCopyWithImpl<Group>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is Group&&(identical(other.group, group) || other.group == group));
}


@override
int get hashCode {
    return Object.hash(runtimeType,group);
}

@override
String toString() {
    return 'Run.group(group: $group)';
}


}

/// @nodoc
abstract mixin class $GroupCopyWith<$Res> implements $RunCopyWith<$Res> {
  factory $GroupCopyWith(Group value, $Res Function(Group) _then) = _$GroupCopyWithImpl;
@useResult
$Res call({
 Split group
});




}
/// @nodoc
class _$GroupCopyWithImpl<$Res>
    implements $GroupCopyWith<$Res> {
  _$GroupCopyWithImpl(this._self, this._then);

  final Group _self;
  final $Res Function(Group) _then;

/// Create a copy of Run
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? group = null,}) {
  return _then(Group(
null == group ? _self.group : group // ignore: cast_nullable_to_non_nullable
as Split,
  ));
}


}

// dart format on
