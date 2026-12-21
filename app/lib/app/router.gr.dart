// dart format width=80
// GENERATED CODE - DO NOT MODIFY BY HAND

// **************************************************************************
// AutoRouterGenerator
// **************************************************************************

// ignore_for_file: type=lint
// coverage:ignore-file

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'package:auto_route/auto_route.dart' as _i6;
import 'package:desk/phone/widget/phone_home_screen.dart' as _i1;
import 'package:desk/phone/widget/phone_machines_screen.dart' as _i2;
import 'package:desk/phone/widget/phone_tab_screen.dart' as _i3;
import 'package:desk/workspace/widget/sign_in_screen.dart' as _i4;
import 'package:desk/workspace/widget/window_screen.dart' as _i5;
import 'package:material_ui/material_ui.dart' as _i7;

/// generated route for
/// [_i1.PhoneHomeScreen]
class PhoneHomeRoute extends _i6.PageRouteInfo<void> {
  const PhoneHomeRoute({List<_i6.PageRouteInfo>? children})
    : super(PhoneHomeRoute.name, initialChildren: children);

  static const String name = 'PhoneHomeRoute';

  static _i6.PageInfo page = _i6.PageInfo(
    name,
    builder: (data) {
      return const _i1.PhoneHomeScreen();
    },
  );
}

/// generated route for
/// [_i2.PhoneMachinesScreen]
class PhoneMachinesRoute extends _i6.PageRouteInfo<void> {
  const PhoneMachinesRoute({List<_i6.PageRouteInfo>? children})
    : super(PhoneMachinesRoute.name, initialChildren: children);

  static const String name = 'PhoneMachinesRoute';

  static _i6.PageInfo page = _i6.PageInfo(
    name,
    builder: (data) {
      return const _i2.PhoneMachinesScreen();
    },
  );
}

/// generated route for
/// [_i3.PhoneTabScreen]
class PhoneTabRoute extends _i6.PageRouteInfo<PhoneTabRouteArgs> {
  PhoneTabRoute({
    required String machine,
    required String tab,
    _i7.Key? key,
    List<_i6.PageRouteInfo>? children,
  }) : super(
         PhoneTabRoute.name,
         args: PhoneTabRouteArgs(machine: machine, tab: tab, key: key),
         initialChildren: children,
       );

  static const String name = 'PhoneTabRoute';

  static _i6.PageInfo page = _i6.PageInfo(
    name,
    builder: (data) {
      final args = data.argsAs<PhoneTabRouteArgs>();
      return _i3.PhoneTabScreen(
        machine: args.machine,
        tab: args.tab,
        key: args.key,
      );
    },
  );
}

class PhoneTabRouteArgs {
  const PhoneTabRouteArgs({required this.machine, required this.tab, this.key});

  final String machine;

  final String tab;

  final _i7.Key? key;

  @override
  String toString() {
    return 'PhoneTabRouteArgs{machine: $machine, tab: $tab, key: $key}';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! PhoneTabRouteArgs) return false;
    return machine == other.machine && tab == other.tab && key == other.key;
  }

  @override
  int get hashCode => machine.hashCode ^ tab.hashCode ^ key.hashCode;
}

/// generated route for
/// [_i4.SignInScreen]
class SignInRoute extends _i6.PageRouteInfo<void> {
  const SignInRoute({List<_i6.PageRouteInfo>? children})
    : super(SignInRoute.name, initialChildren: children);

  static const String name = 'SignInRoute';

  static _i6.PageInfo page = _i6.PageInfo(
    name,
    builder: (data) {
      return const _i4.SignInScreen();
    },
  );
}

/// generated route for
/// [_i5.WindowScreen]
class WindowRoute extends _i6.PageRouteInfo<void> {
  const WindowRoute({List<_i6.PageRouteInfo>? children})
    : super(WindowRoute.name, initialChildren: children);

  static const String name = 'WindowRoute';

  static _i6.PageInfo page = _i6.PageInfo(
    name,
    builder: (data) {
      return const _i5.WindowScreen();
    },
  );
}
