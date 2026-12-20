/// Un ingrédient d'une recette : nom + quantité libre (« 500 g », « 2 », « un peu »).
class Ingredient {
  Ingredient({required this.name, this.qty = ''});

  String name;
  String qty;

  Map<String, dynamic> toJson() => {'name': name, 'qty': qty};

  factory Ingredient.fromJson(Map<String, dynamic> j) => Ingredient(
        name: (j['name'] as String?) ?? '',
        qty: (j['qty'] as String?) ?? '',
      );
}

class Recipe {
  Recipe({
    required this.id,
    required this.name,
    List<Ingredient>? ingredients,
    this.steps = '',
  }) : ingredients = ingredients ?? [];

  final String id;
  String name;
  List<Ingredient> ingredients;
  String steps;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'ingredients': ingredients.map((i) => i.toJson()).toList(),
        'steps': steps,
      };

  factory Recipe.fromJson(Map<String, dynamic> j) => Recipe(
        id: j['id'] as String,
        name: (j['name'] as String?) ?? '',
        ingredients: ((j['ingredients'] as List?) ?? [])
            .map((e) => Ingredient.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        steps: (j['steps'] as String?) ?? '',
      );
}

/// Moments de la journée.
enum Slot {
  matin('Matin'),
  midi('Midi'),
  soir('Soir');

  const Slot(this.label);
  final String label;
}

/// Une ligne de la liste de courses (ingrédients regroupés sur la semaine).
class ShoppingItem {
  ShoppingItem({
    required this.key,
    required this.name,
    required this.quantity,
    required this.recipes,
    required this.checked,
  });

  /// Clé normalisée (minuscules, sans accents) utilisée pour regrouper.
  final String key;
  final String name;

  /// Quantité totale (« 700 g ») ou liste (« 500 g + 2 boîtes »), vide si aucune.
  final String quantity;

  /// Recettes concernées, avec « ×2 » si prévues plusieurs fois.
  final List<String> recipes;
  final bool checked;
}
