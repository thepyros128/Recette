# Mes repas — notes pour Claude

App Flutter hors ligne, sans Firebase ni compte, indépendante des autres apps de Sam.
Quatre onglets : Agenda (matin / midi / soir par jour), Recettes (ingrédients +
préparation), Ingrédients (stock à la maison, champ `pantry`), Courses (ingrédients
de la semaine ; ce qui est couvert par le stock est coché tout seul).

Données : un JSON dans SharedPreferences (clé `mes_repas_data_v1`, champ `format: 1`).
Ne jamais changer cette clé ni le format sans migration (sinon Sam perd ses recettes).
- La recette exemple « Pâtes bolognaise » n'est créée que si la clé n'existe pas encore.
- Agenda : `"AAAA-MM-JJ|matin|midi|soir"` → liste d'identifiants de recettes.
- Cases cochées des courses : `"début de semaine|ingrédient normalisé"`.
- `android/` est généré dans la CI puis adapté par `tool/patch_android.py`.
- Icône : `python3 tool/make_icon.py icon/res`.
- Signature : APK compilé par la CI puis re-signé hors GitHub avec la clé release de
  cette app (mes-repas-release.jks, alias `mesrepas`, gardée par Sam) ; toujours la même clé, sinon la mise à jour sur le téléphone échoue.
- Incrémenter `version:` dans pubspec.yaml ET `lib/version.dart` à chaque version.

## Leçons apprises
- Pas de SDK Android dans l'espace de travail cloud → compiler via GitHub Actions.
- Une session ne peut pas créer de dépôt GitHub → Sam crée le dépôt vide, puis on le rattache.
- La session ne peut pas écrire les secrets GitHub Actions → la CI publie l'APK à re-signer + apksigner.jar ; signature faite hors GitHub.
- upload-artifact échoue → publier via la release `latest-apk`, télécharger par l'API REST des assets.
- `tester.pageBack()` ne marche plus (Flutter ≥ 3.47) → fermer l'écran avec `Navigator.pop`.
- Toujours afficher la version de l'app (menu ⋮ → Version) ; un test vérifie qu'elle correspond à pubspec.yaml.
- Le lint Android plante avec Java 17 sur image_picker (`List.removeLast`) → la CI compile avec Java 21.
- Sécurité : actions GitHub épinglées par SHA ; deletePhoto ne supprime que des .jpg du dossier photos de l'app ; l'app n'a pas la permission INTERNET (garder ainsi).
