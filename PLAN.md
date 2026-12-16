# Suivi du projet — Green Bank Carbon

Dernière mise à jour : 16 décembre 2026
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
- [x] **T004** Image backend construite et démarrée dans Docker Compose ; PostgreSQL healthy et API `/actuator/health` UP. Le volume local avait conservé l’ancien propriétaire de la table `transactions`; son propriétaire a été transféré au rôle configuré `greenbank` pour permettre Flyway V2.

## Phase 2 — Fondations backend

- [x] **T005** Modèle utilisateur, activité, catégorie, facteur carbone et défi vérifié au démarrage PostgreSQL.
- [x] **T006** Relations JPA chargées sans erreur au démarrage réel avec PostgreSQL.
- [x] **T007** Migrations Flyway V1 à V3 validées et appliquées sur PostgreSQL 16 (Testcontainers et base locale).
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
- [x] **T017** Navigation GoRouter pour les onglets; `AuthGate` protège les écrans authentifiés.
- [x] **T018** Les activités sont identifiées par le sujet JWT, pas par un `userId` envoyé par l’application.

## Phase 4 — US2 : activités et tableau de bord

- [x] **T019** API activités : CRUD, recherche textuelle, filtre catégorie, pagination et tri; écran Flutter expose recherche, filtre et pagination.
- [x] **T020** Facteurs carbone configurables en base ; émissions enregistrées avec l’activité pour garder l’historique.
- [x] **T021** Résumé mensuel par utilisateur testé avec une activité persistée dans PostgreSQL.
- [x] **T022** Flutter permet d’ajouter, consulter, modifier et supprimer les activités, avec confirmation avant suppression.
- [x] **T023** Tableau de bord Flutter avec évolution sur 7 jours et répartition mensuelle des émissions par catégorie.
- [x] **T024** Validation de saisie et erreurs API visibles dans Flutter.

## Phase 5 — US3 : défis

- [x] **T025** CRUD des défis réservé à l’administrateur.
- [x] **T026** Inscription, anti-doublon et progression carbone implémentés ; test d’intégration PostgreSQL Testcontainers réussi.
- [x] **T027** Écran Flutter des défis actifs, inscription et suivi du budget carbone par défi.

## Phase 6 — US4 : fonctionnalité avancée

- [x] **T028** Cache Hive chiffré par utilisateur; clé conservée dans le stockage sécurisé.
- [x] **T029** File d’attente des créations, modifications et suppressions; synchronisation au retour du réseau.
- [x] **T030** Clé idempotente côté client et index unique côté API; reprises testées.
- [x] **T031** États d’attente/synchronisation visibles dans l’interface.

## Phase 7 — Administration et documentation

- [~] **T032** Écrans d’administration pour catégories, facteurs et défis; comptes consultables en lecture seule.
- [x] **T033** Swagger/OpenAPI vérifié ; `/swagger-ui/index.html` retourne HTTP 200.
- [x] **T034** Collection Postman exportée dans `postman/green-bank-carbon.postman_collection.json`.
- [x] **T035** README de lancement, configuration admin, endpoints, mode hors-ligne, administration et commandes mis à jour.

## Phase 8 — Tests et livrables

- [x] **T036** 31 tests backend passent, dont l’intégration PostgreSQL Testcontainers pour les défis, la recherche, migrations et reprises idempotentes.
- [x] **T037** 29 tests Flutter passent; `flutter analyze` sans erreur et `flutter build web` réussi (avertissements WASM non bloquants).
- [~] **T038** Instructions détaillées de build APK documentées; build non exécuté car Android SDK absent.
- [x] **T039** Rapport de 15 pages créé en HTML imprimable et exporté en PDF.
- [~] **T040** Vidéo WebM de 24,7 s enregistrée et script conservé dans les artefacts de session; plus courte que les 3–5 min initialement prévues.
- [x] **T041** Support HTML/PDF de 13 diapositives créé; répartition des tâches renseignée pour Youssef Naib, Oussama Lamzily, Abdellah Berakkouch et Zaidan Abdelhalim.

## Phase 9 — Expérience utilisateur

- [x] **T042** Refonte responsive Material 3, animations de navigation/progression et écrans d’authentification modernisés.

## Résultats de validation connus

- Flutter : 29 tests API/auth/cache/widgets passent ; `flutter analyze` sans erreur ; `flutter build web` réussi pour Chrome.
- Backend : `.\mvnw.cmd -q test` passé (31 tests) avec la migration V3 et les tests de recherche, incluant le refus sans JWT, l’accès admin et les migrations sur Testcontainers.
- PostgreSQL/API : inscription, login, profil, CRUD d’activité, dashboard, refus HTTP 401 et Swagger testés avec une vraie base PostgreSQL.
- Collection Postman : parcours d’authentification, activités, tableau de bord et défis ajoutés.
- Recherche activités : paramètres `search` et `category`, pagination côté API et interface; filtrage local disponible hors-ligne.
- Intégrité SQL : migration V3 ajoute les clés étrangères des utilisateurs et catégories vers les activités et participations.
- Android : `flutter build apk` n’a pas été validé car aucun Android SDK n’est configuré; commandes de génération ajoutées au README.
- Docker : image Java 17 démarrée avec PostgreSQL 16 ; healthcheck API UP. La base locale préexistante a nécessité un ajustement ciblé de propriétaire de table avant l’application de V2.
- Rapport de validation d’exécution : `docs/runtime-validation-report.md`.

## Organisation des dossiers

```text
backend/                      API Spring Boot, migrations, tests, Dockerfile
docker-compose.yml            Orchestration PostgreSQL et API Spring Boot
mobile/                       Application Flutter et tests
docs/                         Rapport et documentation de projet à produire
postman/                      Collection API
```
