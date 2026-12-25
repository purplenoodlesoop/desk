// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'transcript.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$Transcript {

 ClaudeTabState? get state;
/// Create a copy of Transcript
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TranscriptCopyWith<Transcript> get copyWith => _$TranscriptCopyWithImpl<Transcript>(this as Transcript, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as Transcript;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Transcript&&(identical(other.state, _this.state) || other.state == _this.state));
}


@override
int get hashCode {
  final _this = this as Transcript;
  return Object.hash(runtimeType,_this.state);
}

@override
String toString() {
  final _this = this as Transcript;
  return 'Transcript(state: ${_this.state})';
}


}

/// @nodoc
abstract mixin class $TranscriptCopyWith<$Res>  {
  factory $TranscriptCopyWith(Transcript value, $Res Function(Transcript) _then) = _$TranscriptCopyWithImpl;
@useResult
$Res call({
 ClaudeTabState state
});




}
/// @nodoc
class _$TranscriptCopyWithImpl<$Res>
    implements $TranscriptCopyWith<$Res> {
  _$TranscriptCopyWithImpl(this._self, this._then);

  final Transcript _self;
  final $Res Function(Transcript) _then;

/// Create a copy of Transcript
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? state = null,}) {
  return _then(_self.copyWith(
state: null == state ? _self.state! : state // ignore: cast_nullable_to_non_nullable
as ClaudeTabState,
  ));
}

}


/// Adds pattern-matching-related methods to [Transcript].
extension TranscriptPatterns on Transcript {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( Unloaded value)?  unloaded,TResult Function( Loading value)?  loading,TResult Function( Loaded value)?  loaded,required TResult orElse(),}){
final _that = this;
switch (_that) {
case Unloaded() when unloaded != null:
return unloaded(_that);case Loading() when loading != null:
return loading(_that);case Loaded() when loaded != null:
return loaded(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( Unloaded value)  unloaded,required TResult Function( Loading value)  loading,required TResult Function( Loaded value)  loaded,}){
final _that = this;
switch (_that) {
case Unloaded():
return unloaded(_that);case Loading():
return loading(_that);case Loaded():
return loaded(_that);}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( Unloaded value)?  unloaded,TResult? Function( Loading value)?  loading,TResult? Function( Loaded value)?  loaded,}){
final _that = this;
switch (_that) {
case Unloaded() when unloaded != null:
return unloaded(_that);case Loading() when loading != null:
return loading(_that);case Loaded() when loaded != null:
return loaded(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function( ClaudeTabState? state,  bool failed,  Loaded? before)?  unloaded,TResult Function( ClaudeTabState? state,  Loaded? before,  IList<wire.Event> pending)?  loading,TResult Function( ClaudeTabState state,  IList<Item> items,  int sequence,  bool earlier)?  loaded,required TResult orElse(),}) {final _that = this;
switch (_that) {
case Unloaded() when unloaded != null:
return unloaded(_that.state,_that.failed,_that.before);case Loading() when loading != null:
return loading(_that.state,_that.before,_that.pending);case Loaded() when loaded != null:
return loaded(_that.state,_that.items,_that.sequence,_that.earlier);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function( ClaudeTabState? state,  bool failed,  Loaded? before)  unloaded,required TResult Function( ClaudeTabState? state,  Loaded? before,  IList<wire.Event> pending)  loading,required TResult Function( ClaudeTabState state,  IList<Item> items,  int sequence,  bool earlier)  loaded,}) {final _that = this;
switch (_that) {
case Unloaded():
return unloaded(_that.state,_that.failed,_that.before);case Loading():
return loading(_that.state,_that.before,_that.pending);case Loaded():
return loaded(_that.state,_that.items,_that.sequence,_that.earlier);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function( ClaudeTabState? state,  bool failed,  Loaded? before)?  unloaded,TResult? Function( ClaudeTabState? state,  Loaded? before,  IList<wire.Event> pending)?  loading,TResult? Function( ClaudeTabState state,  IList<Item> items,  int sequence,  bool earlier)?  loaded,}) {final _that = this;
switch (_that) {
case Unloaded() when unloaded != null:
return unloaded(_that.state,_that.failed,_that.before);case Loading() when loading != null:
return loading(_that.state,_that.before,_that.pending);case Loaded() when loaded != null:
return loaded(_that.state,_that.items,_that.sequence,_that.earlier);case _:
  return null;

}
}

}

/// @nodoc


class Unloaded extends Transcript {
  const Unloaded({this.state, this.failed = false, this.before}): super._();
  

@override final  ClaudeTabState? state;
/// The last try to load it failed.
@JsonKey() final  bool failed;
/// The conversation as it was when the machine was last heard: still
/// there to read while it is away, and until it is loaded again.
 final  Loaded? before;

/// Create a copy of Transcript
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$UnloadedCopyWith<Unloaded> get copyWith => _$UnloadedCopyWithImpl<Unloaded>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is Unloaded&&(identical(other.state, state) || other.state == state)&&(identical(other.failed, failed) || other.failed == failed)&&const DeepCollectionEquality().equals(other.before, before));
}


@override
int get hashCode {
    return Object.hash(runtimeType,state,failed,const DeepCollectionEquality().hash(before));
}

@override
String toString() {
    return 'Transcript.unloaded(state: $state, failed: $failed, before: $before)';
}


}

