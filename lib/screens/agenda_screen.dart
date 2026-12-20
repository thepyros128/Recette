import 'package:flutter/material.dart';

import '../dates.dart';
import '../models.dart';
import '../store.dart';
import '../widgets/bidi.dart';
import '../widgets/week_bar.dart';
import 'recipe_detail_screen.dart';
import 'recipe_edit_screen.dart';

class AgendaScreen extends StatelessWidget {
  const AgendaScreen({super.key, required this.store});

  final MealStore store;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final days = weekDays(store.weekStart);
        return Column(
          children: [
            WeekBar(store: store),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(8, 8, 8, 24),
                children: [for (final d in days) _DayCard(store: store, day: d)],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _DayCard extends StatelessWidget {
  const _DayCard({required this.store, required this.day});

  final MealStore store;
  final DateTime day;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isToday = dayKey(day) == dayKey(DateTime.now());
    return Card(
      key: ValueKey('jour-${dayKey(day)}'),
      color: isToday ? scheme.primaryContainer : null,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 4, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isToday ? '${dayTitle(day)} · aujourd\'hui' : dayTitle(day),
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            for (final slot in Slot.values) _SlotRow(store: store, day: day, slot: slot),
          ],
        ),
      ),
    );
  }
}

class _SlotRow extends StatelessWidget {
  const _SlotRow({required this.store, required this.day, required this.slot});

  final MealStore store;
  final DateTime day;
  final Slot slot;

  Future<void> _add(BuildContext context) async {
    final recipe = await pickRecipe(context, store,
        title: '${slot.label} · ${dayTitle(day)}');
    if (recipe != null) store.addMeal(day, slot, recipe);
  }

  @override
  Widget build(BuildContext context) {
    final meals = store.mealsFor(day, slot);
    final scheme = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox(
          width: 52,
          child: Text(slot.label,
              style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13)),
        ),
        Expanded(
          child: Wrap(
            spacing: 6,
            runSpacing: 0,
            children: [
              for (final r in meals)
                InputChip(
                  label: AutoDirText(r.name),
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                        builder: (_) => RecipeDetailScreen(store: store, recipe: r)),
                  ),
                  onDeleted: () => store.removeMeal(day, slot, r),
                  deleteButtonTooltipMessage: 'Retirer du ${slot.label.toLowerCase()}',
                  visualDensity: VisualDensity.compact,
                ),
            ],
          ),
        ),
        IconButton(
          key: ValueKey('ajouter-${dayKey(day)}-${slot.name}'),
          tooltip: 'Ajouter un repas (${slot.label.toLowerCase()})',
          icon: const Icon(Icons.add_circle_outline),
          onPressed: () => _add(context),
        ),
      ],
    );
  }
}

/// Choisir une recette (ou en créer une nouvelle) dans une feuille du bas.
Future<Recipe?> pickRecipe(BuildContext context, MealStore store,
    {required String title}) {
  return showModalBottomSheet<Recipe>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => _RecipePicker(store: store, title: title),
  );
}

class _RecipePicker extends StatefulWidget {
  const _RecipePicker({required this.store, required this.title});

  final MealStore store;
  final String title;

  @override
  State<_RecipePicker> createState() => _RecipePickerState();
}

class _RecipePickerState extends State<_RecipePicker> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    final navigator = Navigator.of(context);
    final id = await navigator.push<String>(MaterialPageRoute(
      builder: (_) => RecipeEditScreen(
          store: widget.store, initialName: _search.text.trim()),
    ));
    if (id == null) return;
    navigator.pop(widget.store.recipeById(id));
  }

  @override
  Widget build(BuildContext context) {
    final q = normalize(_search.text);
    final list = widget.store.sortedRecipes
        .where((r) => q.isEmpty || normalize(r.name).contains(q))
        .toList();
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.7,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(widget.title, style: Theme.of(context).textTheme.titleMedium),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: AutoDirTextField(
                controller: _search,
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: 'Chercher une recette',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
                onSubmitted: (_) {},
              ),
            ),
            ListTile(
              leading: const Icon(Icons.add),
              title: Text(_search.text.trim().isEmpty
                  ? 'Nouvelle recette'
                  : 'Nouvelle recette « ${_search.text.trim()} »'),
              onTap: _create,
            ),
            const Divider(height: 1),
            Expanded(
              child: list.isEmpty
                  ? const Center(child: Text('Aucune recette trouvée'))
                  : ListView.builder(
                      itemCount: list.length,
                      itemBuilder: (_, i) => ListTile(
                        leading: const Icon(Icons.restaurant),
                        title: AutoDirText(list[i].name),
                        subtitle: Text(ingredientCount(list[i])),
                        onTap: () => Navigator.pop(context, list[i]),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _search.addListener(() => setState(() {}));
  }
}

String ingredientCount(Recipe r) {
  final n = r.ingredients.length;
  return n == 0 ? 'Aucun ingrédient' : n == 1 ? '1 ingrédient' : '$n ingrédients';
}
