# Rapport de validation d’exécution

**Cible :** Green Bank Carbon
**Date :** 15 décembre 2026
**Périmètre :** API Spring Boot, PostgreSQL, application Flutter

## Résumé

| Vérification | Résultat | Preuve |
|---|---|---|
| Démarrage backend | PASS | Spring Boot 3.5.9 ; image Java 17 sous Docker ; health endpoint `UP` |
| PostgreSQL réel | PASS | PostgreSQL 16 sous Docker ; connexion JPA active |
| Migration | PASS | Flyway a validé et appliqué la migration V1 |
| Parcours API | PASS | Inscription, connexion, profil, création/lecture/modification/suppression d’activité |
| Sécurité API | PASS | Une requête d’activité sans jeton retourne HTTP 401 |
| Tableau de bord | PASS | L’activité persistée est incluse dans le total |
| Swagger | PASS | `/swagger-ui/index.html` retourne HTTP 200 |
| Tests backend | PASS | 19 tests, 0 échec, 0 erreur, 0 ignoré |
| Tests Flutter | PASS | 9 tests, tous réussis |
| Analyse Flutter | PASS | `flutter analyze` : aucune erreur |
| APK Android | NON VALIDÉ | Android SDK non configuré sur la machine |

**Verdict global : PASS pour les parcours API et les tests disponibles.**
L’exécution sur appareil Android et les fonctionnalités explicitement restantes
du [plan du projet](../PLAN.md) ne sont pas couvertes par ce verdict.

## Environnement et commandes

- Backend : `backend/transaction-service`, Spring Boot 3.5.9, Java local 25.
- Base : PostgreSQL 16 dans Docker Compose.
- Mobile : Flutter 3.47.8 / Dart 3.13.7.
- Tests backend :

  ```powershell
  .\mvnw.cmd -q clean test
  ```

- Tests et analyse mobile :

  ```powershell
  flutter test
  flutter analyze
  ```

- La compilation de l’image Docker a été exécutée avec Java 17.
- Le parcours inscription, création d’activité, lecture du tableau de bord et
  suppression a aussi été rejoué contre l’image Docker finale.
- Les valeurs de validation de la base et du jeton étaient temporaires et
  limitées au processus local ; aucun secret n’est inclus dans le dépôt.

## Parcours API exécuté

1. Créer un compte avec une adresse unique et un mot de passe de test.
2. Se connecter et obtenir un JWT.
3. Lire le profil authentifié avec `GET /api/auth/me`.
4. Créer une activité `GROCERIES` en MAD.
5. Relire la liste paginée et vérifier que l’activité est persistée.
6. Vérifier que le tableau de bord inclut l’activité.
7. Modifier son montant puis vérifier la réponse.
8. Supprimer l’activité.
9. Vérifier que l’accès aux activités sans JWT est refusé avec HTTP 401.
10. Ouvrir l’interface Swagger.

Une première exécution a révélé deux défauts qui ont été corrigés avant le
résultat PASS : le mapping JPA de deux colonnes partagées et l’absence de
transaction sur la suppression dérivée. Le parcours complet a ensuite réussi.

## Résultats automatisés

Les 19 tests backend sont répartis en 5 classes : authentification (4),
services d’activités (5), contrôleur activités (7), droits de référence (2) et
contexte d’application (1). Les tests Flutter couvrent l’authentification,
l’API carbone et les widgets du tableau de bord.

Les tests des rôles confirment qu’un utilisateur `USER` ne peut pas créer une
catégorie et qu’un administrateur `ADMIN` le peut. Le parcours d’intégration
réel n’a pas créé de compte administrateur.

## Limites restant à vérifier

- L’application Android n’a pas été construite ni exécutée sur émulateur : SDK
  Android absent.
- La révocation/rotation des JWT et le mode hors-ligne ne sont pas implémentés.
- Les écrans mobile de modification/suppression, graphiques, défis et
  administration restent à réaliser.
- L’intégration réelle PostgreSQL des parcours défis et des changements de
  rôles n’a pas encore de test automatisé dédié.
- Les facteurs carbone de démonstration doivent être remplacés ou sourcés.
