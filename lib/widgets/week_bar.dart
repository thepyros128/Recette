import 'package:flutter/material.dart';

import '../dates.dart';
import '../store.dart';

/// Barre « ‹ 20 – 26 déc. › » partagée par l'agenda et les courses.
class WeekBar extends StatelessWidget {
  const WeekBar({super.key, required this.store});

  final MealStore store;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final thisWeek = startOfWeek(DateTime.now(), mondayFirst: store.mondayFirst);
    final isThisWeek = dayKey(thisWeek) == dayKey(store.weekStart);
    return Material(
      color: scheme.surfaceContainer,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        child: Row(
          children: [
            IconButton(
              tooltip: 'Semaine précédente',
              icon: const Icon(Icons.chevron_left),
              onPressed: () => store.moveWeek(-1),
            ),
            Expanded(
              child: InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: store.goToToday,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Column(
                    children: [
                      Text(weekLabel(store.weekStart),
                          style: Theme.of(context).textTheme.titleMedium),
                      Text(
                        isThisWeek ? 'Cette semaine' : 'Toucher pour revenir à cette semaine',
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            IconButton(
              tooltip: 'Semaine suivante',
              icon: const Icon(Icons.chevron_right),
              onPressed: () => store.moveWeek(1),
            ),
          ],
        ),
      ),
    );
  }
}
