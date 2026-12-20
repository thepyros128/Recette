import 'package:flutter/material.dart';

import '../models.dart';
import '../store.dart';
import '../widgets/bidi.dart';
import 'recipe_edit_screen.dart';

/// Fiche d'une recette : ingrédients + préparation.
class RecipeDetailScreen extends StatelessWidget {
  const RecipeDetailScreen({super.key, required this.store, required this.recipe});

  final MealStore store;
  final Recipe recipe;

  Future<void> _delete(BuildContext context) async {
    final n = store.timesPlanned(recipe);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer la recette ?'),
        content: Text(n == 0
            ? '« ${recipe.name} » sera supprimée.'
            : '« ${recipe.name} » sera supprimée et retirée de l\'agenda '
                '($n repas prévu${n > 1 ? 's' : ''}).'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Annuler')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Supprimer')),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      store.deleteRecipe(recipe);
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final text = Theme.of(context).textTheme;
        final scheme = Theme.of(context).colorScheme;
        return Scaffold(
          appBar: AppBar(
            title: AutoDirText(recipe.name),
            actions: [
              IconButton(
                tooltip: 'Modifier',
                icon: const Icon(Icons.edit),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute<String>(
                      builder: (_) =>
                          RecipeEditScreen(store: store, recipe: recipe)),
                ),
              ),
              IconButton(
                tooltip: 'Supprimer',
                icon: const Icon(Icons.delete_outline),
                onPressed: () => _delete(context),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
            children: [
              Text('Ingrédients', style: text.titleLarge),
              const SizedBox(height: 4),
              if (recipe.ingredients.isEmpty)
                Text('Aucun ingrédient pour l\'instant. Touche ✏️ pour en ajouter.',
                    style: TextStyle(color: scheme.onSurfaceVariant)),
              for (final ing in recipe.ingredients)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.circle, size: 8, color: scheme.primary),
                  minLeadingWidth: 12,
                  title: AutoDirText(ing.name, style: text.bodyLarge),
                  trailing: ing.qty.isEmpty
                      ? null
                      : Text(ing.qty,
                          style: text.bodyLarge?.copyWith(color: scheme.primary)),
                ),
              if (recipe.steps.isNotEmpty) ...[
                const SizedBox(height: 20),
                Text('Préparation', style: text.titleLarge),
                const SizedBox(height: 8),
                SelectableText(recipe.steps,
                    textDirection: directionOf(recipe.steps),
                    style: text.bodyLarge?.copyWith(height: 1.5)),
              ],
            ],
          ),
        );
      },
    );
  }
}
