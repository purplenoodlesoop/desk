// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'link.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$Link {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is Link);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'Link()';
}


}

/// @nodoc
class $LinkCopyWith<$Res>  {
$LinkCopyWith(Link _, $Res Function(Link) __);
}


/// Adds pattern-matching-related methods to [Link].
extension LinkPatterns on Link {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( Connecting value)?  connecting,TResult Function( Up value)?  up,TResult Function( Down value)?  down,required TResult orElse(),}){
final _that = this;
switch (_that) {
case Connecting() when connecting != null:
return connecting(_that);case Up() when up != null:
return up(_that);case Down() when down != null:
return down(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( Connecting value)  connecting,required TResult Function( Up value)  up,required TResult Function( Down value)  down,}){
final _that = this;
switch (_that) {
case Connecting():
return connecting(_that);case Up():
return up(_that);case Down():
return down(_that);}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( Connecting value)?  connecting,TResult? Function( Up value)?  up,TResult? Function( Down value)?  down,}){
final _that = this;
switch (_that) {
case Connecting() when connecting != null:
return connecting(_that);case Up() when up != null:
return up(_that);case Down() when down != null:
return down(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function()?  connecting,TResult Function()?  up,TResult Function( String reason,  String detail,  DateTime retryAt,  DateTime since)?  down,required TResult orElse(),}) {final _that = this;
switch (_that) {
case Connecting() when connecting != null:
return connecting();case Up() when up != null:
return up();case Down() when down != null:
return down(_that.reason,_that.detail,_that.retryAt,_that.since);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function()  connecting,required TResult Function()  up,required TResult Function( String reason,  String detail,  DateTime retryAt,  DateTime since)  down,}) {final _that = this;
switch (_that) {
case Connecting():
return connecting();case Up():
return up();case Down():
return down(_that.reason,_that.detail,_that.retryAt,_that.since);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function()?  connecting,TResult? Function()?  up,TResult? Function( String reason,  String detail,  DateTime retryAt,  DateTime since)?  down,}) {final _that = this;
switch (_that) {
case Connecting() when connecting != null:
return connecting();case Up() when up != null:
return up();case Down() when down != null:
return down(_that.reason,_that.detail,_that.retryAt,_that.since);case _:
  return null;

}
}

}

/// @nodoc


class Connecting implements Link {
  const Connecting();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is Connecting);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'Link.connecting()';
}


}




/// @nodoc


class Up implements Link {
  const Up();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is Up);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'Link.up()';
}


}




/// @nodoc


class Down implements Link {
  const Down({required this.reason, required this.detail, required this.retryAt, required this.since});
  

 final  String reason;
 final  String detail;
 final  DateTime retryAt;
 final  DateTime since;

/// Create a copy of Link
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DownCopyWith<Down> get copyWith => _$DownCopyWithImpl<Down>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is Down&&(identical(other.reason, reason) || other.reason == reason)&&(identical(other.detail, detail) || other.detail == detail)&&(identical(other.retryAt, retryAt) || other.retryAt == retryAt)&&(identical(other.since, since) || other.since == since));
}


@override
int get hashCode {
    return Object.hash(runtimeType,reason,detail,retryAt,since);
}

@override
String toString() {
    return 'Link.down(reason: $reason, detail: $detail, retryAt: $retryAt, since: $since)';
}


}

/// @nodoc
abstract mixin class $DownCopyWith<$Res> implements $LinkCopyWith<$Res> {
  factory $DownCopyWith(Down value, $Res Function(Down) _then) = _$DownCopyWithImpl;
@useResult
$Res call({
 String reason, String detail, DateTime retryAt, DateTime since
});




}
/// @nodoc
class _$DownCopyWithImpl<$Res>
    implements $DownCopyWith<$Res> {
  _$DownCopyWithImpl(this._self, this._then);

  final Down _self;
  final $Res Function(Down) _then;

/// Create a copy of Link
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? reason = null,Object? detail = null,Object? retryAt = null,Object? since = null,}) {
  return _then(Down(
reason: null == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as String,detail: null == detail ? _self.detail : detail // ignore: cast_nullable_to_non_nullable
as String,retryAt: null == retryAt ? _self.retryAt : retryAt // ignore: cast_nullable_to_non_nullable
as DateTime,since: null == since ? _self.since : since // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}

// dart format on
