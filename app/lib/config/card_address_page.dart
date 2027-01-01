import 'package:material_ui/material_ui.dart';

import 'card_address.dart';
import 'card_address_store.dart';

/// Saisie de l'adresse de la carte.
///
/// L'adresse est vérifiée avant d'être enregistrée. Une saisie invalide
/// affiche la raison sous le champ et ne modifie pas l'adresse conservée.
class CardAddressPage extends StatefulWidget {
  const CardAddressPage({
    super.key,
    required this.store,
    this.initialAddress,
    this.onSaved,
  });

  final CardAddressStore store;

  /// Adresse actuelle, affichée dans le champ.
  final Uri? initialAddress;

  /// Appelé avec l'adresse normalisée une fois enregistrée.
  final ValueChanged<Uri>? onSaved;

  @override
  State<CardAddressPage> createState() => _CardAddressPageState();
}

class _CardAddressPageState extends State<CardAddressPage> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialAddress?.toString() ?? '',
  );
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving) return;
    switch (parseCardAddress(_controller.text)) {
      case InvalidCardAddress(:final message):
        setState(() => _error = message);
      case ValidCardAddress(:final uri):
        setState(() {
          _error = null;
          _saving = true;
        });
        try {
          await widget.store.save(uri);
          if (!mounted) return;
          _controller.text = uri.toString();
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Adresse enregistrée : $uri')));
          widget.onSaved?.call(uri);
        } catch (_) {
          if (!mounted) return;
          setState(() => _error = 'Impossible d’enregistrer l’adresse.');
        } finally {
          if (mounted) setState(() => _saving = false);
        }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Adresse de la carte')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _controller,
            keyboardType: TextInputType.url,
            textInputAction: TextInputAction.done,
            autocorrect: false,
            onSubmitted: (_) => _submit(),
            decoration: InputDecoration(
              labelText: 'Adresse de la carte',
              hintText: 'http://192.168.1.20',
              helperText:
                  'IP affichée sur le moniteur série de la carte. '
                  'Simulateur : http://localhost:8080 '
                  '(émulateur Android : http://10.0.2.2:8080)',
              helperMaxLines: 3,
              errorText: _error,
              errorMaxLines: 3,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _saving ? null : _submit,
            child: const Text('Enregistrer'),
          ),
        ],
      ),
    );
  }
}
