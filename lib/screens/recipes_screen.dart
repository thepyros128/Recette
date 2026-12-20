import 'package:flutter/material.dart';

import '../store.dart';
import '../widgets/bidi.dart';
import 'agenda_screen.dart' show ingredientCount;
import 'recipe_detail_screen.dart';

class RecipesScreen extends StatefulWidget {
  const RecipesScreen({super.key, required this.store});

  final MealStore store;

  @override
  State<RecipesScreen> createState() => _RecipesScreenState();
}

class _RecipesScreenState extends State<RecipesScreen> {
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    _search.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final q = normalize(_search.text);
        final list = store.sortedRecipes
            .where((r) => q.isEmpty || normalize(r.name).contains(q))
            .toList();
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
              child: AutoDirTextField(
                controller: _search,
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: 'Chercher une recette',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
            ),
            Expanded(
              child: store.recipes.isEmpty
                  ? const Center(
                      child: Padding(
                        padding: EdgeInsets.all(32),
                        child: Text(
                          'Aucune recette.\nTouche « Nouvelle recette » pour commencer.',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.only(bottom: 96),
                      itemCount: list.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, i) {
                        final r = list[i];
                        return ListTile(
                          leading: const CircleAvatar(child: Icon(Icons.restaurant)),
                          title: AutoDirText(r.name),
                          subtitle: Text(ingredientCount(r)),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute<void>(
                                builder: (_) =>
                                    RecipeDetailScreen(store: store, recipe: r)),
                          ),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }
}
