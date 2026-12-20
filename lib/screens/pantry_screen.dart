import 'package:flutter/material.dart';

import '../models.dart';
import '../store.dart';
import '../widgets/bidi.dart';

/// Onglet « Ingrédients » : ce qu'on a déjà à la maison.
/// Ce qui suffit pour les recettes est coché tout seul dans les courses.
class PantryScreen extends StatefulWidget {
  const PantryScreen({super.key, required this.store});

  final MealStore store;

  @override
  State<PantryScreen> createState() => _PantryScreenState();
}

class _PantryScreenState extends State<PantryScreen> {
  final _name = TextEditingController();
  final _qty = TextEditingController();
  final _nameFocus = FocusNode();

  /// Ingrédient en cours de modification (null = nouvel ingrédient).
  Ingredient? _editing;

  @override
  void dispose() {
    _name.dispose();
    _qty.dispose();
    _nameFocus.dispose();
    super.dispose();
  }

  void _accept() {
    final name = _name.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Écris le nom de l\'ingrédient')));
      _nameFocus.requestFocus();
      return;
    }
    widget.store.setPantry(Ingredient(name: name, qty: _qty.text.trim()),
        replacing: _editing);
    setState(() => _editing = null);
    _name.clear();
    _qty.clear();
    _nameFocus.requestFocus();
  }

  void _cancel() {
    setState(() => _editing = null);
    _name.clear();
    _qty.clear();
    FocusScope.of(context).unfocus();
  }

  void _edit(Ingredient i) {
    setState(() => _editing = i);
    _name.text = i.name;
    _qty.text = i.qty;
    _nameFocus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => Column(
        children: [
          Container(
            margin: const EdgeInsets.fromLTRB(12, 10, 12, 4),
            padding: const EdgeInsets.fromLTRB(12, 4, 4, 8),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    _editing == null
                        ? 'J\'ai à la maison…'
                        : 'Modifier l\'ingrédient',
                    style: text.labelLarge?.copyWith(color: scheme.primary),
                  ),
                ),
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: RawAutocomplete<String>(
                        textEditingController: _name,
                        focusNode: _nameFocus,
                        optionsBuilder: (value) {
                          final q = normalize(value.text);
                          if (q.isEmpty) return const <String>[];
                          return store.knownIngredientNames
                              .where((n) => normalize(n).contains(q) && normalize(n) != q)
                              .take(6);
                        },
                        fieldViewBuilder: (context, controller, focus, onSubmit) =>
                            TextField(
                          key: const ValueKey('maison-nom'),
                          controller: controller,
                          focusNode: focus,
                          maxLength: 60,
                          textCapitalization: TextCapitalization.sentences,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            hintText: 'Ingrédient',
                            isDense: true,
                            counterText: '',
                          ),
                        ),
                        optionsViewBuilder: (context, onSelected, options) => Align(
                          alignment: AlignmentDirectional.topStart,
                          child: Material(
                            elevation: 4,
                            borderRadius: BorderRadius.circular(8),
                            child: ConstrainedBox(
                              constraints:
                                  const BoxConstraints(maxHeight: 240, maxWidth: 260),
                              child: ListView(
                                padding: EdgeInsets.zero,
                                shrinkWrap: true,
                                children: [
                                  for (final o in options)
                                    ListTile(
                                      dense: true,
                                      title: AutoDirText(o),
                                      onTap: () => onSelected(o),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 2,
                      child: TextField(
                        key: const ValueKey('maison-quantite'),
                        controller: _qty,
                        maxLength: 30,
                        textInputAction: TextInputAction.done,
                        onSubmitted: (_) => _accept(),
                        decoration: const InputDecoration(
                          hintText: 'Quantité',
                          isDense: true,
                          counterText: '',
                        ),
                      ),
                    ),
                    IconButton(
                      key: const ValueKey('maison-valider'),
                      tooltip: 'Valider',
                      color: Colors.green,
                      icon: const Icon(Icons.check_circle),
                      onPressed: _accept,
                    ),
                    IconButton(
                      key: const ValueKey('maison-annuler'),
                      tooltip: 'Annuler',
                      color: scheme.error,
                      icon: const Icon(Icons.cancel),
                      onPressed: _cancel,
                    ),
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 2, 16, 4),
            child: Text(
              'Sans quantité = j\'en ai assez. Ce qui suffit pour tes recettes '
              'est coché tout seul dans les courses.',
              style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13),
            ),
          ),
          Expanded(
            child: store.pantry.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(32),
                      child: Text(
                        'Rien pour l\'instant.\nAjoute ce que tu as déjà chez toi.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.only(bottom: 24),
                    itemCount: store.pantry.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, i) {
                      final ing = store.pantry[i];
                      return ListTile(
                        key: ValueKey('maison-${normalize(ing.name)}'),
                        selected: identical(_editing, ing),
                        leading: Icon(Icons.home_outlined, color: scheme.primary),
                        title: AutoDirText(ing.name),
                        subtitle: Text(ing.qty.isEmpty ? 'en stock' : ing.qty),
                        onTap: () => _edit(ing),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'Modifier',
                              icon: const Icon(Icons.edit_outlined),
                              onPressed: () => _edit(ing),
                            ),
                            IconButton(
                              tooltip: 'Supprimer',
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () {
                                if (identical(_editing, ing)) _cancel();
                                store.removePantry(ing);
                              },
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
