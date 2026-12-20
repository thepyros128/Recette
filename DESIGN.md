# Mes repas — design

- Material 3, couleur de base orange `#E65100` (`ColorScheme.fromSeed`), mode clair et sombre automatiques.
- Barre du bas `NavigationBar` à 3 onglets : Agenda, Recettes, Courses.
- Barre de semaine (‹ dates ›) en haut de l'Agenda et des Courses, fond `surfaceContainer` ; toucher les dates revient à la semaine en cours.
- Jour = `Card` ; le jour courant en `primaryContainer`. Lignes Matin / Midi / Soir : libellé 52 px gris, repas en `InputChip` (toucher = recette, croix = retirer), bouton ⊕ à droite.
- Recettes : `ListTile` avec avatar icône, titre, nombre d'ingrédients ; bouton flottant « Nouvelle recette ».
- Fiche recette : titres `titleLarge`, ingrédients en liste avec quantité en couleur primaire à droite, préparation en `bodyLarge` interligne 1,5.
- Courses : `CheckboxListTile`, case à gauche, article coché barré et grisé, cochés en bas.
- Textes en français ; textes en hébreu affichés de droite à gauche automatiquement (`AutoDirText`).
- Icône : assiette crème + couverts blancs sur fond orange.
