import 'package:flutter/material.dart';

import '../models.dart';
import '../store.dart';
import '../widgets/bidi.dart';

/// Créer ou modifier une recette. Renvoie l'identifiant de la recette enregistrée.
class RecipeEditScreen extends StatefulWidget {
  const RecipeEditScreen(
      {super.key, required this.store, this.recipe, this.initialName = ''});

  final MealStore store;
  final Recipe? recipe;
  final String initialName;

  @override
  State<RecipeEditScreen> createState() => _RecipeEditScreenState();
}

class _Row {
  _Row({String name = '', String qty = ''})
      : name = TextEditingController(text: name),
        qty = TextEditingController(text: qty);

  final TextEditingController name;
  final TextEditingController qty;
  final FocusNode focus = FocusNode();

  void dispose() {
    name.dispose();
    qty.dispose();
    focus.dispose();
  }
}

class _RecipeEditScreenState extends State<RecipeEditScreen> {
  late final TextEditingController _name;
  late final TextEditingController _steps;
  final List<_Row> _rows = [];

  @override
  void initState() {
    super.initState();
    final r = widget.recipe;
    _name = TextEditingController(text: r?.name ?? widget.initialName);
    _steps = TextEditingController(text: r?.steps ?? '');
    for (final i in r?.ingredients ?? const <Ingredient>[]) {
      _rows.add(_Row(name: i.name, qty: i.qty));
    }
    if (_rows.isEmpty) _rows.add(_Row());
  }

  @override
  void dispose() {
    _name.dispose();
    _steps.dispose();
    for (final row in _rows) {
      row.dispose();
    }
    super.dispose();
  }

  void _addRow() {
    final row = _Row();
    setState(() => _rows.add(row));
    WidgetsBinding.instance.addPostFrameCallback((_) => row.focus.requestFocus());
  }

  void _removeRow(_Row row) {
    setState(() => _rows.remove(row));
    row.dispose();
  }

  void _save() {
    final name = _name.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Donne un nom à la recette')));
      return;
    }
    final ingredients = [
      for (final row in _rows)
        if (row.name.text.trim().isNotEmpty)
          Ingredient(name: row.name.text.trim(), qty: row.qty.text.trim()),
    ];
    final store = widget.store;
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
          Text('Ingrédients', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          for (var i = 0; i < _rows.length; i++)
            Padding(
              key: ObjectKey(_rows[i]),
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: TextField(
                      key: ValueKey('ingredient-$i'),
                      controller: _rows[i].name,
                      focusNode: _rows[i].focus,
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
                      key: ValueKey('quantite-$i'),
                      controller: _rows[i].qty,
                      maxLength: 30,
                      textInputAction: TextInputAction.next,
                      onSubmitted: (_) {
                        if (i == _rows.length - 1) _addRow();
                      },
                      decoration: const InputDecoration(
                        hintText: 'Quantité',
                        isDense: true,
                        counterText: '',
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Supprimer cet ingrédient',
                    icon: const Icon(Icons.close),
                    onPressed: () => _removeRow(_rows[i]),
                  ),
                ],
              ),
            ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              key: const ValueKey('ajouter-ingredient'),
              onPressed: _addRow,
              icon: const Icon(Icons.add),
              label: const Text('Ajouter un ingrédient'),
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
