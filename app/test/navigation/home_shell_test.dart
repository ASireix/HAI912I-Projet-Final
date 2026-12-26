import 'package:app/navigation/home_shell.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<void> show(WidgetTester tester, double width) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 800);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(const MaterialApp(home: HomeShell()));
}

void main() {
  testWidgets('fenêtre étroite : barre en bas', (tester) async {
    await show(tester, 400);

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
  });

  testWidgets('fenêtre large : menu latéral', (tester) async {
    await show(tester, 900);

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
  });

  testWidgets('ouvre chaque destination', (tester) async {
    await show(tester, 400);

    for (final (label, message) in [
      ('LED', 'Écran de la LED à venir'),
      ('Seuil', 'Écran du seuil à venir'),
      ('Historique', 'Écran de l’historique à venir'),
      ('Mesures', 'Écran des mesures à venir'),
    ]) {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      expect(find.text(message), findsOneWidget);
    }
  });
}
