// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'drop_spot.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$DropSpot {

 String get tab; Spot get spot;
/// Create a copy of DropSpot
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DropSpotCopyWith<DropSpot> get copyWith => _$DropSpotCopyWithImpl<DropSpot>(this as DropSpot, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as DropSpot;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is DropSpot&&(identical(other.tab, _this.tab) || other.tab == _this.tab)&&(identical(other.spot, _this.spot) || other.spot == _this.spot));
}


@override
int get hashCode {
  final _this = this as DropSpot;
  return Object.hash(runtimeType,_this.tab,_this.spot);
}

@override
String toString() {
  final _this = this as DropSpot;
  return 'DropSpot(tab: ${_this.tab}, spot: ${_this.spot})';
}


}

/// @nodoc
abstract mixin class $DropSpotCopyWith<$Res>  {
  factory $DropSpotCopyWith(DropSpot value, $Res Function(DropSpot) _then) = _$DropSpotCopyWithImpl;
@useResult
$Res call({
 String tab, Spot spot
});




}
/// @nodoc
class _$DropSpotCopyWithImpl<$Res>
    implements $DropSpotCopyWith<$Res> {
  _$DropSpotCopyWithImpl(this._self, this._then);

  final DropSpot _self;
  final $Res Function(DropSpot) _then;

/// Create a copy of DropSpot
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? tab = null,Object? spot = null,}) {
  return _then(DropSpot(
null == tab ? _self.tab : tab // ignore: cast_nullable_to_non_nullable
as String,null == spot ? _self.spot : spot // ignore: cast_nullable_to_non_nullable
as Spot,
  ));
}

}


/// Adds pattern-matching-related methods to [DropSpot].
extension DropSpotPatterns on DropSpot {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _DropSpot value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _DropSpot() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _DropSpot value)  $default,){
final _that = this;
switch (_that) {
case _DropSpot():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _DropSpot value)?  $default,){
final _that = this;
switch (_that) {
case _DropSpot() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String tab,  Spot spot)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _DropSpot() when $default != null:
return $default(_that.tab,_that.spot);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String tab,  Spot spot)  $default,) {final _that = this;
switch (_that) {
case _DropSpot():
return $default(_that.tab,_that.spot);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String tab,  Spot spot)?  $default,) {final _that = this;
switch (_that) {
case _DropSpot() when $default != null:
return $default(_that.tab,_that.spot);case _:
  return null;

}
}

}

/// @nodoc


class _DropSpot implements DropSpot {
  const _DropSpot(this.tab, this.spot);
  

@override final  String tab;
@override final  Spot spot;

/// Create a copy of DropSpot
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$DropSpotCopyWith<_DropSpot> get copyWith => __$DropSpotCopyWithImpl<_DropSpot>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _DropSpot&&(identical(other.tab, tab) || other.tab == tab)&&(identical(other.spot, spot) || other.spot == spot));
}


@override
int get hashCode {
    return Object.hash(runtimeType,tab,spot);
}

@override
String toString() {
    return 'DropSpot(tab: $tab, spot: $spot)';
}


}

/// @nodoc
abstract mixin class _$DropSpotCopyWith<$Res> implements $DropSpotCopyWith<$Res> {
  factory _$DropSpotCopyWith(_DropSpot value, $Res Function(_DropSpot) _then) = __$DropSpotCopyWithImpl;
@override @useResult
$Res call({
 String tab, Spot spot
});




}
/// @nodoc
class __$DropSpotCopyWithImpl<$Res>
    implements _$DropSpotCopyWith<$Res> {
  __$DropSpotCopyWithImpl(this._self, this._then);

  final _DropSpot _self;
  final $Res Function(_DropSpot) _then;

/// Create a copy of DropSpot
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? tab = null,Object? spot = null,}) {
  return _then(_DropSpot(
null == tab ? _self.tab : tab // ignore: cast_nullable_to_non_nullable
as String,null == spot ? _self.spot : spot // ignore: cast_nullable_to_non_nullable
as Spot,
  ));
}


}

// dart format on
