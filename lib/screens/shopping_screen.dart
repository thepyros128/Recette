import 'package:flutter/material.dart';

import '../store.dart';
import '../widgets/bidi.dart';
import '../widgets/week_bar.dart';

/// Liste de courses : tous les ingrédients des repas prévus dans la semaine.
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
                child: ListView.builder(
                  padding: const EdgeInsets.only(bottom: 24),
                  itemCount: items.length,
                  itemBuilder: (context, i) {
                    final item = items[i];
                    final sub = [
                      if (item.quantity.isNotEmpty) item.quantity,
                      'pour ${item.recipes.join(', ')}',
                    ].join(' · ');
                    return CheckboxListTile(
                      key: ValueKey('course-${item.key}'),
                      value: item.checked,
                      controlAffinity: ListTileControlAffinity.leading,
                      onChanged: (_) => store.toggleChecked(start, item),
                      title: AutoDirText(
                        item.name,
                        style: item.checked
                            ? TextStyle(
                                decoration: TextDecoration.lineThrough,
                                color: scheme.onSurfaceVariant)
                            : null,
                      ),
                      subtitle: Text(sub),
                    );
                  },
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}
