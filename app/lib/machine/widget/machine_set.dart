import "package:caffeine/caffeine.dart";
import "package:desk/keyboard/model/command.dart";
import "package:desk/machine/model/machine.dart";
import "package:desk/machine/store/machines.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart";

/// Puts the machines and the active one where every widget below finds
/// them, with the app's own scope: this Mac's, which also holds what is the
/// app's rather than one machine's.
class Machines extends StatelessWidget {
  const Machines({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => MachineSet(
    app: Caffeine.of(context),
    machines: context.state(machines),
    active: context.state(activeMachine),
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

  /// Where a command acts: the sidebar is the window's, kept by this Mac;
  /// everything else acts on the active machine.
  Scope scopeFor(Command? command) =>
      command == Command.sidebar ? app : scopeOf(activeMachine);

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
    if (set == null || !set.several) {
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

extension FireOnActive on BuildContext {
  /// Fires where [command] acts (see [MachineSet.scopeFor]), from a widget
  /// that sits above every machine's scope, as the shortcuts do.
  Future<void> fireOnActive<T>(Event<T> event, T value, {Command? command}) =>
      (MachineSet.read(this)?.scopeFor(command) ?? Caffeine.of(this)).fire(
        event,
        value,
      );
}
