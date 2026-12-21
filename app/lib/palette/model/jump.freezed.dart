// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'jump.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$Jump {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is Jump);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'Jump()';
}


}

/// @nodoc
class $JumpCopyWith<$Res>  {
$JumpCopyWith(Jump _, $Res Function(Jump) __);
}


/// Adds pattern-matching-related methods to [Jump].
extension JumpPatterns on Jump {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( ProjectJump value)?  project,TResult Function( TabJump value)?  tab,TResult Function( SessionJump value)?  session,TResult Function( CommandJump value)?  command,TResult Function( HitJump value)?  hit,required TResult orElse(),}){
final _that = this;
switch (_that) {
case ProjectJump() when project != null:
return project(_that);case TabJump() when tab != null:
return tab(_that);case SessionJump() when session != null:
return session(_that);case CommandJump() when command != null:
return command(_that);case HitJump() when hit != null:
return hit(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( ProjectJump value)  project,required TResult Function( TabJump value)  tab,required TResult Function( SessionJump value)  session,required TResult Function( CommandJump value)  command,required TResult Function( HitJump value)  hit,}){
final _that = this;
switch (_that) {
case ProjectJump():
return project(_that);case TabJump():
return tab(_that);case SessionJump():
return session(_that);case CommandJump():
return command(_that);case HitJump():
return hit(_that);}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( ProjectJump value)?  project,TResult? Function( TabJump value)?  tab,TResult? Function( SessionJump value)?  session,TResult? Function( CommandJump value)?  command,TResult? Function( HitJump value)?  hit,}){
final _that = this;
switch (_that) {
case ProjectJump() when project != null:
return project(_that);case TabJump() when tab != null:
return tab(_that);case SessionJump() when session != null:
return session(_that);case CommandJump() when command != null:
return command(_that);case HitJump() when hit != null:
return hit(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function( Project project)?  project,TResult Function( Tab tab,  Project project)?  tab,TResult Function( SessionSummary session,  Project project)?  session,TResult Function( Command command)?  command,TResult Function( SearchHit hit,  Tab tab,  Project project,  String machine)?  hit,required TResult orElse(),}) {final _that = this;
switch (_that) {
case ProjectJump() when project != null:
return project(_that.project);case TabJump() when tab != null:
return tab(_that.tab,_that.project);case SessionJump() when session != null:
return session(_that.session,_that.project);case CommandJump() when command != null:
return command(_that.command);case HitJump() when hit != null:
return hit(_that.hit,_that.tab,_that.project,_that.machine);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function( Project project)  project,required TResult Function( Tab tab,  Project project)  tab,required TResult Function( SessionSummary session,  Project project)  session,required TResult Function( Command command)  command,required TResult Function( SearchHit hit,  Tab tab,  Project project,  String machine)  hit,}) {final _that = this;
switch (_that) {
case ProjectJump():
return project(_that.project);case TabJump():
return tab(_that.tab,_that.project);case SessionJump():
return session(_that.session,_that.project);case CommandJump():
return command(_that.command);case HitJump():
return hit(_that.hit,_that.tab,_that.project,_that.machine);}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function( Project project)?  project,TResult? Function( Tab tab,  Project project)?  tab,TResult? Function( SessionSummary session,  Project project)?  session,TResult? Function( Command command)?  command,TResult? Function( SearchHit hit,  Tab tab,  Project project,  String machine)?  hit,}) {final _that = this;
switch (_that) {
case ProjectJump() when project != null:
return project(_that.project);case TabJump() when tab != null:
return tab(_that.tab,_that.project);case SessionJump() when session != null:
return session(_that.session,_that.project);case CommandJump() when command != null:
return command(_that.command);case HitJump() when hit != null:
return hit(_that.hit,_that.tab,_that.project,_that.machine);case _:
  return null;

}
}

}

/// @nodoc


class ProjectJump extends Jump {
  const ProjectJump(this.project): super._();
  

 final  Project project;

/// Create a copy of Jump
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ProjectJumpCopyWith<ProjectJump> get copyWith => _$ProjectJumpCopyWithImpl<ProjectJump>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is ProjectJump&&(identical(other.project, project) || other.project == project));
}


@override
int get hashCode {
    return Object.hash(runtimeType,project);
}

@override
String toString() {
    return 'Jump.project(project: $project)';
}


}

/// @nodoc
abstract mixin class $ProjectJumpCopyWith<$Res> implements $JumpCopyWith<$Res> {
  factory $ProjectJumpCopyWith(ProjectJump value, $Res Function(ProjectJump) _then) = _$ProjectJumpCopyWithImpl;
@useResult
$Res call({
 Project project
});




}
/// @nodoc
class _$ProjectJumpCopyWithImpl<$Res>
    implements $ProjectJumpCopyWith<$Res> {
  _$ProjectJumpCopyWithImpl(this._self, this._then);

  final ProjectJump _self;
  final $Res Function(ProjectJump) _then;

/// Create a copy of Jump
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? project = null,}) {
  return _then(ProjectJump(
null == project ? _self.project : project // ignore: cast_nullable_to_non_nullable
as Project,
  ));
}


}

/// @nodoc


class TabJump extends Jump {
  const TabJump(this.tab, this.project): super._();
  

 final  Tab tab;
 final  Project project;

/// Create a copy of Jump
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TabJumpCopyWith<TabJump> get copyWith => _$TabJumpCopyWithImpl<TabJump>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is TabJump&&(identical(other.tab, tab) || other.tab == tab)&&(identical(other.project, project) || other.project == project));
}


@override
int get hashCode {
    return Object.hash(runtimeType,tab,project);
}

@override
String toString() {
    return 'Jump.tab(tab: $tab, project: $project)';
}


}

