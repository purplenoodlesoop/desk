// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'aim.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$Aim {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is Aim);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'Aim()';
}


}

/// @nodoc
class $AimCopyWith<$Res>  {
$AimCopyWith(Aim _, $Res Function(Aim) __);
}


/// Adds pattern-matching-related methods to [Aim].
extension AimPatterns on Aim {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( AtFocus value)?  focused,TResult Function( AtTab value)?  tab,TResult Function( AtCard value)?  card,TResult Function( AtProject value)?  project,required TResult orElse(),}){
final _that = this;
switch (_that) {
case AtFocus() when focused != null:
return focused(_that);case AtTab() when tab != null:
return tab(_that);case AtCard() when card != null:
return card(_that);case AtProject() when project != null:
return project(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( AtFocus value)  focused,required TResult Function( AtTab value)  tab,required TResult Function( AtCard value)  card,required TResult Function( AtProject value)  project,}){
final _that = this;
switch (_that) {
case AtFocus():
return focused(_that);case AtTab():
return tab(_that);case AtCard():
return card(_that);case AtProject():
return project(_that);}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( AtFocus value)?  focused,TResult? Function( AtTab value)?  tab,TResult? Function( AtCard value)?  card,TResult? Function( AtProject value)?  project,}){
final _that = this;
switch (_that) {
case AtFocus() when focused != null:
return focused(_that);case AtTab() when tab != null:
return tab(_that);case AtCard() when card != null:
return card(_that);case AtProject() when project != null:
return project(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function()?  focused,TResult Function( String tab)?  tab,TResult Function( String project)?  card,TResult Function( String project)?  project,required TResult orElse(),}) {final _that = this;
switch (_that) {
case AtFocus() when focused != null:
return focused();case AtTab() when tab != null:
return tab(_that.tab);case AtCard() when card != null:
return card(_that.project);case AtProject() when project != null:
return project(_that.project);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function()  focused,required TResult Function( String tab)  tab,required TResult Function( String project)  card,required TResult Function( String project)  project,}) {final _that = this;
switch (_that) {
case AtFocus():
return focused();case AtTab():
return tab(_that.tab);case AtCard():
return card(_that.project);case AtProject():
return project(_that.project);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function()?  focused,TResult? Function( String tab)?  tab,TResult? Function( String project)?  card,TResult? Function( String project)?  project,}) {final _that = this;
switch (_that) {
case AtFocus() when focused != null:
return focused();case AtTab() when tab != null:
return tab(_that.tab);case AtCard() when card != null:
return card(_that.project);case AtProject() when project != null:
return project(_that.project);case _:
  return null;

}
}

}

/// @nodoc


class AtFocus implements Aim {
  const AtFocus();
  






@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is AtFocus);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'Aim.focused()';
}


}




/// @nodoc


class AtTab implements Aim {
  const AtTab(this.tab);
  

 final  String tab;

/// Create a copy of Aim
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AtTabCopyWith<AtTab> get copyWith => _$AtTabCopyWithImpl<AtTab>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is AtTab&&(identical(other.tab, tab) || other.tab == tab));
}


@override
int get hashCode {
    return Object.hash(runtimeType,tab);
}

@override
String toString() {
    return 'Aim.tab(tab: $tab)';
}


}

/// @nodoc
abstract mixin class $AtTabCopyWith<$Res> implements $AimCopyWith<$Res> {
  factory $AtTabCopyWith(AtTab value, $Res Function(AtTab) _then) = _$AtTabCopyWithImpl;
@useResult
$Res call({
 String tab
});




}
/// @nodoc
class _$AtTabCopyWithImpl<$Res>
    implements $AtTabCopyWith<$Res> {
  _$AtTabCopyWithImpl(this._self, this._then);

  final AtTab _self;
  final $Res Function(AtTab) _then;

/// Create a copy of Aim
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? tab = null,}) {
  return _then(AtTab(
null == tab ? _self.tab : tab // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc


class AtCard implements Aim {
  const AtCard(this.project);
  

 final  String project;

/// Create a copy of Aim
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AtCardCopyWith<AtCard> get copyWith => _$AtCardCopyWithImpl<AtCard>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is AtCard&&(identical(other.project, project) || other.project == project));
}


@override
int get hashCode {
    return Object.hash(runtimeType,project);
}

@override
String toString() {
    return 'Aim.card(project: $project)';
}


}

/// @nodoc
abstract mixin class $AtCardCopyWith<$Res> implements $AimCopyWith<$Res> {
  factory $AtCardCopyWith(AtCard value, $Res Function(AtCard) _then) = _$AtCardCopyWithImpl;
@useResult
$Res call({
 String project
});




}
/// @nodoc
class _$AtCardCopyWithImpl<$Res>
    implements $AtCardCopyWith<$Res> {
  _$AtCardCopyWithImpl(this._self, this._then);

  final AtCard _self;
  final $Res Function(AtCard) _then;

/// Create a copy of Aim
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? project = null,}) {
  return _then(AtCard(
null == project ? _self.project : project // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

/// @nodoc


class AtProject implements Aim {
  const AtProject(this.project);
  

 final  String project;

/// Create a copy of Aim
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AtProjectCopyWith<AtProject> get copyWith => _$AtProjectCopyWithImpl<AtProject>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is AtProject&&(identical(other.project, project) || other.project == project));
}


@override
int get hashCode {
    return Object.hash(runtimeType,project);
}

@override
String toString() {
    return 'Aim.project(project: $project)';
}


}

/// @nodoc
abstract mixin class $AtProjectCopyWith<$Res> implements $AimCopyWith<$Res> {
  factory $AtProjectCopyWith(AtProject value, $Res Function(AtProject) _then) = _$AtProjectCopyWithImpl;
@useResult
$Res call({
 String project
});




}
/// @nodoc
class _$AtProjectCopyWithImpl<$Res>
    implements $AtProjectCopyWith<$Res> {
  _$AtProjectCopyWithImpl(this._self, this._then);

  final AtProject _self;
  final $Res Function(AtProject) _then;

/// Create a copy of Aim
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? project = null,}) {
  return _then(AtProject(
null == project ? _self.project : project // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
