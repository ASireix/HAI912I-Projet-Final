import 'package:app/config/card_address_page.dart';
import 'package:app/config/card_address_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

String saisie(WidgetTester tester) =>
    tester.widget<TextField>(find.byType(TextField)).controller!.text;

void main() {
  Future<(MemoryCardAddressStore, List<Uri>)> ouvrir(
    WidgetTester tester, {
    Uri? initiale,
  }) async {
    final store = MemoryCardAddressStore(initiale);
    final enregistrees = <Uri>[];
    await tester.pumpWidget(
      MaterialApp(
        home: CardAddressPage(
          store: store,
          initialAddress: initiale,
          onSaved: enregistrees.add,
        ),
      ),
    );
    return (store, enregistrees);
  }

  testWidgets('affiche l’adresse actuelle', (tester) async {
    await ouvrir(tester, initiale: Uri.parse('http://192.168.1.20'));

    expect(saisie(tester), 'http://192.168.1.20');
  });

  testWidgets('une adresse valide est normalisée et enregistrée', (
    tester,
  ) async {
    final (store, enregistrees) = await ouvrir(tester);

    await tester.enterText(find.byType(TextField), ' localhost:8080 ');
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();

    expect(store.address, Uri.parse('http://localhost:8080'));
    expect(enregistrees, [Uri.parse('http://localhost:8080')]);
    expect(saisie(tester), 'http://localhost:8080');
    expect(
      find.text('Adresse enregistrée : http://localhost:8080'),
      findsOneWidget,
    );
  });

  testWidgets('une adresse invalide affiche la raison sans rien enregistrer', (
    tester,
  ) async {
    final initiale = Uri.parse('http://192.168.1.20');
    final (store, enregistrees) = await ouvrir(tester, initiale: initiale);

    await tester.enterText(find.byType(TextField), '192.168.1.300');
    await tester.tap(find.text('Enregistrer'));
    await tester.pump();

    expect(find.textContaining('invalide'), findsOneWidget);
    expect(store.address, initiale);
    expect(enregistrees, isEmpty);
  });

  testWidgets('la touche Entrée valide aussi la saisie', (tester) async {
    final (store, _) = await ouvrir(tester);

    await tester.enterText(find.byType(TextField), '10.0.2.2:8080');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(store.address, Uri.parse('http://10.0.2.2:8080'));
  });

  testWidgets('l’erreur disparaît après une saisie corrigée', (tester) async {
    await ouvrir(tester);

    await tester.enterText(find.byType(TextField), '');
    await tester.tap(find.text('Enregistrer'));
    await tester.pump();
    expect(find.text('Saisissez l’adresse de la carte.'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '192.168.1.20');
    await tester.tap(find.text('Enregistrer'));
    await tester.pumpAndSettle();
    expect(find.text('Saisissez l’adresse de la carte.'), findsNothing);
  });
}
