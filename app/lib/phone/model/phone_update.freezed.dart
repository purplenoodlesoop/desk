// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'phone_update.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$PhoneUpdate {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is PhoneUpdate);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'PhoneUpdate()';
}


}

/// @nodoc
class $PhoneUpdateCopyWith<$Res>  {
$PhoneUpdateCopyWith(PhoneUpdate _, $Res Function(PhoneUpdate) __);
}


/// Adds pattern-matching-related methods to [PhoneUpdate].
extension PhoneUpdatePatterns on PhoneUpdate {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( Current value)?  current,TResult Function( Available value)?  available,TResult Function( Fetching value)?  fetching,TResult Function( Failed value)?  failed,required TResult orElse(),}){
final _that = this;
switch (_that) {
case Current() when current != null:
return current(_that);case Available() when available != null:
return available(_that);case Fetching() when fetching != null:
return fetching(_that);case Failed() when failed != null:
return failed(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( Current value)  current,required TResult Function( Available value)  available,required TResult Function( Fetching value)  fetching,required TResult Function( Failed value)  failed,}){
final _that = this;
switch (_that) {
case Current():
return current(_that);case Available():
return available(_that);case Fetching():
return fetching(_that);case Failed():
return failed(_that);}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( Current value)?  current,TResult? Function( Available value)?  available,TResult? Function( Fetching value)?  fetching,TResult? Function( Failed value)?  failed,}){
final _that = this;
switch (_that) {
case Current() when current != null:
return current(_that);case Available() when available != null:
return available(_that);case Fetching() when fetching != null:
return fetching(_that);case Failed() when failed != null:
return failed(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function()?  current,TResult Function( Release release)?  available,TResult Function( Release release)?  fetching,TResult Function( String reason)?  failed,required TResult orElse(),}) {final _that = this;
switch (_that) {
case Current() when current != null:
return current();case Available() when available != null:
return available(_that.release);case Fetching() when fetching != null:
return fetching(_that.release);case Failed() when failed != null:
return failed(_that.reason);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function()  current,required TResult Function( Release release)  available,required TResult Function( Release release)  fetching,required TResult Function( String reason)  failed,}) {final _that = this;
switch (_that) {
case Current():
return current();case Available():
return available(_that.release);case Fetching():
return fetching(_that.release);case Failed():
return failed(_that.reason);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function()?  current,TResult? Function( Release release)?  available,TResult? Function( Release release)?  fetching,TResult? Function( String reason)?  failed,}) {final _that = this;
switch (_that) {
case Current() when current != null:
return current();case Available() when available != null:
return available(_that.release);case Fetching() when fetching != null:
return fetching(_that.release);case Failed() when failed != null:
return failed(_that.reason);case _:
  return null;

}
}

}

/// @nodoc


class Current implements PhoneUpdate {
  const Current();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is Current);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'PhoneUpdate.current()';
}


}




/// @nodoc


class Available implements PhoneUpdate {
  const Available({required this.release});
  

 final  Release release;

/// Create a copy of PhoneUpdate
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AvailableCopyWith<Available> get copyWith => _$AvailableCopyWithImpl<Available>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is Available&&(identical(other.release, release) || other.release == release));
}


@override
int get hashCode {
    return Object.hash(runtimeType,release);
}

@override
String toString() {
    return 'PhoneUpdate.available(release: $release)';
}


}

/// @nodoc
abstract mixin class $AvailableCopyWith<$Res> implements $PhoneUpdateCopyWith<$Res> {
  factory $AvailableCopyWith(Available value, $Res Function(Available) _then) = _$AvailableCopyWithImpl;
@useResult
$Res call({
 Release release
});




}
/// @nodoc
class _$AvailableCopyWithImpl<$Res>
    implements $AvailableCopyWith<$Res> {
  _$AvailableCopyWithImpl(this._self, this._then);

  final Available _self;
  final $Res Function(Available) _then;

/// Create a copy of PhoneUpdate
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? release = null,}) {
  return _then(Available(
release: null == release ? _self.release : release // ignore: cast_nullable_to_non_nullable
as Release,
  ));
}


}

/// @nodoc


class Fetching implements PhoneUpdate {
  const Fetching({required this.release});
  

 final  Release release;

/// Create a copy of PhoneUpdate
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$FetchingCopyWith<Fetching> get copyWith => _$FetchingCopyWithImpl<Fetching>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is Fetching&&(identical(other.release, release) || other.release == release));
}


@override
int get hashCode {
    return Object.hash(runtimeType,release);
}

@override
String toString() {
    return 'PhoneUpdate.fetching(release: $release)';
}


}

/// @nodoc
abstract mixin class $FetchingCopyWith<$Res> implements $PhoneUpdateCopyWith<$Res> {
  factory $FetchingCopyWith(Fetching value, $Res Function(Fetching) _then) = _$FetchingCopyWithImpl;
@useResult
$Res call({
 Release release
});




}
/// @nodoc
class _$FetchingCopyWithImpl<$Res>
    implements $FetchingCopyWith<$Res> {
  _$FetchingCopyWithImpl(this._self, this._then);

  final Fetching _self;
  final $Res Function(Fetching) _then;

/// Create a copy of PhoneUpdate
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? release = null,}) {
  return _then(Fetching(
release: null == release ? _self.release : release // ignore: cast_nullable_to_non_nullable
as Release,
  ));
}


}

/// @nodoc


class Failed implements PhoneUpdate {
  const Failed({required this.reason});
  

 final  String reason;

/// Create a copy of PhoneUpdate
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$FailedCopyWith<Failed> get copyWith => _$FailedCopyWithImpl<Failed>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is Failed&&(identical(other.reason, reason) || other.reason == reason));
}


@override
int get hashCode {
    return Object.hash(runtimeType,reason);
}

@override
String toString() {
    return 'PhoneUpdate.failed(reason: $reason)';
}


}

/// @nodoc
abstract mixin class $FailedCopyWith<$Res> implements $PhoneUpdateCopyWith<$Res> {
  factory $FailedCopyWith(Failed value, $Res Function(Failed) _then) = _$FailedCopyWithImpl;
@useResult
$Res call({
 String reason
});




}
/// @nodoc
class _$FailedCopyWithImpl<$Res>
    implements $FailedCopyWith<$Res> {
  _$FailedCopyWithImpl(this._self, this._then);

  final Failed _self;
  final $Res Function(Failed) _then;

/// Create a copy of PhoneUpdate
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? reason = null,}) {
  return _then(Failed(
reason: null == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
