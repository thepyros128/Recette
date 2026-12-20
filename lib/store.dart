import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'dates.dart';
import 'models.dart';

/// Toutes les données de l'app, enregistrées en JSON dans le téléphone.
class MealStore extends ChangeNotifier {
  MealStore._(this._prefs);

  static const storageKey = 'mes_repas_data_v1';

  final SharedPreferences _prefs;

  final List<Recipe> recipes = [];

  /// « 2026-12-21|soir » → identifiants de recettes.
  final Map<String, List<String>> _plan = {};

  /// « 2026-12-20|pates » → coché dans la liste de courses de cette semaine.
  final Set<String> _checked = {};

  bool _mondayFirst = false;
  bool get mondayFirst => _mondayFirst;

  late DateTime _weekStart;

  /// Semaine affichée (partagée entre l'agenda et les courses).
  DateTime get weekStart => _weekStart;

  int _idCounter = 0;

  static Future<MealStore> load(SharedPreferences prefs, {DateTime? today}) async {
    final s = MealStore._(prefs);
    final raw = prefs.getString(storageKey);
    if (raw == null) {
      s.recipes.add(exampleRecipe());
    } else {
      try {
        s._fromJson(jsonDecode(raw) as Map<String, dynamic>);
      } catch (_) {
        // Données illisibles : on ne les écrase pas, on les garde de côté.
        // Clé datée : une 2e erreur n'écrase pas la 1re sauvegarde.
        await prefs.setString(
            '${storageKey}_backup_${DateTime.now().millisecondsSinceEpoch}', raw);
      }
    }
    s._weekStart = startOfWeek(today ?? DateTime.now(), mondayFirst: s._mondayFirst);
    if (raw == null) await s._save();
    return s;
  }

  static Recipe exampleRecipe() => Recipe(
        id: 'exemple-bolognaise',
        name: 'Pâtes bolognaise',
        ingredients: [
          Ingredient(name: 'Pâtes', qty: '500 g'),
          Ingredient(name: 'Viande hachée', qty: '400 g'),
          Ingredient(name: 'Sauce tomate', qty: '1 bocal'),
          Ingredient(name: 'Oignon', qty: '1'),
          Ingredient(name: 'Huile d\'olive'),
          Ingredient(name: 'Sel'),
        ],
        steps: '1. Faire revenir l\'oignon dans l\'huile.\n'
            '2. Ajouter la viande et la faire dorer.\n'
            '3. Verser la sauce tomate, saler, laisser mijoter 20 min.\n'
            '4. Cuire les pâtes et servir avec la sauce.',
      );

  void _fromJson(Map<String, dynamic> j) {
    recipes
      ..clear()
      ..addAll(((j['recipes'] as List?) ?? [])
          .map((e) => Recipe.fromJson(Map<String, dynamic>.from(e as Map))));
    _plan.clear();
    ((j['plan'] as Map?) ?? {}).forEach((k, v) {
      _plan[k as String] = List<String>.from(v as List);
    });
    _checked
      ..clear()
      ..addAll(List<String>.from((j['checked'] as List?) ?? []));
    _mondayFirst = (j['mondayFirst'] as bool?) ?? false;
    _shoppingByDay = (j['shoppingByDay'] as bool?) ?? false;
    pantry
      ..clear()
      ..addAll(((j['pantry'] as List?) ?? [])
          .map((e) => Ingredient.fromJson(Map<String, dynamic>.from(e as Map))));
  }

  Map<String, dynamic> toJson() => {
        'format': 1,
        'recipes': recipes.map((r) => r.toJson()).toList(),
        'plan': _plan,
        'checked': _checked.toList(),
        'mondayFirst': _mondayFirst,
        'shoppingByDay': _shoppingByDay,
        'pantry': pantry.map((i) => i.toJson()).toList(),
      };

  Future<void> _save() => _prefs.setString(storageKey, jsonEncode(toJson()));

  void _changed() {
    notifyListeners();
    _save();
  }

  String _newId() =>
      '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}-${_idCounter++}';

