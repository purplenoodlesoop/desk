import "package:caffeine/caffeine.dart";
import "package:collection/collection.dart";
import "package:desk/keyboard/model/command.dart";
import "package:desk/machine/model/machine.dart";
import "package:desk/machine/model/remote_tab.dart";
import "package:desk/machine/store/machines.dart";
import "package:desk/workspace/model/shown.dart";
import "package:desk/workspace/store/workspace.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart";

/// Puts the machines and the active one where every widget below finds
/// them, with the app's own scope: this Mac's, which also holds what is the
/// app's rather than one machine's, the window among it. The active machine
/// is the one whose tab the window focuses.
class Machines extends StatelessWidget {
  const Machines({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => MachineSet(
    app: Caffeine.of(context),
    machines: context.state(machines),
    active:
        remoteTabOf(context.state(workspace).focusedTab)?.machine ??
        Machine.thisMac,
    child: child,
  );
}

class MachineSet extends InheritedWidget {
  const MachineSet({
    required this.app,
    required this.machines,
    required this.active,
    required super.child,
    super.key,
  });

  final Scope app;
  final IList<Machine> machines;
  final String active;

  bool get several => machines.length > 1;

  Machine get activeMachine => machines.firstWhere(
    (machine) => machine.name == active,
    orElse: () => machines.first,
  );

  Scope scopeOf(Machine machine) => switch (machine) {
    Local() => app,
    Remote(:final scope) => scope,
  };

  Machine? named(String name) =>
      machines.firstWhereOrNull((machine) => machine.name == name);

  /// Where a command acts: a move across the window, kept by this Mac, acts
  /// there; everything else on the active machine.
  Scope scopeFor(Command? command) =>
      command?.onWindow ?? false ? app : scopeOf(activeMachine);

  static MachineSet? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<MachineSet>();

  static MachineSet? read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<MachineSet>();

  @override
  bool updateShouldNotify(MachineSet oldWidget) =>
      app != oldWidget.app ||
      machines != oldWidget.machines ||
      active != oldWidget.active;
}

/// [child] acting on [machine]: in a view of that machine's scope, keyed by
/// its name so no subscription made in one machine is carried to another.
class OnMachine extends StatelessWidget {
  const OnMachine({required this.machine, required this.child, super.key});

  final Machine machine;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final set = MachineSet.of(context);
    // This Mac alone needs no view of its own: its scope is the app's. A
    // remote machine always gets one, even when it is the only machine, as
    // on the phone.
    if (set == null || (!set.several && machine is Local)) {
      return child;
    }
    final scope = set.scopeOf(machine);
    return Caffeine(
      key: ValueKey(machine.name),
      scopeFactory: (_) => scope.fork(),
      child: child,
    );
  }
}

/// [child] acting on the active machine.
class OnActive extends StatelessWidget {
  const OnActive({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final set = MachineSet.of(context);
    return set == null
        ? child
        : OnMachine(machine: set.activeMachine, child: child);
  }
}

/// [child] once for every machine, each in its own scope, stacked: for
/// what a machine opens over the window, such as its folder sheet.
class OnEach extends StatelessWidget {
  const OnEach({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final set = MachineSet.of(context);
    if (set == null || !set.several) {
      return child;
    }
    return Stack(
      children: [
        for (final machine in set.machines)
          OnMachine(machine: machine, child: child),
      ],
    );
  }
}

extension FireOnActive on BuildContext {
  /// Fires [event] in this Mac's scope, where the window is, from a widget of
  /// any machine.
  Future<void> fireOnWindow<T>(Event<T> event, T value) =>
      (MachineSet.read(this)?.app ?? Caffeine.of(this))
          .fire(event, value)
          .settled;

  /// Fires where [command] acts (see [MachineSet.scopeFor]), from a widget
  /// that sits above every machine's scope, as the shortcuts do.
  Future<void> fireOnActive<T>(Event<T> event, T value, {Command? command}) =>
      (MachineSet.read(this)?.scopeFor(command) ?? Caffeine.of(this))
          .fire(event, value)
          .settled;
}
