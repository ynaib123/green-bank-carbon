# Rapport de validation d’exécution

**Projet :** Green Bank Carbon
**Mise à jour :** 16 décembre 2026
**Périmètre :** API Spring Boot, PostgreSQL, application Flutter Web et tests

## Résultats

| Vérification | Résultat | Preuve |
|---|---|---|
| Tests backend | PASS | 31 tests, 0 échec, 0 erreur; Maven a terminé avec le code 0 |
| PostgreSQL d’intégration | PASS | Testcontainers PostgreSQL 16; migrations Flyway V1, V2 et V3 appliquées |
| Tests Flutter | PASS | 29 tests, dont cache chiffré, file d’attente hors-ligne, API, filtres et pagination |
| Analyse Flutter | PASS | `flutter analyze` : aucune anomalie |
| Build Flutter Web | PASS | `flutter build web` terminé avec succès pour Chrome |
| API Docker locale | PASS | `GET /actuator/health` retourne `UP` |
| Android | NON VALIDÉ | Android SDK non configuré; aucun APK ni lancement émulateur vérifié |
| Parcours Chrome authentifié | PASS | Compte fictif temporaire, connexion, création d’activité et tableau de bord; données ensuite supprimées |
| Vidéo de démonstration | PARTIEL | WebM de 24,7 s; parcours court vérifié, mais la vidéo exigée de 3 à 5 minutes reste à enregistrer |

Les avertissements du build Web concernent le dry run WebAssembly de
`flutter_secure_storage_web`. Ils n’ont pas empêché le build Web standard.

## Environnement et commandes

- Backend : Spring Boot 3.5.9; image locale Java 17.
- Base : PostgreSQL 16 sous Docker Compose et Testcontainers.
- Flutter/Dart : Flutter 3.47.8 / Dart 3.13.7.
- Tests backend, depuis `backend` :

  ```powershell
  .\mvnw.cmd -q clean test
  ```

- Tests et analyse mobile, depuis `mobile` :

  ```powershell
  flutter test
  flutter analyze
  flutter build web
  ```

La compilation Web standard a réussi. Le build WASM n’est pas un objectif
validé et les avertissements associés restent affichés.

## Couverture observée

Les tests backend couvrent l’authentification, les contrôleurs, les autorisations,
les services et l’intégration des défis/idempotence avec PostgreSQL. Les tests
Flutter couvrent l’authentification, les contrats API, le cache local chiffré,
les créations/modifications/suppressions en attente, la recherche/filtrage/
pagination des activités, les défis et les vues d’administration.

Un premier test navigateur avec identifiants fictifs a reçu HTTP 401, comme
attendu. Après autorisation, un compte `example.test` et une activité temporaire
ont été créés dans la base Docker locale pour vérifier le vrai parcours Chrome.
La vidéo a montré la connexion, la création et la mise à jour du tableau de bord.
Le compte, l’activité, la clé de cache locale et la base Hive dédiée ont ensuite
été supprimés. Aucun compte personnel ni mot de passe réel n’a été utilisé.

## Note sur la base locale

Le volume PostgreSQL existant avait été initialisé sous le rôle `green`, tandis
que l’application est désormais configurée sous `greenbank`. Flyway V2 ne
pouvait donc pas modifier `transactions`. Pour rétablir la compatibilité dans
cette base locale, seul le propriétaire de `transactions` a été transféré à
`greenbank`; aucune ligne n’a été modifiée. Le backend a ensuite appliqué V2 et
le healthcheck a répondu `UP`. Une base neuve doit être initialisée avec un
nom de rôle cohérent et ne nécessite pas cette correction manuelle.

## Limites restantes

- Aucun APK Android ni exécution sur émulateur n’a été validé; les commandes
  reproductibles sont documentées dans le README.
- La vidéo est une démonstration courte de 24,7 secondes; elle ne remplace pas
  la vidéo de soutenance de 3 à 5 minutes exigée.
- Le JWT n’est pas révoqué côté serveur lors de la déconnexion; rotation et
  renouvellement restent à définir.
- Les facteurs carbone de démonstration doivent être sourcés et accompagnés
  de leurs hypothèses avant un usage externe.
- La liste administrateur des utilisateurs est en lecture seule.

Le rapport de projet imprimable est dans
[rapport-projet.pdf](rapport-projet.pdf), avec sa source
[rapport-projet.html](rapport-projet.html); le support de soutenance est dans
[soutenance.pdf](soutenance.pdf) et [soutenance.html](soutenance.html). Le suivi détaillé est dans [PLAN.md](../PLAN.md).
