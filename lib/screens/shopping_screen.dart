import 'package:flutter/material.dart';

import '../dates.dart';
import '../models.dart';
import '../store.dart';
import '../widgets/bidi.dart';
import '../widgets/week_bar.dart';

/// Liste de courses : tous les ingrédients des repas prévus dans la semaine,
/// soit tout regroupé, soit par jour et par recette.
class ShoppingScreen extends StatelessWidget {
  const ShoppingScreen({super.key, required this.store});

  final MealStore store;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final start = store.weekStart;
        final items = store.shoppingFor(start);
        final toBuy = items.where((i) => !i.checked).length;
        final scheme = Theme.of(context).colorScheme;
        return Column(
          children: [
            WeekBar(store: store),
            if (items.isEmpty)
              const Expanded(
                child: Center(
                  child: Padding(
                    padding: EdgeInsets.all(32),
                    child: Text(
                      'Aucun ingrédient cette semaine.\n'
                      'Ajoute des repas dans l\'agenda : leurs ingrédients '
                      'apparaîtront ici.',
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              )
            else ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                child: SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment(
                          value: false,
                          icon: Icon(Icons.list),
                          label: Text('Tout')),
                      ButtonSegment(
                          value: true,
                          icon: Icon(Icons.calendar_view_day),
                          label: Text('Par jour')),
                    ],
                    selected: {store.shoppingByDay},
                    onSelectionChanged: (s) => store.setShoppingByDay(s.first),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        toBuy == 0
                            ? 'Tout est prêt 👍'
                            : '$toBuy article${toBuy > 1 ? 's' : ''} à acheter',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    if (toBuy < items.length)
                      TextButton(
                        onPressed: () => store.uncheckAll(start),
                        child: const Text('Tout décocher'),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                child: Text(
                  'Coche ce que tu as déjà à la maison ou ce que tu as acheté.',
                  style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13),
                ),
              ),
              Expanded(
                child: store.shoppingByDay
                    ? _ByDayList(store: store, start: start)
                    : _AllList(store: store, start: start, items: items),
              ),
            ],
          ],
        );
      },
    );
  }
}

TextStyle? _checkedStyle(BuildContext context, bool checked) => checked
    ? TextStyle(
        decoration: TextDecoration.lineThrough,
        color: Theme.of(context).colorScheme.onSurfaceVariant)
    : null;

/// Vue « Tout » : un seul article par ingrédient, quantités additionnées.
class _AllList extends StatelessWidget {
  const _AllList({required this.store, required this.start, required this.items});

  final MealStore store;
  final DateTime start;
  final List<ShoppingItem> items;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 24),
      itemCount: items.length,
      itemBuilder: (context, i) {
        final item = items[i];
        final sub = [
          if (item.quantity.isNotEmpty) item.quantity,
          'pour ${item.recipes.join(', ')}',
          if (item.homeNote.isNotEmpty) '🏠 ${item.homeNote}',
        ].join(' · ');
        return CheckboxListTile(
          key: ValueKey('course-${item.key}'),
          value: item.checked,
          controlAffinity: ListTileControlAffinity.leading,
          // Coché par « Ingrédients à la maison » : on le change dans cet onglet.
          onChanged: item.atHome ? null : (_) => store.toggleChecked(start, item),
          title: AutoDirText(item.name, style: _checkedStyle(context, item.checked)),
          subtitle: Text(sub),
        );
      },
    );
  }
}

/// Vue « Par jour » : jour → repas (recette) → ingrédients, repliés par défaut.
class _ByDayList extends StatelessWidget {
  const _ByDayList({required this.store, required this.start});

  final MealStore store;
  final DateTime start;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final byKey = {for (final i in store.shoppingFor(start)) i.key: i};
    bool done(Ingredient ing) => byKey[normalize(ing.name)]?.checked ?? false;
    final children = <Widget>[];
    for (final day in weekDays(start)) {
      final meals = [
        for (final slot in Slot.values)
          for (final r in store.mealsFor(day, slot)) (slot, r),
      ];
      if (meals.isEmpty) continue;
      children.add(Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
        child: Text(dayTitle(day),
            style: text.titleMedium?.copyWith(
                color: scheme.primary, fontWeight: FontWeight.bold)),
      ));
      for (final (i, (slot, r)) in meals.indexed) {
        final total = r.ingredients.length;
        final left =
            r.ingredients.where((ing) => !done(ing)).length;
        children.add(Card(
          key: ValueKey('repas-${dayKey(day)}-${slot.name}-$i'),
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          clipBehavior: Clip.antiAlias,
          child: ExpansionTile(
            shape: const Border(),
            leading: Icon(
              total > 0 && left == 0 ? Icons.check_circle : Icons.restaurant,
              color: total > 0 && left == 0 ? Colors.green : scheme.primary,
            ),
            title: AutoDirText(r.name, style: text.titleMedium),
            subtitle: Text(total == 0
                ? '${slot.label} · aucun ingrédient'
                : left == 0
                    ? '${slot.label} · tout est prêt'
                    : '${slot.label} · $left/$total à acheter'),
            children: [
              for (final ing in r.ingredients)
                Builder(builder: (context) {
                  final item = byKey[normalize(ing.name)];
                  final atHome = item?.atHome ?? false;
                  final sub = [
                    if (ing.qty.isNotEmpty) ing.qty,
                    if (item != null && item.homeNote.isNotEmpty) '🏠 ${item.homeNote}',
                  ].join(' · ');
                  return CheckboxListTile(
                    dense: true,
                    value: done(ing),
                    controlAffinity: ListTileControlAffinity.leading,
                    onChanged: atHome
                        ? null
                        : (_) => store.toggleIngredient(start, ing.name),
                    title: AutoDirText(ing.name,
                        style: _checkedStyle(context, done(ing))),
                    subtitle: sub.isEmpty ? null : Text(sub),
                  );
                }),
            ],
          ),
        ));
      }
    }
    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: children,
    );
  }
}