  // ---------- Semaine ----------

  void moveWeek(int delta) {
    _weekStart = DateTime(_weekStart.year, _weekStart.month, _weekStart.day + 7 * delta);
    notifyListeners();
  }

  void goToToday() {
    _weekStart = startOfWeek(DateTime.now(), mondayFirst: _mondayFirst);
    notifyListeners();
  }

  void setMondayFirst(bool value) {
    if (value == _mondayFirst) return;
    _mondayFirst = value;
    _weekStart = startOfWeek(_weekStart.add(const Duration(days: 3)), mondayFirst: value);
    _changed();
  }

  // ---------- Recettes ----------

  Recipe? recipeById(String id) {
    for (final r in recipes) {
      if (r.id == id) return r;
    }
    return null;
  }

  List<Recipe> get sortedRecipes {
    final list = [...recipes];
    list.sort((a, b) => normalize(a.name).compareTo(normalize(b.name)));
    return list;
  }

  Recipe addRecipe(String name, List<Ingredient> ingredients, String steps) {
    final r = Recipe(id: _newId(), name: name.trim(), ingredients: ingredients, steps: steps);
    recipes.add(r);
    _changed();
    return r;
  }

  void updateRecipe(Recipe r, String name, List<Ingredient> ingredients, String steps) {
    r
      ..name = name.trim()
      ..ingredients = ingredients
      ..steps = steps;
    _changed();
  }

  void deleteRecipe(Recipe r) {
    recipes.remove(r);
    for (final list in _plan.values) {
      list.removeWhere((id) => id == r.id);
    }
    _plan.removeWhere((_, v) => v.isEmpty);
    _changed();
  }

  /// Nombre de fois où la recette est prévue dans l'agenda.
  int timesPlanned(Recipe r) =>
      _plan.values.fold(0, (n, l) => n + l.where((id) => id == r.id).length);

  // ---------- Agenda ----------

  static String _slotKey(DateTime day, Slot slot) => '${dayKey(day)}|${slot.name}';

  List<Recipe> mealsFor(DateTime day, Slot slot) => [
        for (final id in _plan[_slotKey(day, slot)] ?? const <String>[])
          if (recipeById(id) case final r?) r,
      ];

  void addMeal(DateTime day, Slot slot, Recipe r) {
    _plan.putIfAbsent(_slotKey(day, slot), () => []).add(r.id);
    _changed();
  }

  void removeMeal(DateTime day, Slot slot, Recipe r) {
    final key = _slotKey(day, slot);
    final list = _plan[key];
    if (list == null) return;
    list.remove(r.id);
    if (list.isEmpty) _plan.remove(key);
    _changed();
  }

  // ---------- Ingrédients à la maison ----------

  /// Ce que Sam a déjà chez lui (nom + quantité facultative), trié par nom.
  final List<Ingredient> pantry = [];

  Ingredient? pantryFor(String name) {
    final key = normalize(name);
    for (final i in pantry) {
      if (normalize(i.name) == key) return i;
    }
    return null;
  }

  void _sortPantry() =>
      pantry.sort((a, b) => normalize(a.name).compareTo(normalize(b.name)));

  /// Ajoute un ingrédient ; s'il existe déjà (même nom), met à jour sa quantité.
  void setPantry(Ingredient ing, {Ingredient? replacing}) {
    if (replacing != null) pantry.remove(replacing);
    final existing = pantryFor(ing.name);
    if (existing != null) pantry.remove(existing);
    final photo = ing.photo.isNotEmpty ? ing.photo : (existing?.photo ?? '');
    pantry.add(Ingredient(name: ing.name.trim(), qty: ing.qty.trim(), photo: photo));
    _sortPantry();
    _changed();
  }

  void removePantry(Ingredient ing) {
    pantry.remove(ing);
    _changed();
  }

  /// Noms de tous les ingrédients des recettes (pour proposer les mêmes mots).
  List<String> get knownIngredientNames {
    final seen = <String, String>{};
    for (final r in recipes) {
      for (final i in r.ingredients) {
        seen.putIfAbsent(normalize(i.name), () => i.name.trim());
      }
    }
    final list = seen.values.toList()
      ..sort((a, b) => normalize(a).compareTo(normalize(b)));
    return list;
  }

