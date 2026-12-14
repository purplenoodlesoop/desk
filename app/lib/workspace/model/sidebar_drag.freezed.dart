// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'sidebar_drag.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$SidebarDrag {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SidebarDrag);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'SidebarDrag()';
}


}

/// @nodoc
class $SidebarDragCopyWith<$Res>  {
$SidebarDragCopyWith(SidebarDrag _, $Res Function(SidebarDrag) __);
}


/// Adds pattern-matching-related methods to [SidebarDrag].
extension SidebarDragPatterns on SidebarDrag {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( Dragging value)?  dragging,TResult Function( Sent value)?  sent,required TResult orElse(),}){
final _that = this;
switch (_that) {
case Dragging() when dragging != null:
return dragging(_that);case Sent() when sent != null:
return sent(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( Dragging value)  dragging,required TResult Function( Sent value)  sent,}){
final _that = this;
switch (_that) {
case Dragging():
return dragging(_that);case Sent():
return sent(_that);}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( Dragging value)?  dragging,TResult? Function( Sent value)?  sent,}){
final _that = this;
switch (_that) {
case Dragging() when dragging != null:
return dragging(_that);case Sent() when sent != null:
return sent(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function( double width)?  dragging,TResult Function( Sidebar sidebar)?  sent,required TResult orElse(),}) {final _that = this;
switch (_that) {
case Dragging() when dragging != null:
return dragging(_that.width);case Sent() when sent != null:
return sent(_that.sidebar);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function( double width)  dragging,required TResult Function( Sidebar sidebar)  sent,}) {final _that = this;
switch (_that) {
case Dragging():
return dragging(_that.width);case Sent():
return sent(_that.sidebar);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function( double width)?  dragging,TResult? Function( Sidebar sidebar)?  sent,}) {final _that = this;
switch (_that) {
case Dragging() when dragging != null:
return dragging(_that.width);case Sent() when sent != null:
return sent(_that.sidebar);case _:
  return null;

}
}

}

/// @nodoc


class Dragging implements SidebarDrag {
  const Dragging(this.width);
  

 final  double width;

/// Create a copy of SidebarDrag
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DraggingCopyWith<Dragging> get copyWith => _$DraggingCopyWithImpl<Dragging>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is Dragging&&(identical(other.width, width) || other.width == width));
}


@override
int get hashCode {
    return Object.hash(runtimeType,width);
}

@override
String toString() {
    return 'SidebarDrag.dragging(width: $width)';
}


}

/// @nodoc
abstract mixin class $DraggingCopyWith<$Res> implements $SidebarDragCopyWith<$Res> {
  factory $DraggingCopyWith(Dragging value, $Res Function(Dragging) _then) = _$DraggingCopyWithImpl;
@useResult
$Res call({
 double width
});




}
/// @nodoc
class _$DraggingCopyWithImpl<$Res>
    implements $DraggingCopyWith<$Res> {
  _$DraggingCopyWithImpl(this._self, this._then);

  final Dragging _self;
  final $Res Function(Dragging) _then;

/// Create a copy of SidebarDrag
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? width = null,}) {
  return _then(Dragging(
null == width ? _self.width : width // ignore: cast_nullable_to_non_nullable
as double,
  ));
}


}

/// @nodoc


class Sent implements SidebarDrag {
  const Sent(this.sidebar);
  

 final  Sidebar sidebar;

/// Create a copy of SidebarDrag
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SentCopyWith<Sent> get copyWith => _$SentCopyWithImpl<Sent>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is Sent&&(identical(other.sidebar, sidebar) || other.sidebar == sidebar));
}


@override
int get hashCode {
    return Object.hash(runtimeType,sidebar);
}

@override
String toString() {
    return 'SidebarDrag.sent(sidebar: $sidebar)';
}


}

/// @nodoc
abstract mixin class $SentCopyWith<$Res> implements $SidebarDragCopyWith<$Res> {
  factory $SentCopyWith(Sent value, $Res Function(Sent) _then) = _$SentCopyWithImpl;
@useResult
$Res call({
 Sidebar sidebar
});




}
/// @nodoc
class _$SentCopyWithImpl<$Res>
    implements $SentCopyWith<$Res> {
  _$SentCopyWithImpl(this._self, this._then);

  final Sent _self;
  final $Res Function(Sent) _then;

/// Create a copy of SidebarDrag
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? sidebar = null,}) {
  return _then(Sent(
null == sidebar ? _self.sidebar : sidebar // ignore: cast_nullable_to_non_nullable
as Sidebar,
  ));
}


}

// dart format on
