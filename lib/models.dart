/// Un ingrédient : nom + quantité libre (« 500 g », « 2 », « un peu »),
/// et une photo facultative (chemin d'un fichier dans le téléphone).
class Ingredient {
  Ingredient({required this.name, this.qty = '', this.photo = ''});

  String name;
  String qty;
  String photo;

  Map<String, dynamic> toJson() => {
        'name': name,
        'qty': qty,
        if (photo.isNotEmpty) 'photo': photo,
      };

  factory Ingredient.fromJson(Map<String, dynamic> j) => Ingredient(
        name: (j['name'] as String?) ?? '',
        qty: (j['qty'] as String?) ?? '',
        photo: (j['photo'] as String?) ?? '',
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
    this.atHome = false,
    this.homeNote = '',
  });

  /// Clé normalisée (minuscules, sans accents) utilisée pour regrouper.
  final String key;
  final String name;

  /// Quantité totale (« 700 g ») ou liste (« 500 g + 2 boîtes »), vide si aucune.
  final String quantity;

  /// Recettes concernées, avec « ×2 » si prévues plusieurs fois.
  final List<String> recipes;

  /// Coché (acheté / déjà là) — vrai aussi quand c'est couvert par « Mes ingrédients ».
  final bool checked;

  /// Assez à la maison d'après l'onglet Ingrédients (coché automatiquement).
  final bool atHome;

  /// « à la maison : 300 g · il manque 700 g », ou vide.
  final String homeNote;
}