  // ---------- Courses ----------

  String _checkKey(DateTime start, String itemKey) => '${dayKey(start)}|$itemKey';

  /// Ingrédients de tous les repas de la semaine qui commence le [start].
  List<ShoppingItem> shoppingFor(DateTime start) {
    final order = <String>[];
    final names = <String, String>{};
    final qtys = <String, List<String>>{};
    final counts = <String, Map<String, int>>{};

    for (final day in weekDays(start)) {
      for (final slot in Slot.values) {
        for (final r in mealsFor(day, slot)) {
          for (final ing in r.ingredients) {
            final key = normalize(ing.name);
            if (key.isEmpty) continue;
            if (!names.containsKey(key)) {
              order.add(key);
              names[key] = ing.name.trim();
              qtys[key] = [];
              counts[key] = {};
            }
            if (ing.qty.trim().isNotEmpty) qtys[key]!.add(ing.qty.trim());
            counts[key]![r.name] = (counts[key]![r.name] ?? 0) + 1;
          }
        }
      }
    }

    final items = <ShoppingItem>[];
    for (final key in order) {
      final home = pantryFor(key);
      final cover = coverage(qtys[key]!, home);
      items.add(ShoppingItem(
        key: key,
        name: names[key]!,
        quantity: sumQuantities(qtys[key]!),
        recipes: [
          for (final e in counts[key]!.entries)
            e.value > 1 ? '${e.key} ×${e.value}' : e.key,
        ],
        atHome: cover.covered,
        homeNote: cover.note,
        checked: cover.covered || _checked.contains(_checkKey(start, key)),
      ));
    }
    // À acheter d'abord, puis ordre alphabétique.
    items.sort((a, b) {
      if (a.checked != b.checked) return a.checked ? 1 : -1;
      return a.key.compareTo(b.key);
    });
    return items;
  }

  void toggleChecked(DateTime start, ShoppingItem item) =>
      toggleIngredient(start, item.name);

  /// Coché = « je l'ai déjà / acheté » ; partagé entre la vue « Tout » et « Par jour ».
  bool isChecked(DateTime start, String ingredientName) =>
      _checked.contains(_checkKey(start, normalize(ingredientName)));

  void toggleIngredient(DateTime start, String ingredientName) {
    final k = _checkKey(start, normalize(ingredientName));
    if (!_checked.remove(k)) _checked.add(k);
    _changed();
  }

  bool _shoppingByDay = false;

  /// Liste de courses affichée par jour et par recette (sinon tout regroupé).
  bool get shoppingByDay => _shoppingByDay;

  void setShoppingByDay(bool value) {
    if (value == _shoppingByDay) return;
    _shoppingByDay = value;
    _changed();
  }

  void uncheckAll(DateTime start) {
    final prefix = '${dayKey(start)}|';
    _checked.removeWhere((k) => k.startsWith(prefix));
    _changed();
  }
}

/// « Pâtes  » → « pates » : pour regrouper le même ingrédient écrit différemment.
String normalize(String s) {
  const from = 'àâäáãåçéèêëíìîïñóòôöõúùûüýÿœæ';
  const to = 'aaaaaaceeeeiiiinooooouuuuyyoa';
  final lower = s.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  final b = StringBuffer();
  for (final ch in lower.split('')) {
    final i = from.indexOf(ch);
    b.write(i >= 0 ? to[i] : ch);
  }
  return b.toString();
}

final _qtyRe = RegExp(r'^(\d+(?:[.,]\d+)?)\s*(.*)$');

/// Une quantité ramenée à une unité de base (g, ml, ou l'unité écrite).
typedef Qty = ({double value, String unit, String display});

