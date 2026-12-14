// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'feed.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$Feed {

 TerminalController get terminal; FocusNode get focus;
/// Create a copy of Feed
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$FeedCopyWith<Feed> get copyWith => _$FeedCopyWithImpl<Feed>(this as Feed, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as Feed;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Feed&&(identical(other.terminal, _this.terminal) || other.terminal == _this.terminal)&&(identical(other.focus, _this.focus) || other.focus == _this.focus));
}


@override
int get hashCode {
  final _this = this as Feed;
  return Object.hash(runtimeType,_this.terminal,_this.focus);
}

@override
String toString() {
  final _this = this as Feed;
  return 'Feed(terminal: ${_this.terminal}, focus: ${_this.focus})';
}


}

/// @nodoc
abstract mixin class $FeedCopyWith<$Res>  {
  factory $FeedCopyWith(Feed value, $Res Function(Feed) _then) = _$FeedCopyWithImpl;
@useResult
$Res call({
 TerminalController terminal, FocusNode focus
});




}
/// @nodoc
class _$FeedCopyWithImpl<$Res>
    implements $FeedCopyWith<$Res> {
  _$FeedCopyWithImpl(this._self, this._then);

  final Feed _self;
  final $Res Function(Feed) _then;

/// Create a copy of Feed
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? terminal = null,Object? focus = null,}) {
  return _then(_self.copyWith(
terminal: null == terminal ? _self.terminal : terminal // ignore: cast_nullable_to_non_nullable
as TerminalController,focus: null == focus ? _self.focus : focus // ignore: cast_nullable_to_non_nullable
as FocusNode,
  ));
}

}


/// Adds pattern-matching-related methods to [Feed].
extension FeedPatterns on Feed {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( Reading value)?  reading,TResult Function( Live value)?  live,required TResult orElse(),}){
final _that = this;
switch (_that) {
case Reading() when reading != null:
return reading(_that);case Live() when live != null:
return live(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( Reading value)  reading,required TResult Function( Live value)  live,}){
final _that = this;
switch (_that) {
case Reading():
return reading(_that);case Live():
return live(_that);}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( Reading value)?  reading,TResult? Function( Live value)?  live,}){
final _that = this;
switch (_that) {
case Reading() when reading != null:
return reading(_that);case Live() when live != null:
return live(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function( TerminalController terminal,  FocusNode focus,  IList<wire.Event> pending,  ReadResponse? read,  bool sized)?  reading,TResult Function( TerminalController terminal,  FocusNode focus,  bool exited,  int exitCode)?  live,required TResult orElse(),}) {final _that = this;
switch (_that) {
case Reading() when reading != null:
return reading(_that.terminal,_that.focus,_that.pending,_that.read,_that.sized);case Live() when live != null:
return live(_that.terminal,_that.focus,_that.exited,_that.exitCode);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function( TerminalController terminal,  FocusNode focus,  IList<wire.Event> pending,  ReadResponse? read,  bool sized)  reading,required TResult Function( TerminalController terminal,  FocusNode focus,  bool exited,  int exitCode)  live,}) {final _that = this;
switch (_that) {
case Reading():
return reading(_that.terminal,_that.focus,_that.pending,_that.read,_that.sized);case Live():
return live(_that.terminal,_that.focus,_that.exited,_that.exitCode);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function( TerminalController terminal,  FocusNode focus,  IList<wire.Event> pending,  ReadResponse? read,  bool sized)?  reading,TResult? Function( TerminalController terminal,  FocusNode focus,  bool exited,  int exitCode)?  live,}) {final _that = this;
switch (_that) {
case Reading() when reading != null:
return reading(_that.terminal,_that.focus,_that.pending,_that.read,_that.sized);case Live() when live != null:
return live(_that.terminal,_that.focus,_that.exited,_that.exitCode);case _:
  return null;

}
}

}

/// @nodoc


