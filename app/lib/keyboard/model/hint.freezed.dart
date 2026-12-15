// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'hint.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$Hint {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is Hint);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'Hint()';
}


}

/// @nodoc
class $HintCopyWith<$Res>  {
$HintCopyWith(Hint _, $Res Function(Hint) __);
}


/// Adds pattern-matching-related methods to [Hint].
extension HintPatterns on Hint {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( CommandHint value)?  command,TResult Function( KeyHint value)?  key,required TResult orElse(),}){
final _that = this;
switch (_that) {
case CommandHint() when command != null:
return command(_that);case KeyHint() when key != null:
return key(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( CommandHint value)  command,required TResult Function( KeyHint value)  key,}){
final _that = this;
switch (_that) {
case CommandHint():
return command(_that);case KeyHint():
return key(_that);}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( CommandHint value)?  command,TResult? Function( KeyHint value)?  key,}){
final _that = this;
switch (_that) {
case CommandHint() when command != null:
return command(_that);case KeyHint() when key != null:
return key(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function( Command command)?  command,TResult Function( String label,  String keys)?  key,required TResult orElse(),}) {final _that = this;
switch (_that) {
case CommandHint() when command != null:
return command(_that.command);case KeyHint() when key != null:
return key(_that.label,_that.keys);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function( Command command)  command,required TResult Function( String label,  String keys)  key,}) {final _that = this;
switch (_that) {
case CommandHint():
return command(_that.command);case KeyHint():
return key(_that.label,_that.keys);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function( Command command)?  command,TResult? Function( String label,  String keys)?  key,}) {final _that = this;
switch (_that) {
case CommandHint() when command != null:
return command(_that.command);case KeyHint() when key != null:
return key(_that.label,_that.keys);case _:
  return null;

}
}

}

/// @nodoc


class CommandHint extends Hint {
  const CommandHint(this.command): super._();
  

 final  Command command;

/// Create a copy of Hint
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CommandHintCopyWith<CommandHint> get copyWith => _$CommandHintCopyWithImpl<CommandHint>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is CommandHint&&(identical(other.command, command) || other.command == command));
}


@override
int get hashCode {
    return Object.hash(runtimeType,command);
}

@override
String toString() {
    return 'Hint.command(command: $command)';
}


}

/// @nodoc
abstract mixin class $CommandHintCopyWith<$Res> implements $HintCopyWith<$Res> {
  factory $CommandHintCopyWith(CommandHint value, $Res Function(CommandHint) _then) = _$CommandHintCopyWithImpl;
@useResult
$Res call({
 Command command
});




}
/// @nodoc
class _$CommandHintCopyWithImpl<$Res>
    implements $CommandHintCopyWith<$Res> {
  _$CommandHintCopyWithImpl(this._self, this._then);

  final CommandHint _self;
  final $Res Function(CommandHint) _then;

/// Create a copy of Hint
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? command = null,}) {
  return _then(CommandHint(
null == command ? _self.command : command // ignore: cast_nullable_to_non_nullable
as Command,
  ));
}


}

/// @nodoc


class KeyHint extends Hint {
  const KeyHint(this.label, this.keys): super._();
  

 final  String label;
 final  String keys;

/// Create a copy of Hint
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$KeyHintCopyWith<KeyHint> get copyWith => _$KeyHintCopyWithImpl<KeyHint>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is KeyHint&&(identical(other.label, label) || other.label == label)&&(identical(other.keys, keys) || other.keys == keys));
}


@override
int get hashCode {
    return Object.hash(runtimeType,label,keys);
}

@override
String toString() {
    return 'Hint.key(label: $label, keys: $keys)';
}


}

/// @nodoc
abstract mixin class $KeyHintCopyWith<$Res> implements $HintCopyWith<$Res> {
  factory $KeyHintCopyWith(KeyHint value, $Res Function(KeyHint) _then) = _$KeyHintCopyWithImpl;
@useResult
$Res call({
 String label, String keys
});




}
/// @nodoc
class _$KeyHintCopyWithImpl<$Res>
    implements $KeyHintCopyWith<$Res> {
  _$KeyHintCopyWithImpl(this._self, this._then);

  final KeyHint _self;
  final $Res Function(KeyHint) _then;

/// Create a copy of Hint
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? label = null,Object? keys = null,}) {
  return _then(KeyHint(
null == label ? _self.label : label // ignore: cast_nullable_to_non_nullable
as String,null == keys ? _self.keys : keys // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