/// « 1,5 kg » → 1500 g ; « 50 cl » → 500 ml ; « 2 boîtes » → 2 « boites ».
Qty? parseQty(String q) {
  final m = _qtyRe.firstMatch(q.trim());
  if (m == null) return null;
  final v = double.parse(m.group(1)!.replaceAll(',', '.'));
  final unitText = m.group(2)!.trim();
  final u = normalize(unitText).replaceAll('.', '');
  switch (u) {
    case 'g' || 'gr' || 'gramme' || 'grammes':
      return (value: v, unit: 'g', display: unitText);
    case 'kg' || 'kilo' || 'kilos' || 'kilogramme' || 'kilogrammes':
      return (value: v * 1000, unit: 'g', display: unitText);
    case 'ml' || 'millilitre' || 'millilitres':
      return (value: v, unit: 'ml', display: unitText);
    case 'cl' || 'centilitre' || 'centilitres':
      return (value: v * 10, unit: 'ml', display: unitText);
    case 'l' || 'litre' || 'litres':
      return (value: v * 1000, unit: 'ml', display: unitText);
    default:
      return (value: v, unit: u, display: unitText);
  }
}

String _fmt(double v) {
  if (!v.isFinite || v.abs() >= 1e15) return v.toStringAsExponential(2);
  if (v == v.roundToDouble()) return v.toInt().toString();
  return v.toStringAsFixed(2).replaceAll(RegExp(r'0+$'), '').replaceAll('.', ',');
}

String _fmtQty(double v, String unit, String display) {
  if (unit == 'g') return v >= 1000 ? '${_fmt(v / 1000)} kg' : '${_fmt(v)} g';
  if (unit == 'ml') return v >= 1000 ? '${_fmt(v / 1000)} L' : '${_fmt(v)} ml';
  return display.isEmpty ? _fmt(v) : '${_fmt(v)} $display';
}

/// Total par unité : null si les quantités ne sont pas additionnables
/// (unités différentes ou texte libre comme « un peu »).
({double value, String unit})? totalQty(List<String> qtys) {
  double sum = 0;
  String? unit;
  for (final q in qtys) {
    final p = parseQty(q);
    if (p == null || (unit != null && p.unit != unit)) return null;
    unit = p.unit;
    sum += p.value;
  }
  return unit == null ? null : (value: sum, unit: unit);
}

/// Additionne les quantités de même unité (« 500 g » + « 1 kg » = « 1,5 kg »),
/// sinon les met bout à bout (« 500 g + 1 bocal »).
String sumQuantities(List<String> qtys) {
  if (qtys.isEmpty) return '';
  final totals = <String, double>{};
  final displays = <String, String>{};
  final others = <String>[];
  for (final q in qtys) {
    final p = parseQty(q);
    if (p == null) {
      others.add(q.trim());
      continue;
    }
    totals[p.unit] = (totals[p.unit] ?? 0) + p.value;
    displays.putIfAbsent(p.unit, () => p.display);
  }
  return [
    for (final e in totals.entries) _fmtQty(e.value, e.key, displays[e.key]!),
    ...others,
  ].join(' + ');
}

/// Est-ce que ce qu'on a à la maison suffit pour la quantité nécessaire ?
///
/// - rien à la maison → à acheter ;
/// - à la maison sans quantité, ou recette sans quantité → suffisant ;
/// - quantités comparables → suffisant si assez, sinon « il manque … » ;
/// - pas comparables (« 1 paquet » vs « 500 g ») → on fait confiance : suffisant.
({bool covered, String note}) coverage(List<String> needed, Ingredient? home) {
  if (home == null) return (covered: false, note: '');
  if (home.qty.trim().isEmpty) return (covered: true, note: 'à la maison');
  final atHome = 'à la maison : ${home.qty.trim()}';
  if (needed.isEmpty) return (covered: true, note: atHome);
  final need = totalQty(needed);
  final have = parseQty(home.qty);
  if (need == null || have == null || need.unit != have.unit) {
    return (covered: true, note: atHome);
  }
  if (have.value >= need.value) return (covered: true, note: atHome);
  final missing = _fmtQty(need.value - have.value, need.unit, have.display);
  return (covered: false, note: '$atHome · il manque $missing');
}
