// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'composer.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$Composer {

 TextEditingController get field; FocusNode get focus; IList<pb.Image> get images; bool get restored; IList<String>? get prompts; int? get recalled; String? get editing; int get pick;
/// Create a copy of Composer
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ComposerCopyWith<Composer> get copyWith => _$ComposerCopyWithImpl<Composer>(this as Composer, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as Composer;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Composer&&(identical(other.field, _this.field) || other.field == _this.field)&&(identical(other.focus, _this.focus) || other.focus == _this.focus)&&const DeepCollectionEquality().equals(other.images, _this.images)&&(identical(other.restored, _this.restored) || other.restored == _this.restored)&&const DeepCollectionEquality().equals(other.prompts, _this.prompts)&&(identical(other.recalled, _this.recalled) || other.recalled == _this.recalled)&&(identical(other.editing, _this.editing) || other.editing == _this.editing)&&(identical(other.pick, _this.pick) || other.pick == _this.pick));
}


@override
int get hashCode {
  final _this = this as Composer;
  return Object.hash(runtimeType,_this.field,_this.focus,const DeepCollectionEquality().hash(_this.images),_this.restored,const DeepCollectionEquality().hash(_this.prompts),_this.recalled,_this.editing,_this.pick);
}

@override
String toString() {
  final _this = this as Composer;
  return 'Composer(field: ${_this.field}, focus: ${_this.focus}, images: ${_this.images}, restored: ${_this.restored}, prompts: ${_this.prompts}, recalled: ${_this.recalled}, editing: ${_this.editing}, pick: ${_this.pick})';
}


}