/// @nodoc
abstract mixin class $UnloadedCopyWith<$Res> implements $TranscriptCopyWith<$Res> {
  factory $UnloadedCopyWith(Unloaded value, $Res Function(Unloaded) _then) = _$UnloadedCopyWithImpl;
@override @useResult
$Res call({
 ClaudeTabState? state, bool failed, Loaded? before
});




}
/// @nodoc
class _$UnloadedCopyWithImpl<$Res>
    implements $UnloadedCopyWith<$Res> {
  _$UnloadedCopyWithImpl(this._self, this._then);

  final Unloaded _self;
  final $Res Function(Unloaded) _then;

/// Create a copy of Transcript
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? state = freezed,Object? failed = null,Object? before = freezed,}) {
  return _then(Unloaded(
state: freezed == state ? _self.state : state // ignore: cast_nullable_to_non_nullable
as ClaudeTabState?,failed: null == failed ? _self.failed : failed // ignore: cast_nullable_to_non_nullable
as bool,before: freezed == before ? _self.before : before // ignore: cast_nullable_to_non_nullable
as Loaded?,
  ));
}


}

/// @nodoc


class Loading extends Transcript {
  const Loading({this.state, this.before, this.pending = const IListConst([])}): super._();
  

@override final  ClaudeTabState? state;
 final  Loaded? before;
@JsonKey() final  IList<wire.Event> pending;

/// Create a copy of Transcript
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$LoadingCopyWith<Loading> get copyWith => _$LoadingCopyWithImpl<Loading>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is Loading&&(identical(other.state, state) || other.state == state)&&const DeepCollectionEquality().equals(other.before, before)&&const DeepCollectionEquality().equals(other.pending, pending));
}


@override
int get hashCode {
    return Object.hash(runtimeType,state,const DeepCollectionEquality().hash(before),const DeepCollectionEquality().hash(pending));
}

@override
String toString() {
    return 'Transcript.loading(state: $state, before: $before, pending: $pending)';
}


}

/// @nodoc
abstract mixin class $LoadingCopyWith<$Res> implements $TranscriptCopyWith<$Res> {
  factory $LoadingCopyWith(Loading value, $Res Function(Loading) _then) = _$LoadingCopyWithImpl;
@override @useResult
$Res call({
 ClaudeTabState? state, Loaded? before, IList<wire.Event> pending
});




}
/// @nodoc
class _$LoadingCopyWithImpl<$Res>
    implements $LoadingCopyWith<$Res> {
  _$LoadingCopyWithImpl(this._self, this._then);

  final Loading _self;
  final $Res Function(Loading) _then;

/// Create a copy of Transcript
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? state = freezed,Object? before = freezed,Object? pending = null,}) {
  return _then(Loading(
state: freezed == state ? _self.state : state // ignore: cast_nullable_to_non_nullable
as ClaudeTabState?,before: freezed == before ? _self.before : before // ignore: cast_nullable_to_non_nullable
as Loaded?,pending: null == pending ? _self.pending : pending // ignore: cast_nullable_to_non_nullable
as IList<wire.Event>,
  ));
}


}

/// @nodoc


class Loaded extends Transcript {
  const Loaded({required this.state, required this.items, required this.sequence, this.earlier = false}): super._();
  

@override final  ClaudeTabState state;
 final  IList<Item> items;
 final  int sequence;
/// The conversation goes on before these items, still to be loaded.
@JsonKey() final  bool earlier;

/// Create a copy of Transcript
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$LoadedCopyWith<Loaded> get copyWith => _$LoadedCopyWithImpl<Loaded>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is Loaded&&(identical(other.state, state) || other.state == state)&&const DeepCollectionEquality().equals(other.items, items)&&(identical(other.sequence, sequence) || other.sequence == sequence)&&(identical(other.earlier, earlier) || other.earlier == earlier));
}


@override
int get hashCode {
    return Object.hash(runtimeType,state,const DeepCollectionEquality().hash(items),sequence,earlier);
}

@override
String toString() {
    return 'Transcript.loaded(state: $state, items: $items, sequence: $sequence, earlier: $earlier)';
}


}

/// @nodoc
abstract mixin class $LoadedCopyWith<$Res> implements $TranscriptCopyWith<$Res> {
  factory $LoadedCopyWith(Loaded value, $Res Function(Loaded) _then) = _$LoadedCopyWithImpl;
@override @useResult
$Res call({
 ClaudeTabState state, IList<Item> items, int sequence, bool earlier
});




}
/// @nodoc
class _$LoadedCopyWithImpl<$Res>
    implements $LoadedCopyWith<$Res> {
  _$LoadedCopyWithImpl(this._self, this._then);

  final Loaded _self;
  final $Res Function(Loaded) _then;

/// Create a copy of Transcript
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? state = null,Object? items = null,Object? sequence = null,Object? earlier = null,}) {
  return _then(Loaded(
state: null == state ? _self.state : state // ignore: cast_nullable_to_non_nullable
as ClaudeTabState,items: null == items ? _self.items : items // ignore: cast_nullable_to_non_nullable
as IList<Item>,sequence: null == sequence ? _self.sequence : sequence // ignore: cast_nullable_to_non_nullable
as int,earlier: null == earlier ? _self.earlier : earlier // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