/// @nodoc
abstract mixin class $TabJumpCopyWith<$Res> implements $JumpCopyWith<$Res> {
  factory $TabJumpCopyWith(TabJump value, $Res Function(TabJump) _then) = _$TabJumpCopyWithImpl;
@useResult
$Res call({
 Tab tab, Project project
});




}
/// @nodoc
class _$TabJumpCopyWithImpl<$Res>
    implements $TabJumpCopyWith<$Res> {
  _$TabJumpCopyWithImpl(this._self, this._then);

  final TabJump _self;
  final $Res Function(TabJump) _then;

/// Create a copy of Jump
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? tab = null,Object? project = null,}) {
  return _then(TabJump(
null == tab ? _self.tab : tab // ignore: cast_nullable_to_non_nullable
as Tab,null == project ? _self.project : project // ignore: cast_nullable_to_non_nullable
as Project,
  ));
}


}

/// @nodoc


class SessionJump extends Jump {
  const SessionJump(this.session, this.project): super._();
  

 final  SessionSummary session;
 final  Project project;

/// Create a copy of Jump
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SessionJumpCopyWith<SessionJump> get copyWith => _$SessionJumpCopyWithImpl<SessionJump>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is SessionJump&&(identical(other.session, session) || other.session == session)&&(identical(other.project, project) || other.project == project));
}


@override
int get hashCode {
    return Object.hash(runtimeType,session,project);
}

@override
String toString() {
    return 'Jump.session(session: $session, project: $project)';
}


}

/// @nodoc
abstract mixin class $SessionJumpCopyWith<$Res> implements $JumpCopyWith<$Res> {
  factory $SessionJumpCopyWith(SessionJump value, $Res Function(SessionJump) _then) = _$SessionJumpCopyWithImpl;
@useResult
$Res call({
 SessionSummary session, Project project
});




}
/// @nodoc
class _$SessionJumpCopyWithImpl<$Res>
    implements $SessionJumpCopyWith<$Res> {
  _$SessionJumpCopyWithImpl(this._self, this._then);

  final SessionJump _self;
  final $Res Function(SessionJump) _then;

/// Create a copy of Jump
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? session = null,Object? project = null,}) {
  return _then(SessionJump(
null == session ? _self.session : session // ignore: cast_nullable_to_non_nullable
as SessionSummary,null == project ? _self.project : project // ignore: cast_nullable_to_non_nullable
as Project,
  ));
}


}

/// @nodoc


class CommandJump extends Jump {
  const CommandJump(this.command): super._();
  

 final  Command command;

/// Create a copy of Jump
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$CommandJumpCopyWith<CommandJump> get copyWith => _$CommandJumpCopyWithImpl<CommandJump>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is CommandJump&&(identical(other.command, command) || other.command == command));
}


@override
int get hashCode {
    return Object.hash(runtimeType,command);
}

@override
String toString() {
    return 'Jump.command(command: $command)';
}


}

/// @nodoc
abstract mixin class $CommandJumpCopyWith<$Res> implements $JumpCopyWith<$Res> {
  factory $CommandJumpCopyWith(CommandJump value, $Res Function(CommandJump) _then) = _$CommandJumpCopyWithImpl;
@useResult
$Res call({
 Command command
});




}
/// @nodoc
class _$CommandJumpCopyWithImpl<$Res>
    implements $CommandJumpCopyWith<$Res> {
  _$CommandJumpCopyWithImpl(this._self, this._then);

  final CommandJump _self;
  final $Res Function(CommandJump) _then;

/// Create a copy of Jump
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? command = null,}) {
  return _then(CommandJump(
null == command ? _self.command : command // ignore: cast_nullable_to_non_nullable
as Command,
  ));
}


}

/// @nodoc


class HitJump extends Jump {
  const HitJump(this.hit, this.tab, this.project, {this.machine = ""}): super._();
  

 final  SearchHit hit;
 final  Tab tab;
 final  Project project;
@JsonKey() final  String machine;

/// Create a copy of Jump
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$HitJumpCopyWith<HitJump> get copyWith => _$HitJumpCopyWithImpl<HitJump>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is HitJump&&(identical(other.hit, hit) || other.hit == hit)&&(identical(other.tab, tab) || other.tab == tab)&&(identical(other.project, project) || other.project == project)&&(identical(other.machine, machine) || other.machine == machine));
}


@override
int get hashCode {
    return Object.hash(runtimeType,hit,tab,project,machine);
}

@override
String toString() {
    return 'Jump.hit(hit: $hit, tab: $tab, project: $project, machine: $machine)';
}


}

/// @nodoc
abstract mixin class $HitJumpCopyWith<$Res> implements $JumpCopyWith<$Res> {
  factory $HitJumpCopyWith(HitJump value, $Res Function(HitJump) _then) = _$HitJumpCopyWithImpl;
@useResult
$Res call({
 SearchHit hit, Tab tab, Project project, String machine
});




}
/// @nodoc
class _$HitJumpCopyWithImpl<$Res>
    implements $HitJumpCopyWith<$Res> {
  _$HitJumpCopyWithImpl(this._self, this._then);

  final HitJump _self;
  final $Res Function(HitJump) _then;

/// Create a copy of Jump
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? hit = null,Object? tab = null,Object? project = null,Object? machine = null,}) {
  return _then(HitJump(
null == hit ? _self.hit : hit // ignore: cast_nullable_to_non_nullable
as SearchHit,null == tab ? _self.tab : tab // ignore: cast_nullable_to_non_nullable
as Tab,null == project ? _self.project : project // ignore: cast_nullable_to_non_nullable
as Project,machine: null == machine ? _self.machine : machine // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
