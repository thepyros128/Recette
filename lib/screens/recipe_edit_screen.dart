import 'package:flutter/material.dart';

import '../models.dart';
import '../store.dart';
import '../widgets/bidi.dart';

/// Créer ou modifier une recette. Renvoie l'identifiant de la recette enregistrée.
///
/// Les ingrédients se saisissent dans une ligne de saisie avec ✓ (valider)
/// et ✕ (annuler) ; les ingrédients validés s'affichent en liste au-dessus.
class RecipeEditScreen extends StatefulWidget {
  const RecipeEditScreen(
      {super.key, required this.store, this.recipe, this.initialName = ''});

  final MealStore store;
  final Recipe? recipe;
  final String initialName;

  @override
  State<RecipeEditScreen> createState() => _RecipeEditScreenState();
}

class _RecipeEditScreenState extends State<RecipeEditScreen> {
  late final TextEditingController _name;
  late final TextEditingController _steps;
  final _ingName = TextEditingController();
  final _ingQty = TextEditingController();
  final _ingFocus = FocusNode();
  late final List<Ingredient> _ingredients;

  /// Index de l'ingrédient en cours de modification (null = nouvel ingrédient).
  int? _editing;

  @override
  void initState() {
    super.initState();
    final r = widget.recipe;
    _name = TextEditingController(text: r?.name ?? widget.initialName);
    _steps = TextEditingController(text: r?.steps ?? '');
    _ingredients = [
      for (final i in r?.ingredients ?? const <Ingredient>[])
        Ingredient(name: i.name, qty: i.qty),
    ];
    _ingName.addListener(() => setState(() {}));
    _ingQty.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _name.dispose();
    _steps.dispose();
    _ingName.dispose();
    _ingQty.dispose();
    _ingFocus.dispose();
    super.dispose();
  }

  bool get _inputEmpty =>
      _ingName.text.trim().isEmpty && _ingQty.text.trim().isEmpty;

  /// ✓ : ajoute (ou met à jour) l'ingrédient saisi et prépare le suivant.
  void _accept() {
    final name = _ingName.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Écris le nom de l\'ingrédient')));
      _ingFocus.requestFocus();
      return;
    }
    final ing = Ingredient(name: name, qty: _ingQty.text.trim());
    setState(() {
      if (_editing case final i?) {
        _ingredients[i] = ing;
      } else {
        _ingredients.add(ing);
      }
      _editing = null;
    });
    _ingName.clear();
    _ingQty.clear();
    _ingFocus.requestFocus();
  }

  /// ✕ : annule la saisie (ou la modification en cours).
  void _cancel() {
    setState(() => _editing = null);
    _ingName.clear();
    _ingQty.clear();
    FocusScope.of(context).unfocus();
  }

  void _edit(int i) {
    setState(() => _editing = i);
    _ingName.text = _ingredients[i].name;
    _ingQty.text = _ingredients[i].qty;
    _ingFocus.requestFocus();
  }

  void _remove(int i) {
    setState(() {
      _ingredients.removeAt(i);
      if (_editing == i) {
        _editing = null;
        _ingName.clear();
        _ingQty.clear();
      } else if (_editing != null && _editing! > i) {
        _editing = _editing! - 1;
      }
    });
  }

  void _save() {
    final name = _name.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Donne un nom à la recette')));
      return;
    }
    // Un ingrédient écrit mais pas encore validé n'est pas perdu.
    if (_ingName.text.trim().isNotEmpty) _accept();
    final store = widget.store;
    final ingredients = List<Ingredient>.from(_ingredients);
    final String id;
    if (widget.recipe case final r?) {
      store.updateRecipe(r, name, ingredients, _steps.text.trim());
      id = r.id;
    } else {
      id = store.addRecipe(name, ingredients, _steps.text.trim()).id;
    }
    Navigator.pop(context, id);
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.recipe != null;
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(editing ? 'Modifier la recette' : 'Nouvelle recette'),
        actions: [
          TextButton.icon(
            key: const ValueKey('enregistrer'),
            onPressed: _save,
            icon: const Icon(Icons.check),
            label: const Text('Enregistrer'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          AutoDirTextField(
            key: const ValueKey('nom-recette'),
            controller: _name,
            autofocus: !editing && widget.initialName.isEmpty,
            maxLength: 80,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              labelText: 'Nom du plat',
              hintText: 'ex. Pâtes bolognaise',
              border: OutlineInputBorder(),
              counterText: '',
            ),
          ),
          const SizedBox(height: 20),
          Text('Ingrédients', style: text.titleMedium),
          const SizedBox(height: 4),
          if (_ingredients.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Text('Aucun ingrédient pour l\'instant.',
                  style: TextStyle(color: scheme.onSurfaceVariant)),
            ),
          for (var i = 0; i < _ingredients.length; i++)
            ListTile(
              key: ValueKey('ingredient-ligne-$i'),
              dense: true,
              contentPadding: EdgeInsets.zero,
              selected: _editing == i,
              leading: Icon(Icons.circle, size: 8, color: scheme.primary),
              minLeadingWidth: 12,
              title: AutoDirText(_ingredients[i].name, style: text.bodyLarge),
              subtitle: _ingredients[i].qty.isEmpty
                  ? null
                  : Text(_ingredients[i].qty),
              onTap: () => _edit(i),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: 'Modifier',
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () => _edit(i),
                  ),
                  IconButton(
                    tooltip: 'Supprimer',
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => _remove(i),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 8),
          // Ligne de saisie : nom + quantité, ✓ valider, ✕ annuler.
          Container(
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
                        ? 'Ajouter un ingrédient'
                        : 'Modifier l\'ingrédient',
                    style: text.labelLarge?.copyWith(color: scheme.primary),
                  ),
                ),
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: TextField(
                        key: const ValueKey('ingredient-nom'),
                        controller: _ingName,
                        focusNode: _ingFocus,
                        maxLength: 60,
                        textCapitalization: TextCapitalization.sentences,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          hintText: 'Ingrédient',
                          isDense: true,
                          counterText: '',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 2,
                      child: TextField(
                        key: const ValueKey('ingredient-quantite'),
                        controller: _ingQty,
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
                      key: const ValueKey('ingredient-valider'),
                      tooltip: 'Valider l\'ingrédient',
                      color: Colors.green,
                      icon: const Icon(Icons.check_circle),
                      onPressed: _accept,
                    ),
                    IconButton(
                      key: const ValueKey('ingredient-annuler'),
                      tooltip: 'Annuler',
                      color: scheme.error,
                      icon: const Icon(Icons.cancel),
                      onPressed:
                          _inputEmpty && _editing == null ? null : _cancel,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _steps,
            minLines: 4,
            maxLines: null,
            maxLength: 4000,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Préparation (facultatif)',
              hintText: 'Les étapes de la recette…',
              alignLabelWithHint: true,
              border: OutlineInputBorder(),
            ),
          ),
        ],
      ),
    );
  }
}
