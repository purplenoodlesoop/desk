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

 Tab get tab;
/// Create a copy of Run
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RunCopyWith<Run> get copyWith => _$RunCopyWithImpl<Run>(this as Run, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as Run;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Run&&(identical(other.tab, _this.tab) || other.tab == _this.tab));
}


@override
int get hashCode {
  final _this = this as Run;
  return Object.hash(runtimeType,_this.tab);
}

@override
String toString() {
  final _this = this as Run;
  return 'Run(tab: ${_this.tab})';
}


}

/// @nodoc
abstract mixin class $RunCopyWith<$Res>  {
  factory $RunCopyWith(Run value, $Res Function(Run) _then) = _$RunCopyWithImpl;
@useResult
$Res call({
 Tab tab
});




}
/// @nodoc
class _$RunCopyWithImpl<$Res>
    implements $RunCopyWith<$Res> {
  _$RunCopyWithImpl(this._self, this._then);

  final Run _self;
  final $Res Function(Run) _then;

/// Create a copy of Run
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? tab = null,}) {
  return _then(Run.single(
null == tab ? _self.tab : tab // ignore: cast_nullable_to_non_nullable
as Tab,
  ));
}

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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( Single value)?  single,required TResult orElse(),}){
final _that = this;
switch (_that) {
case Single() when single != null:
return single(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( Single value)  single,}){
final _that = this;
switch (_that) {
case Single():
return single(_that);}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( Single value)?  single,}){
final _that = this;
switch (_that) {
case Single() when single != null:
return single(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function( Tab tab)?  single,required TResult orElse(),}) {final _that = this;
switch (_that) {
case Single() when single != null:
return single(_that.tab);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function( Tab tab)  single,}) {final _that = this;
switch (_that) {
case Single():
return single(_that.tab);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function( Tab tab)?  single,}) {final _that = this;
switch (_that) {
case Single() when single != null:
return single(_that.tab);case _:
  return null;

}
}

}

/// @nodoc


class Single implements Run {
  const Single(this.tab);
  

@override final  Tab tab;

/// Create a copy of Run
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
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
@override @useResult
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
@override @pragma('vm:prefer-inline') $Res call({Object? tab = null,}) {
  return _then(Single(
null == tab ? _self.tab : tab // ignore: cast_nullable_to_non_nullable
as Tab,
  ));
}


}

// dart format on