/// @nodoc
abstract mixin class $ComposerCopyWith<$Res>  {
  factory $ComposerCopyWith(Composer value, $Res Function(Composer) _then) = _$ComposerCopyWithImpl;
@useResult
$Res call({
 TextEditingController field, FocusNode focus, IList<pb.Image> images, bool restored, IList<String>? prompts, int? recalled, String? editing, int pick
});




}
/// @nodoc
class _$ComposerCopyWithImpl<$Res>
    implements $ComposerCopyWith<$Res> {
  _$ComposerCopyWithImpl(this._self, this._then);

  final Composer _self;
  final $Res Function(Composer) _then;

/// Create a copy of Composer
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? field = null,Object? focus = null,Object? images = null,Object? restored = null,Object? prompts = freezed,Object? recalled = freezed,Object? editing = freezed,Object? pick = null,}) {
  return _then(Composer(
field: null == field ? _self.field : field // ignore: cast_nullable_to_non_nullable
as TextEditingController,focus: null == focus ? _self.focus : focus // ignore: cast_nullable_to_non_nullable
as FocusNode,images: null == images ? _self.images : images // ignore: cast_nullable_to_non_nullable
as IList<pb.Image>,restored: null == restored ? _self.restored : restored // ignore: cast_nullable_to_non_nullable
as bool,prompts: freezed == prompts ? _self.prompts : prompts // ignore: cast_nullable_to_non_nullable
as IList<String>?,recalled: freezed == recalled ? _self.recalled : recalled // ignore: cast_nullable_to_non_nullable
as int?,editing: freezed == editing ? _self.editing : editing // ignore: cast_nullable_to_non_nullable
as String?,pick: null == pick ? _self.pick : pick // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [Composer].
extension ComposerPatterns on Composer {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Composer value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Composer() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Composer value)  $default,){
final _that = this;
switch (_that) {
case _Composer():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Composer value)?  $default,){
final _that = this;
switch (_that) {
case _Composer() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( TextEditingController field,  FocusNode focus,  IList<pb.Image> images,  bool restored,  IList<String>? prompts,  int? recalled,  String? editing,  int pick)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Composer() when $default != null:
return $default(_that.field,_that.focus,_that.images,_that.restored,_that.prompts,_that.recalled,_that.editing,_that.pick);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( TextEditingController field,  FocusNode focus,  IList<pb.Image> images,  bool restored,  IList<String>? prompts,  int? recalled,  String? editing,  int pick)  $default,) {final _that = this;
switch (_that) {
case _Composer():
return $default(_that.field,_that.focus,_that.images,_that.restored,_that.prompts,_that.recalled,_that.editing,_that.pick);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( TextEditingController field,  FocusNode focus,  IList<pb.Image> images,  bool restored,  IList<String>? prompts,  int? recalled,  String? editing,  int pick)?  $default,) {final _that = this;
switch (_that) {
case _Composer() when $default != null:
return $default(_that.field,_that.focus,_that.images,_that.restored,_that.prompts,_that.recalled,_that.editing,_that.pick);case _:
  return null;

}
}

}

/// @nodoc


class _Composer extends Composer {
  const _Composer({required this.field, required this.focus, this.images = const IListConst([]), this.restored = false, this.prompts, this.recalled, this.editing, this.pick = 0}): super._();
  

@override final  TextEditingController field;
@override final  FocusNode focus;
@override@JsonKey() final  IList<pb.Image> images;
@override@JsonKey() final  bool restored;
@override final  IList<String>? prompts;
@override final  int? recalled;
@override final  String? editing;
@override@JsonKey() final  int pick;

/// Create a copy of Composer
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ComposerCopyWith<_Composer> get copyWith => __$ComposerCopyWithImpl<_Composer>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Composer&&(identical(other.field, field) || other.field == field)&&(identical(other.focus, focus) || other.focus == focus)&&const DeepCollectionEquality().equals(other.images, images)&&(identical(other.restored, restored) || other.restored == restored)&&const DeepCollectionEquality().equals(other.prompts, prompts)&&(identical(other.recalled, recalled) || other.recalled == recalled)&&(identical(other.editing, editing) || other.editing == editing)&&(identical(other.pick, pick) || other.pick == pick));
}


@override
int get hashCode {
    return Object.hash(runtimeType,field,focus,const DeepCollectionEquality().hash(images),restored,const DeepCollectionEquality().hash(prompts),recalled,editing,pick);
}

@override
String toString() {
    return 'Composer(field: $field, focus: $focus, images: $images, restored: $restored, prompts: $prompts, recalled: $recalled, editing: $editing, pick: $pick)';
}


}

/// @nodoc
abstract mixin class _$ComposerCopyWith<$Res> implements $ComposerCopyWith<$Res> {
  factory _$ComposerCopyWith(_Composer value, $Res Function(_Composer) _then) = __$ComposerCopyWithImpl;
@override @useResult
$Res call({
 TextEditingController field, FocusNode focus, IList<pb.Image> images, bool restored, IList<String>? prompts, int? recalled, String? editing, int pick
});




}
/// @nodoc
class __$ComposerCopyWithImpl<$Res>
    implements _$ComposerCopyWith<$Res> {
  __$ComposerCopyWithImpl(this._self, this._then);

  final _Composer _self;
  final $Res Function(_Composer) _then;

/// Create a copy of Composer
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? field = null,Object? focus = null,Object? images = null,Object? restored = null,Object? prompts = freezed,Object? recalled = freezed,Object? editing = freezed,Object? pick = null,}) {
  return _then(_Composer(
field: null == field ? _self.field : field // ignore: cast_nullable_to_non_nullable
as TextEditingController,focus: null == focus ? _self.focus : focus // ignore: cast_nullable_to_non_nullable
as FocusNode,images: null == images ? _self.images : images // ignore: cast_nullable_to_non_nullable
as IList<pb.Image>,restored: null == restored ? _self.restored : restored // ignore: cast_nullable_to_non_nullable
as bool,prompts: freezed == prompts ? _self.prompts : prompts // ignore: cast_nullable_to_non_nullable
as IList<String>?,recalled: freezed == recalled ? _self.recalled : recalled // ignore: cast_nullable_to_non_nullable
as int?,editing: freezed == editing ? _self.editing : editing // ignore: cast_nullable_to_non_nullable
as String?,pick: null == pick ? _self.pick : pick // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
