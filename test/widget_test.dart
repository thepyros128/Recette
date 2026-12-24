import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:mes_repas/dates.dart';
import 'package:mes_repas/export.dart';
import 'package:mes_repas/main.dart';
import 'package:mes_repas/models.dart';
import 'package:mes_repas/store.dart';
import 'package:mes_repas/version.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<MealStore> restart(Map<String, Object> disk, {DateTime? today}) async {
  SharedPreferences.resetStatic();
  SharedPreferences.setMockInitialValues(disk);
  final prefs = await SharedPreferences.getInstance();
  return MealStore.load(prefs, today: today);
}

Future<Map<String, Object>> disk() async {
  final prefs = await SharedPreferences.getInstance();
  return {for (final k in prefs.getKeys()) k: prefs.get(k)!};
}

void phoneSize(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
}

void main() {
  test('la version affichée correspond à pubspec.yaml', () {
    final line = File('pubspec.yaml')
        .readAsLinesSync()
        .firstWhere((l) => l.startsWith('version:'));
    expect(line.split(':')[1].trim().split('+').first, appVersion);
  });

  group('Dates', () {
    test('semaine à partir du dimanche ou du lundi', () {
      final mercredi = DateTime(2026, 12, 23);
      expect(dayKey(startOfWeek(mercredi, mondayFirst: false)), '2026-12-20');
      expect(dayKey(startOfWeek(mercredi, mondayFirst: true)), '2026-12-21');
      expect(dayKey(startOfWeek(DateTime(2026, 12, 20), mondayFirst: true)),
          '2026-12-14');
      expect(dayTitle(DateTime(2026, 12, 21)), 'Lundi 21 déc.');
      expect(weekLabel(DateTime(2026, 12, 27)), '27 déc. – 2 janv.');
    });
  });

  group('Quantités', () {
    test('additionne les mêmes unités', () {
      expect(sumQuantities(['500 g', '200 g']), '700 g');
      expect(sumQuantities(['1', '2']), '3');
      expect(sumQuantities(['0,5 L', '1 l']), '1,5 L');
      expect(sumQuantities(['500 g', '1 bocal']), '500 g + 1 bocal');
      expect(sumQuantities(['un peu']), 'un peu');
      expect(sumQuantities([]), '');
      // Nombre énorme tapé par erreur : pas de plantage.
      expect(sumQuantities(['9' * 30, '1']), contains('e+'));
    });
    test('convertit kg/g et L/cl', () {
      expect(sumQuantities(['500 grammes', '1 kg']), '1,5 kg');
      expect(sumQuantities(['50 cl', '250 ml']), '750 ml');
      expect(sumQuantities(['2 boîtes', '1 boites']), '3 boîtes');
    });
    test('ce qu\'on a à la maison suffit ou pas', () {
      Ingredient home(String q) => Ingredient(name: 'x', qty: q);
      expect(coverage(['500 g'], null).covered, isFalse);
      expect(coverage(['500 g'], home('')).covered, isTrue);
      expect(coverage([], home('1 paquet')).covered, isTrue);
      expect(coverage(['500 g', '500 g'], home('1 kg')).covered, isTrue);
      final manque = coverage(['1 kg'], home('300 g'));
      expect(manque.covered, isFalse);
      expect(manque.note, 'à la maison : 300 g · il manque 700 g');
      expect(coverage(['500 g'], home('1 paquet')).covered, isTrue);
    });
    test('regroupe les ingrédients écrits différemment', () {
      expect(normalize('  Pâtes '), normalize('pates'));
      expect(normalize('Crème  fraîche'), 'creme fraiche');
    });
  });

  group('Données', () {
    test('première installation : une recette exemple', () async {
      final s = await restart({});
      expect(s.recipes.single.name, 'Pâtes bolognaise');
      expect(s.recipes.single.ingredients, isNotEmpty);
    });

    test('la liste de courses regroupe les ingrédients de la semaine', () async {
      final s = await restart({}, today: DateTime(2026, 12, 23));
      final bolo = s.recipes.single;
      final bourgui = s.addRecipe('Bœuf bourguignon', [
        Ingredient(name: 'Bœuf', qty: '1 kg'),
        Ingredient(name: 'Oignon', qty: '2'),
        Ingredient(name: 'Sel'),
      ], '');
      s.addMeal(DateTime(2026, 12, 21), Slot.soir, bolo);
      s.addMeal(DateTime(2026, 12, 22), Slot.midi, bourgui);
      s.addMeal(DateTime(2026, 12, 24), Slot.soir, bolo);
      // Semaine suivante : ne doit pas compter.
      s.addMeal(DateTime(2026, 12, 28), Slot.soir, bourgui);

      final items = s.shoppingFor(s.weekStart);
      ShoppingItem find(String name) =>
          items.firstWhere((i) => i.key == normalize(name));
      expect(find('Pâtes').quantity, '1 kg');
      expect(find('Pâtes').recipes, ['Pâtes bolognaise ×2']);
      expect(find('Oignon').quantity, '4');
      expect(find('Oignon').recipes, ['Pâtes bolognaise ×2', 'Bœuf bourguignon']);
      expect(find('Bœuf').quantity, '1 kg');
      expect(find('Sel').quantity, '');

      s.toggleChecked(s.weekStart, find('Sel'));
      final after = s.shoppingFor(s.weekStart);
      expect(after.last.name, 'Sel');
      expect(after.last.checked, isTrue);
    });

    test('tout est conservé après redémarrage', () async {
      final s = await restart({}, today: DateTime(2026, 12, 23));
      final r = s.addRecipe('Purée', [Ingredient(name: 'Pommes de terre', qty: '1 kg')], 'Écraser.');
      s.setMondayFirst(true);
      s.addMeal(DateTime(2026, 12, 23), Slot.matin, r);
      s.toggleChecked(s.weekStart, s.shoppingFor(s.weekStart).first);
      await Future<void>.delayed(Duration.zero);

      final s2 = await restart(await disk(), today: DateTime(2026, 12, 23));
      expect(s2.recipes.map((r) => r.name), containsAll(['Pâtes bolognaise', 'Purée']));
      expect(s2.mealsFor(DateTime(2026, 12, 23), Slot.matin).single.name, 'Purée');
      expect(s2.mondayFirst, isTrue);
      expect(s2.shoppingFor(s2.weekStart).single.checked, isTrue);
      final raw = jsonDecode((await disk())[MealStore.storageKey] as String) as Map;
      expect(raw['format'], 1);
    });

    test('la photo d\'un ingrédient à la maison est gardée', () async {
      final s = await restart({});
      s.setPantry(Ingredient(name: 'Riz', qty: '1 kg', photo: '/photos/riz.jpg'));
      // Changer la quantité sans nouvelle photo garde l'ancienne.
      s.setPantry(Ingredient(name: 'riz', qty: '500 g'));
      await Future<void>.delayed(Duration.zero);
      final s2 = await restart(await disk());
      expect(s2.pantry.single.qty, '500 g');
      expect(s2.pantry.single.photo, '/photos/riz.jpg');
    });

    test('export : toutes les données, avec les photos en petit', () async {
      SharedPreferences.setMockInitialValues({});
      final store = await MealStore.load(await SharedPreferences.getInstance());
      final dir = await Directory.systemTemp.createTemp('export');
      final photo = File('${dir.path}/1.jpg');
      photo.writeAsBytesSync(img.encodeJpg(img.Image(width: 1200, height: 900)));
      store.setPantry(Ingredient(name: 'Riz', qty: '1 kg', photo: photo.path));
      final e = buildExport(store);
      final j = jsonDecode(e.text) as Map<String, dynamic>;
      expect(e.skipped, 0);
      expect(j['format'], 1);
      expect(j['recipes'], hasLength(1));
      expect(img.decodeJpg(base64Decode((j['photos'] as Map)[photo.path] as String))!.width, 320);
      await dir.delete(recursive: true);
    });

    test('supprimer une recette la retire de l\'agenda', () async {
      final s = await restart({}, today: DateTime(2026, 12, 23));
      final bolo = s.recipes.single;
      s.addMeal(DateTime(2026, 12, 23), Slot.soir, bolo);
      expect(s.timesPlanned(bolo), 1);
      s.deleteRecipe(bolo);
      expect(s.recipes, isEmpty);
      expect(s.mealsFor(DateTime(2026, 12, 23), Slot.soir), isEmpty);
      expect(s.shoppingFor(s.weekStart), isEmpty);
    });
  });

  testWidgets('les ingrédients à la maison sont cochés dans les courses',
      (tester) async {
    phoneSize(tester);
    final store = await restart({});
    store.addMeal(DateTime.now(), Slot.soir, store.recipes.single); // bolognaise
    await tester.pumpWidget(MesRepasApp(store: store));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Ingrédients'));
    await tester.pumpAndSettle();
    expect(find.text('Ingrédients à la maison'), findsOneWidget);
    final nom = find.byKey(const ValueKey('maison-nom'));
    final qte = find.byKey(const ValueKey('maison-quantite'));
    final ok = find.byKey(const ValueKey('maison-valider'));
    await tester.enterText(nom, 'pates');
    await tester.enterText(qte, '1 kg');
    await tester.tap(ok);
    await tester.pumpAndSettle();
    await tester.enterText(nom, 'Viande hachée');
    await tester.enterText(qte, '100 g');
    await tester.tap(ok);
    await tester.pumpAndSettle();
    await tester.enterText(nom, 'Sel');
    await tester.tap(ok);
    await tester.pumpAndSettle();
    expect(store.pantry.map((i) => i.name), ['pates', 'Sel', 'Viande hachée']);

    await tester.tap(find.text('Courses'));
    await tester.pumpAndSettle();
    // 6 ingrédients, dont pâtes (assez) et sel (sans quantité) déjà là.
    expect(find.text('4 articles à acheter'), findsOneWidget);
    expect(find.textContaining('il manque 300 g'), findsOneWidget);
    final pates = tester.widget<CheckboxListTile>(
        find.byKey(ValueKey('course-${normalize('Pâtes')}')));
    expect(pates.value, isTrue);
    expect(pates.onChanged, isNull);
  });

  testWidgets('créer une recette, la mettre dans l\'agenda, voir les courses',
      (tester) async {
    phoneSize(tester);
    final store = await restart({});
    await tester.pumpWidget(MesRepasApp(store: store));
    await tester.pumpAndSettle();
    expect(find.text('Agenda des repas'), findsOneWidget);

    // Onglet Recettes → nouvelle recette
    await tester.tap(find.text('Recettes'));
    await tester.pumpAndSettle();
    expect(find.text('Pâtes bolognaise'), findsOneWidget);
    await tester.tap(find.text('Nouvelle recette'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('nom-recette')), 'Purée');
    final nom = find.byKey(const ValueKey('ingredient-nom'));
    final qte = find.byKey(const ValueKey('ingredient-quantite'));
    final valider = find.byKey(const ValueKey('ingredient-valider'));
    final annuler = find.byKey(const ValueKey('ingredient-annuler'));
    // ✓ ajoute l'ingrédient
    await tester.enterText(nom, 'Pommes de terre');
    await tester.enterText(qte, '1 kg');
    await tester.tap(valider);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('ingredient-ligne-0')), findsOneWidget);
    // ✕ annule la saisie
    await tester.enterText(nom, 'Erreur');
    await tester.tap(annuler);
    await tester.pumpAndSettle();
    expect(find.text('Erreur'), findsNothing);
    expect(find.byKey(const ValueKey('ingredient-ligne-1')), findsNothing);
    // Écrit sans ✓ : gardé quand même à l'enregistrement
    await tester.enterText(nom, 'Beurre');
    await tester.tap(find.byKey(const ValueKey('enregistrer')));
    await tester.pumpAndSettle();
    expect(find.text('Purée'), findsOneWidget);

    // Voir la fiche
    await tester.tap(find.text('Purée'));
    await tester.pumpAndSettle();
    expect(find.text('Pommes de terre'), findsOneWidget);
    expect(find.text('1 kg'), findsOneWidget);
    Navigator.of(tester.element(find.text('Pommes de terre'))).pop();
    await tester.pumpAndSettle();

    // Agenda : aujourd'hui, soir → Purée
    await tester.tap(find.text('Agenda'));
    await tester.pumpAndSettle();
    final today = dayKey(DateTime.now());
    final addBtn = find.byKey(ValueKey('ajouter-$today-soir'));
    // La liste ne construit que les jours visibles : on descend jusqu'à aujourd'hui.
    await tester.dragUntilVisible(addBtn, find.byType(ListView).first, const Offset(0, -150));
    await tester.ensureVisible(addBtn);
    await tester.pumpAndSettle();
    await tester.tap(addBtn);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, 'Purée'));
    await tester.pumpAndSettle();
    expect(store.mealsFor(DateTime.now(), Slot.soir).single.name, 'Purée');

    // Toucher le repas ouvre la recette
    await tester.tap(find.widgetWithText(InputChip, 'Purée'));
    await tester.pumpAndSettle();
    expect(find.text('Ingrédients'), findsOneWidget);
    Navigator.of(tester.element(find.text('Ingrédients'))).pop();
    await tester.pumpAndSettle();

    // Courses
    await tester.tap(find.text('Courses'));
    await tester.pumpAndSettle();
    expect(find.text('Pommes de terre'), findsOneWidget);
    expect(find.text('Beurre'), findsOneWidget);
    expect(find.text('2 articles à acheter'), findsOneWidget);
    await tester.tap(find.text('Beurre'));
    await tester.pumpAndSettle();
    expect(find.text('1 article à acheter'), findsOneWidget);

    // Vue par jour : jour → recette → ingrédients (dépliés au toucher)
    await tester.tap(find.text('Par jour'));
    await tester.pumpAndSettle();
    expect(find.text(dayTitle(DateTime.now())), findsOneWidget);
    expect(find.text('Soir · 1/2 à acheter'), findsOneWidget);
    expect(find.text('Pommes de terre'), findsNothing);
    await tester.tap(find.text('Purée'));
    await tester.pumpAndSettle();
    expect(find.text('Pommes de terre'), findsOneWidget);
    await tester.tap(find.text('Pommes de terre'));
    await tester.pumpAndSettle();
    expect(find.text('Soir · tout est prêt'), findsOneWidget);
    expect(find.text('Tout est prêt 👍'), findsOneWidget);

    // Version visible dans le menu
    await tester.tap(find.byTooltip('Menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Version de l\'app'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Version $appVersion'), findsOneWidget);
  });
}
