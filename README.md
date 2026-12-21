# Mes repas — weekly meal planner

*[Version française](README.fr.md)*

**Mes repas** ("My meals") is an offline Android app, built with Flutter, to plan the
week's meals, keep your recipes, and get the shopping list automatically.
The interface is in French.

No account, no cloud, no ads: everything stays on the phone. The app does not even
request the Internet permission.

## How it works

The app has four tabs.

### 1. Agenda
- Shows one week (Sunday to Saturday by default, or Monday to Sunday from the ⋮ menu).
- Each day has three slots: **Matin** (breakfast), **Midi** (lunch), **Soir** (dinner).
- Tap ⊕ on a slot to pick a recipe, or create a new one on the spot.
- Tap a planned meal to open its recipe; tap its ✕ to remove it from the day.
- Use ‹ › to change week; tap the dates to come back to the current week.

### 2. Recettes (recipes)
- Each recipe has a name, a list of ingredients with optional quantities
  (e.g. `500 g`, `1 jar`, `a pinch`) and optional preparation steps.
- Ingredients are typed in one line and confirmed with ✓ (or cancelled with ✕),
  then they can be edited or deleted.
- An example recipe, *Pâtes bolognaise*, is added on first launch.

### 3. Ingrédients (what you already have at home)
- List what is in your kitchen, with or without a quantity.
- Add a photo of each ingredient, from the camera or the gallery.
- Name suggestions come from the ingredients used in your recipes, so the names match.

### 4. Courses (shopping list)
- Built automatically from every meal planned in the selected week.
- **Tout** view: each ingredient appears once, with the recipes that need it and the
  total quantity. Units are added up and converted (`500 g` + `1 kg` = `1,5 kg`,
  `50 cl` + `250 ml` = `750 ml`).
- **Par jour** view: day → meal → ingredients, collapsed until you tap a meal.
- Tick what you have bought. Anything covered by the **Ingrédients** tab is ticked
  automatically; if you don't have enough, the app shows how much is missing
  (e.g. "at home: 300 g · missing 700 g").

The app version is shown in the ⋮ menu → *Version de l'app*.

## Privacy and security

- Data is stored only in the app's private storage (SharedPreferences + a private
  `photos` folder). Android cloud backup is disabled.
- No network access, no analytics, no third-party services.
- The app only deletes photos it created itself, inside its own folder.
- CI actions are pinned to exact commits.

## Project structure

```
lib/
  main.dart                 app entry point, theme, French locale
  models.dart               Recipe, Ingredient, Slot, ShoppingItem
  store.dart                all data, saving, shopping list and quantity maths
  dates.dart                week and French date helpers
  photos.dart               camera / gallery photos
  screens/                  one file per screen
  widgets/                  week bar, right-to-left text helper (Hebrew)
test/widget_test.dart       unit and widget tests
tool/patch_android.py       adjusts the generated android/ folder
tool/make_icon.py           generates the launcher icon
.github/workflows/build.yml builds and tests the APK on every push
```

## Build it yourself

You need [Flutter](https://docs.flutter.dev/get-started/install) (stable channel) and
the Android SDK (installed with Android Studio).

```bash
flutter create --org com.sam --project-name mes_repas --platforms android .
python3 tool/patch_android.py
flutter pub get
flutter test
flutter build apk --release
```

The APK is in `build/app/outputs/flutter-apk/app-release.apk`. It is signed with a
debug key: to publish it, sign it with your own key (`apksigner`) and always keep the
same key so updates can be installed.

To try it on a phone connected by USB (developer mode on): `flutter run`.

## Licence

Personal project, shared to show my work. Feel free to read the code and build it for
yourself.