class Reading extends Feed {
  const Reading({required this.terminal, required this.focus, this.pending = const IListConst([]), this.read, this.sized = false}): super._();
  

@override final  TerminalController terminal;
@override final  FocusNode focus;
@JsonKey() final  IList<wire.Event> pending;
 final  ReadResponse? read;
@JsonKey() final  bool sized;

/// Create a copy of Feed
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ReadingCopyWith<Reading> get copyWith => _$ReadingCopyWithImpl<Reading>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is Reading&&(identical(other.terminal, terminal) || other.terminal == terminal)&&(identical(other.focus, focus) || other.focus == focus)&&const DeepCollectionEquality().equals(other.pending, pending)&&(identical(other.read, read) || other.read == read)&&(identical(other.sized, sized) || other.sized == sized));
}


@override
int get hashCode {
    return Object.hash(runtimeType,terminal,focus,const DeepCollectionEquality().hash(pending),read,sized);
}

@override
String toString() {
    return 'Feed.reading(terminal: $terminal, focus: $focus, pending: $pending, read: $read, sized: $sized)';
}


}

/// @nodoc
abstract mixin class $ReadingCopyWith<$Res> implements $FeedCopyWith<$Res> {
  factory $ReadingCopyWith(Reading value, $Res Function(Reading) _then) = _$ReadingCopyWithImpl;
@override @useResult
$Res call({
 TerminalController terminal, FocusNode focus, IList<wire.Event> pending, ReadResponse? read, bool sized
});




}
/// @nodoc
class _$ReadingCopyWithImpl<$Res>
    implements $ReadingCopyWith<$Res> {
  _$ReadingCopyWithImpl(this._self, this._then);

  final Reading _self;
  final $Res Function(Reading) _then;

/// Create a copy of Feed
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? terminal = null,Object? focus = null,Object? pending = null,Object? read = freezed,Object? sized = null,}) {
  return _then(Reading(
terminal: null == terminal ? _self.terminal : terminal // ignore: cast_nullable_to_non_nullable
as TerminalController,focus: null == focus ? _self.focus : focus // ignore: cast_nullable_to_non_nullable
as FocusNode,pending: null == pending ? _self.pending : pending // ignore: cast_nullable_to_non_nullable
as IList<wire.Event>,read: freezed == read ? _self.read : read // ignore: cast_nullable_to_non_nullable
as ReadResponse?,sized: null == sized ? _self.sized : sized // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

/// @nodoc


class Live extends Feed {
  const Live({required this.terminal, required this.focus, this.exited = false, this.exitCode = 0}): super._();
  

@override final  TerminalController terminal;
@override final  FocusNode focus;
@JsonKey() final  bool exited;
@JsonKey() final  int exitCode;

/// Create a copy of Feed
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$LiveCopyWith<Live> get copyWith => _$LiveCopyWithImpl<Live>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is Live&&(identical(other.terminal, terminal) || other.terminal == terminal)&&(identical(other.focus, focus) || other.focus == focus)&&(identical(other.exited, exited) || other.exited == exited)&&(identical(other.exitCode, exitCode) || other.exitCode == exitCode));
}


@override
int get hashCode {
    return Object.hash(runtimeType,terminal,focus,exited,exitCode);
}

@override
String toString() {
    return 'Feed.live(terminal: $terminal, focus: $focus, exited: $exited, exitCode: $exitCode)';
}


}

/// @nodoc
abstract mixin class $LiveCopyWith<$Res> implements $FeedCopyWith<$Res> {
  factory $LiveCopyWith(Live value, $Res Function(Live) _then) = _$LiveCopyWithImpl;
@override @useResult
$Res call({
 TerminalController terminal, FocusNode focus, bool exited, int exitCode
});




}
/// @nodoc
class _$LiveCopyWithImpl<$Res>
    implements $LiveCopyWith<$Res> {
  _$LiveCopyWithImpl(this._self, this._then);

  final Live _self;
  final $Res Function(Live) _then;

/// Create a copy of Feed
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? terminal = null,Object? focus = null,Object? exited = null,Object? exitCode = null,}) {
  return _then(Live(
terminal: null == terminal ? _self.terminal : terminal // ignore: cast_nullable_to_non_nullable
as TerminalController,focus: null == focus ? _self.focus : focus // ignore: cast_nullable_to_non_nullable
as FocusNode,exited: null == exited ? _self.exited : exited // ignore: cast_nullable_to_non_nullable
as bool,exitCode: null == exitCode ? _self.exitCode : exitCode // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
