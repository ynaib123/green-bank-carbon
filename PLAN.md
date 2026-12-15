# Suivi du projet — Green Bank Carbon

Dernière mise à jour : 15 décembre 2026
Branche de travail : `feature/carbon-auth-and-mobile-flow`

## Légende

- `[x]` terminé et vérifié
- `[~]` commencé, mais incomplet ou non validé de bout en bout
- `[ ]` à faire

Ce suivi distingue l’existence du code de sa validation réelle. Une étape qui n’a
pas de test ou de démonstration complète reste « en cours ».

## Phase 1 — Préparation

- [x] **T001** Dépôt Git commun existant réutilisé : `ynaib123/green-bank-carbon`.
- [~] **T002** Fichiers d’environnement d’exemple et gestion des secrets ajoutés ; vérifier les secrets historiques avant publication.
- [~] **T003** Flutter/Dart et Java de la machine vérifiés ; le projet compile avec Docker/JDK 17 mais le JDK local est Java 25.
- [x] **T004** Image backend construite et démarrée dans Docker Compose ; PostgreSQL healthy et API `/actuator/health` UP.

## Phase 2 — Fondations backend

- [x] **T005** Modèle utilisateur, activité, catégorie, facteur carbone et défi vérifié au démarrage PostgreSQL.
- [x] **T006** Relations JPA chargées sans erreur au démarrage réel avec PostgreSQL.
- [x] **T007** Migration Flyway V1 validée et appliquée sur PostgreSQL 16.
- [~] **T008** Catégories et facteurs Maroc de démonstration initialisés ; ajouter des utilisateurs et défis démo.
- [x] **T009** Spring Security, BCrypt et validation JWT stateless configurés et testés.
- [~] **T010** Inscription, connexion et déconnexion côté client présentes ; renouvellement/révocation de token non implémentés.
- [x] **T011** Rôles `USER` et `ADMIN` ; accès admin et refus d’un utilisateur testés.
- [x] **T012** DTO, services et repositories présents pour les domaines commencés.
- [x] **T013** Validation Bean Validation et gestion centralisée de plusieurs erreurs présentes.

## Phase 3 — US1 : comptes et sessions

- [x] **T014** Profil authentifié `GET /api/auth/me` implémenté.
- [x] **T015** Formulaires Flutter d’inscription et de connexion implémentés.
- [x] **T016** Jeton sauvegardé avec `flutter_secure_storage` et transmis à l’API.
- [ ] **T017** Navigation GoRouter et routes Flutter protégées à ajouter.
- [x] **T018** Les activités sont identifiées par le sujet JWT, pas par un `userId` envoyé par l’application.

## Phase 4 — US2 : activités et tableau de bord

- [x] **T019** API activités : création, lecture, modification, suppression, filtre catégorie, pagination et tri ; CRUD testé sur PostgreSQL.
- [x] **T020** Facteurs carbone configurables en base ; émissions enregistrées avec l’activité pour garder l’historique.
- [x] **T021** Résumé mensuel par utilisateur testé avec une activité persistée dans PostgreSQL.
- [~] **T022** Flutter sait ajouter et consulter ; modifier/supprimer les activités restent à faire.
- [ ] **T023** Graphiques et ventilation par catégorie à ajouter.
- [x] **T024** Validation de saisie et erreurs API visibles dans Flutter.

## Phase 5 — US3 : défis

- [x] **T025** CRUD des défis réservé à l’administrateur.
- [~] **T026** Inscription, anti-doublon et progression carbone implémentés ; tester sur PostgreSQL.
- [ ] **T027** Écrans Flutter de défis et de progression à ajouter.

## Phase 6 — US4 : fonctionnalité avancée

- [ ] **T028** Stockage local hors-ligne à ajouter.
- [ ] **T029** File de synchronisation hors-ligne à ajouter.
- [ ] **T030** Idempotence de synchronisation à concevoir et tester.
- [ ] **T031** États de synchronisation visibles dans l’interface à ajouter.

## Phase 7 — Administration et documentation

- [ ] **T032** Écrans d’administration Flutter pour catégories, facteurs, utilisateurs et défis.
- [x] **T033** Swagger/OpenAPI vérifié ; `/swagger-ui/index.html` retourne HTTP 200.
- [x] **T034** Collection Postman exportée dans `postman/green-bank-carbon.postman_collection.json`.
- [~] **T035** README de lancement présent ; compléter comptes de test, endpoints, commandes et capture d’écran.

## Phase 8 — Tests et livrables

- [~] **T036** 19 tests backend passent ; parcours PostgreSQL réel validé, tests d’intégration automatisés des défis restent à ajouter.
- [x] **T037** 9 tests Flutter API/auth/widgets passent ; `flutter analyze` sans erreur.
- [~] **T038** Build APK tenté, mais Android SDK n’est pas configuré dans l’environnement.
- [ ] **T039** Rapport de 15 à 25 pages.
- [ ] **T040** Vidéo de démonstration de 3 à 5 minutes et captures de secours.
- [ ] **T041** Support de soutenance et répartition finale des contributions.

## Résultats de validation connus

- Flutter : tests widgets, API et authentification passés lors de la dernière exécution ; `flutter analyze` sans erreur.
- Backend : `.\mvnw.cmd -q clean test` passé (19 tests), incluant le refus sans JWT et l’accès admin.
- PostgreSQL/API : inscription, login, profil, CRUD d’activité, dashboard, refus HTTP 401 et Swagger testés avec une vraie base PostgreSQL.
- Collection Postman : parcours d’authentification, activités, tableau de bord et défis ajoutés.
- Android : `flutter build apk` échoue car aucun Android SDK n’est configuré.
- Docker : image Java 17 démarrée avec PostgreSQL 16 ; healthcheck et parcours inscription/création/dashboard/suppression validés.
- Rapport de validation d’exécution : `docs/runtime-validation-report.md`.

## Organisation des dossiers

```text
backend/transaction-service/  API Spring Boot, migrations, tests, Dockerfile
infra/                        Docker Compose et services locaux
mobile/greenbank_mobile/      Application Flutter et tests
web/                          Interface web existante, conservée séparément
docs/                         Rapport et documentation de projet à produire
postman/                      Collection API
```

Ne pas supprimer `web/` : c’est un module déjà présent dans le dépôt et son
périmètre doit être vérifié avant toute réorganisation destructive.
