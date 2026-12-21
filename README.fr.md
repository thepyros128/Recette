# Mes repas

*[English version](README.md)*

Application Android (Flutter) pour organiser les repas de la semaine, hors ligne.

- **Agenda** : pour chaque jour, ce qu'on mange le matin, le midi et le soir. Toucher un repas ouvre sa recette.
- **Recettes** : chaque plat avec ses ingrédients (et quantités) et sa préparation.
- **Courses** : la liste de tous les ingrédients nécessaires pour les repas de la semaine, regroupés et additionnés, à cocher.

Les données restent sur le téléphone, sans compte ni connexion.

## Compiler l'application

Il faut [Flutter](https://docs.flutter.dev/get-started/install) (canal stable) et le SDK Android.

```bash
flutter create --org com.sam --project-name mes_repas --platforms android .
python3 tool/patch_android.py
flutter pub get
flutter test
flutter build apk --release
```

L'APK se trouve dans `build/app/outputs/flutter-apk/app-release.apk`.
Pour une vraie publication, signe-le avec ta propre clé (`apksigner`), et garde
toujours la même clé pour pouvoir installer les mises à jour.
