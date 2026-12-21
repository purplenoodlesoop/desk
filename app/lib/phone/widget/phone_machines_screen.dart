import "dart:async";

import "package:auto_route/auto_route.dart";
import "package:desk/app/glyph.dart";
import "package:desk/app/tone.dart";
import "package:desk/machine/model/address.dart";
import "package:desk/machine/store/machines.dart";
import "package:desk/phone/store/machine_list.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart";

/// The machines the phone connects to, by name and island address, each
/// changed, added or removed here.
@RoutePage()
class PhoneMachinesScreen extends StatefulWidget {
  const PhoneMachinesScreen({super.key});

  @override
  State<PhoneMachinesScreen> createState() => _PhoneMachinesScreenState();
}

typedef _Row = ({TextEditingController name, TextEditingController address});

class _PhoneMachinesScreenState extends State<PhoneMachinesScreen> {
  late final List<_Row> _rows = [
    for (final MapEntry(:key, :value)
        in context.state(machineAddresses, listen: false).entries)
      _row(key, value),
  ];

  static _Row _row(String name, String address) => (
    name: TextEditingController(text: name),
    address: TextEditingController(text: address),
  );

  @override
  void dispose() {
    for (final row in _rows) {
      row.name.dispose();
      row.address.dispose();
    }
    super.dispose();
  }

  IMap<String, String> get _saved => IMap({
    for (final row in _rows)
      if (row.name.text.trim().isNotEmpty &&
          row.address.text.trim().address != null)
        row.name.text.trim(): row.address.text.trim(),
  });

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(6, 6, 12, 2),
          child: Row(
            spacing: 6,
            children: [
              GlyphButton(
                glyph: Glyph.back,
                onTap: () => unawaited(context.router.maybePop()),
              ),
              Expanded(
                child: Text(
                  "Machines",
                  style: TextStyle(fontSize: 17, color: Tone.bright.color),
                ),
              ),
              TextButton(
                onPressed: () {
                  unawaited(context.fire(machinesSaved, _saved));
                  unawaited(context.router.maybePop());
                },
                child: const Text("Save"),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(12),
            children: [
              for (final row in _rows)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    spacing: 8,
                    children: [
                      Expanded(
                        flex: 2,
                        child: TextField(
                          controller: row.name,
                          decoration: const InputDecoration(labelText: "Name"),
                        ),
                      ),
                      Expanded(
                        flex: 3,
                        child: TextField(
                          controller: row.address,
                          keyboardType: TextInputType.url,
                          decoration: const InputDecoration(
                            labelText: "host:port",
                          ),
                        ),
                      ),
                      GlyphButton(
                        glyph: Glyph.close,
                        onTap: () => setState(() => _rows.remove(row)),
                      ),
                    ],
                  ),
                ),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: () => setState(() => _rows.add(_row("", ""))),
                  child: const Text("Add a machine"),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
