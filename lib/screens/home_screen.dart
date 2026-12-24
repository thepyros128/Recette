import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../export.dart';
import '../store.dart';
import '../version.dart';
import 'agenda_screen.dart';
import 'pantry_screen.dart';
import 'recipe_edit_screen.dart';
import 'recipes_screen.dart';
import 'shopping_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.store});

  final MealStore store;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tab = 0;

  static const _titles = [
    'Agenda des repas',
    'Mes recettes',
    'Ingrédients à la maison',
    'Courses',
  ];

  /// Copie toutes les données dans le presse-papiers, pour les reprendre ailleurs.
  Future<void> _export() async {
    final e = buildExport(widget.store);
    final messenger = ScaffoldMessenger.of(context);
    String msg;
    try {
      await Clipboard.setData(ClipboardData(text: e.text));
      msg = 'Copié ! Ouvre l\'autre application et touche « Coller ».';
      if (e.skipped > 0) msg += ' (${e.skipped} photo(s) non incluse(s))';
    } catch (_) {
      msg = 'La copie a échoué. Rien n\'a été modifié.';
    }
    messenger.showSnackBar(SnackBar(content: Text(msg), duration: const Duration(seconds: 6)));
  }

  void _showVersion() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.restaurant_menu),
        title: const Text('Mes repas'),
        content: Text('Version $appVersion\n\n'
            'Agenda des repas, recettes et liste de courses.\n'
            'Tout reste sur ce téléphone (hors ligne).'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('OK')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_tab]),
        actions: [
          ListenableBuilder(
            listenable: store,
            builder: (context, _) => PopupMenuButton<String>(
              tooltip: 'Menu',
              onSelected: (v) {
                if (v == 'lundi') store.setMondayFirst(!store.mondayFirst);
                if (v == 'version') _showVersion();
                if (v == 'export') _export();
              },
              itemBuilder: (_) => [
                CheckedPopupMenuItem(
                  value: 'lundi',
                  checked: store.mondayFirst,
                  child: const Text('Semaine à partir du lundi'),
                ),
                const PopupMenuItem(
                  value: 'export',
                  child: ListTile(
                    leading: Icon(Icons.ios_share),
                    title: Text('Exporter'),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
                const PopupMenuItem(
                  value: 'version',
                  child: ListTile(
                    leading: Icon(Icons.info_outline),
                    title: Text('Version de l\'app'),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: IndexedStack(
        index: _tab,
        children: [
          AgendaScreen(store: store),
          RecipesScreen(store: store),
          PantryScreen(store: store),
          ShoppingScreen(store: store),
        ],
      ),
      floatingActionButton: _tab == 1
          ? FloatingActionButton.extended(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<String>(
                    builder: (_) => RecipeEditScreen(store: store)),
              ),
              icon: const Icon(Icons.add),
              label: const Text('Nouvelle recette'),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.calendar_month_outlined),
              selectedIcon: Icon(Icons.calendar_month),
              label: 'Agenda'),
          NavigationDestination(
              icon: Icon(Icons.menu_book_outlined),
              selectedIcon: Icon(Icons.menu_book),
              label: 'Recettes'),
          NavigationDestination(
              icon: Icon(Icons.kitchen_outlined),
              selectedIcon: Icon(Icons.kitchen),
              label: 'Ingrédients'),
          NavigationDestination(
              icon: Icon(Icons.shopping_cart_outlined),
              selectedIcon: Icon(Icons.shopping_cart),
              label: 'Courses'),
        ],
      ),
    );
  }
}
