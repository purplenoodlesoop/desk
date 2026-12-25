// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'failure.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$Failure {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is Failure);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'Failure()';
}


}

/// @nodoc
class $FailureCopyWith<$Res>  {
$FailureCopyWith(Failure _, $Res Function(Failure) __);
}


/// Adds pattern-matching-related methods to [Failure].
extension FailurePatterns on Failure {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( Ended value)?  ended,TResult Function( Grpc value)?  grpc,TResult Function( Other value)?  other,TResult Function( Said value)?  said,required TResult orElse(),}){
final _that = this;
switch (_that) {
case Ended() when ended != null:
return ended(_that);case Grpc() when grpc != null:
return grpc(_that);case Other() when other != null:
return other(_that);case Said() when said != null:
return said(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( Ended value)  ended,required TResult Function( Grpc value)  grpc,required TResult Function( Other value)  other,required TResult Function( Said value)  said,}){
final _that = this;
switch (_that) {
case Ended():
return ended(_that);case Grpc():
return grpc(_that);case Other():
return other(_that);case Said():
return said(_that);}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( Ended value)?  ended,TResult? Function( Grpc value)?  grpc,TResult? Function( Other value)?  other,TResult? Function( Said value)?  said,}){
final _that = this;
switch (_that) {
case Ended() when ended != null:
return ended(_that);case Grpc() when grpc != null:
return grpc(_that);case Other() when other != null:
return other(_that);case Said() when said != null:
return said(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function()?  ended,TResult Function( GrpcError error)?  grpc,TResult Function( String text)?  other,TResult Function( String text)?  said,required TResult orElse(),}) {final _that = this;
switch (_that) {
case Ended() when ended != null:
return ended();case Grpc() when grpc != null:
return grpc(_that.error);case Other() when other != null:
return other(_that.text);case Said() when said != null:
return said(_that.text);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function()  ended,required TResult Function( GrpcError error)  grpc,required TResult Function( String text)  other,required TResult Function( String text)  said,}) {final _that = this;
switch (_that) {
case Ended():
return ended();case Grpc():
return grpc(_that.error);case Other():
return other(_that.text);case Said():
return said(_that.text);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function()?  ended,TResult? Function( GrpcError error)?  grpc,TResult? Function( String text)?  other,TResult? Function( String text)?  said,}) {final _that = this;
switch (_that) {
case Ended() when ended != null:
return ended();case Grpc() when grpc != null:
return grpc(_that.error);case Other() when other != null:
return other(_that.text);case Said() when said != null:
return said(_that.text);case _:
  return null;

}
}

}

/// @nodoc


class Ended extends Failure {
  const Ended(): super._();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is Ended);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'Failure.ended()';
}


}




/// @nodoc


class Grpc extends Failure {
  const Grpc(this.error): super._();
  

 final  GrpcError error;

/// Create a copy of Failure
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$GrpcCopyWith<Grpc> get copyWith => _$GrpcCopyWithImpl<Grpc>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is Grpc&&(identical(other.error, error) || other.error == error));
}


@override
int get hashCode {
    return Object.hash(runtimeType,error);
}

@override
String toString() {
    return 'Failure.grpc(error: $error)';
}


}

/// @nodoc
abstract mixin class $GrpcCopyWith<$Res> implements $FailureCopyWith<$Res> {
  factory $GrpcCopyWith(Grpc value, $Res Function(Grpc) _then) = _$GrpcCopyWithImpl;
@useResult
$Res call({
 GrpcError error
});




}
/// @nodoc
class _$GrpcCopyWithImpl<$Res>
    implements $GrpcCopyWith<$Res> {
  _$GrpcCopyWithImpl(this._self, this._then);

  final Grpc _self;
  final $Res Function(Grpc) _then;

/// Create a copy of Failure
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? error = null,}) {
  return _then(Grpc(
null == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as GrpcError,
  ));
}


}

/// @nodoc


class Other extends Failure {
  const Other(this.text): super._();
  

 final  String text;

/// Create a copy of Failure
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OtherCopyWith<Other> get copyWith => _$OtherCopyWithImpl<Other>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is Other&&(identical(other.text, text) || other.text == text));
}


@override
int get hashCode {
    return Object.hash(runtimeType,text);
}

@override
String toString() {
    return 'Failure.other(text: $text)';
}


}

/// @nodoc
abstract mixin class $OtherCopyWith<$Res> implements $FailureCopyWith<$Res> {
  factory $OtherCopyWith(Other value, $Res Function(Other) _then) = _$OtherCopyWithImpl;
@useResult
$Res call({
 String text
});




}
/// @nodoc
class _$OtherCopyWithImpl<$Res>
    implements $OtherCopyWith<$Res> {
  _$OtherCopyWithImpl(this._self, this._then);

  final Other _self;
  final $Res Function(Other) _then;

/// Create a copy of Failure
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? text = null,}) {
  return _then(Other(
null == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc


class Said extends Failure {
  const Said(this.text): super._();
  

 final  String text;

/// Create a copy of Failure
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SaidCopyWith<Said> get copyWith => _$SaidCopyWithImpl<Said>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is Said&&(identical(other.text, text) || other.text == text));
}


@override
int get hashCode {
    return Object.hash(runtimeType,text);
}

@override
String toString() {
    return 'Failure.said(text: $text)';
}


}

/// @nodoc
abstract mixin class $SaidCopyWith<$Res> implements $FailureCopyWith<$Res> {
  factory $SaidCopyWith(Said value, $Res Function(Said) _then) = _$SaidCopyWithImpl;
@useResult
$Res call({
 String text
});




}
/// @nodoc
class _$SaidCopyWithImpl<$Res>
    implements $SaidCopyWith<$Res> {
  _$SaidCopyWithImpl(this._self, this._then);

  final Said _self;
  final $Res Function(Said) _then;

/// Create a copy of Failure
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? text = null,}) {
  return _then(Said(
null == text ? _self.text : text // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
