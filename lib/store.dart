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
        await prefs.setString('${storageKey}_backup', raw);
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
  }

  Map<String, dynamic> toJson() => {
        'format': 1,
        'recipes': recipes.map((r) => r.toJson()).toList(),
        'plan': _plan,
        'checked': _checked.toList(),
        'mondayFirst': _mondayFirst,
        'shoppingByDay': _shoppingByDay,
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

    final items = [
      for (final key in order)
        ShoppingItem(
          key: key,
          name: names[key]!,
          quantity: sumQuantities(qtys[key]!),
          recipes: [
            for (final e in counts[key]!.entries)
              e.value > 1 ? '${e.key} ×${e.value}' : e.key,
          ],
          checked: _checked.contains(_checkKey(start, key)),
        ),
    ];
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

/// Additionne les quantités de même unité (« 500 g » + « 200 g » = « 700 g »),
/// sinon les met bout à bout (« 500 g + 1 bocal »).
String sumQuantities(List<String> qtys) {
  if (qtys.isEmpty) return '';
  final totals = <String, double>{};
  final units = <String, String>{};
  final others = <String>[];
  for (final q in qtys) {
    final m = _qtyRe.firstMatch(q.trim());
    if (m == null) {
      others.add(q.trim());
      continue;
    }
    final value = double.parse(m.group(1)!.replaceAll(',', '.'));
    final unit = m.group(2)!.trim();
    final key = normalize(unit);
    totals[key] = (totals[key] ?? 0) + value;
    units.putIfAbsent(key, () => unit);
  }
  String fmt(double v) {
    if (v == v.roundToDouble()) return v.toInt().toString();
    return v.toStringAsFixed(2).replaceAll(RegExp(r'0+$'), '').replaceAll('.', ',');
  }

  final parts = [
    for (final e in totals.entries)
      units[e.key]!.isEmpty ? fmt(e.value) : '${fmt(e.value)} ${units[e.key]}',
    ...others,
  ];
  return parts.join(' + ');
}
