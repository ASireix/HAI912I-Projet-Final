import 'package:material_ui/material_ui.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({
    super.key,
    this.measures = const _Placeholder('Écran des mesures à venir'),
  });

  /// Écran des mesures, branché lors de l'intégration (P4).
  final Widget measures;

  /// Largeur à partir de laquelle le menu passe sur le côté.
  static const wideBreakpoint = 600.0;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  static const _destinations = [
    (icon: Icons.sensors, label: 'Mesures'),
    (icon: Icons.lightbulb, label: 'LED'),
    (icon: Icons.tune, label: 'Seuil'),
    (icon: Icons.show_chart, label: 'Historique'),
  ];

  int _index = 0;

  void _select(int index) => setState(() => _index = index);

  @override
  Widget build(BuildContext context) {
    final page = [
      widget.measures,
      const _Placeholder('Écran de la LED à venir'),
      const _Placeholder('Écran du seuil à venir'),
      const _Placeholder('Écran de l’historique à venir'),
    ][_index];

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= HomeShell.wideBreakpoint) {
          return Scaffold(
            body: Row(
              children: [
                NavigationRail(
                  selectedIndex: _index,
                  onDestinationSelected: _select,
                  labelType: NavigationRailLabelType.all,
                  destinations: [
                    for (final d in _destinations)
                      NavigationRailDestination(
                        icon: Icon(d.icon),
                        label: Text(d.label),
                      ),
                  ],
                ),
                Expanded(child: page),
              ],
            ),
          );
        }
        return Scaffold(
          body: page,
          bottomNavigationBar: NavigationBar(
            selectedIndex: _index,
            onDestinationSelected: _select,
            destinations: [
              for (final d in _destinations)
                NavigationDestination(icon: Icon(d.icon), label: d.label),
            ],
          ),
        );
      },
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder(this.message);

  final String message;

  @override
  Widget build(BuildContext context) => Center(child: Text(message));
}
