# Green Bank Carbon

Application Flutter de suivi d’activités et d’émissions carbone, reliée à une
API REST Spring Boot et PostgreSQL. L’API propose une authentification JWT,
des rôles `USER`/`ADMIN`, des activités carbone, des catégories, des facteurs,
un tableau de bord et des défis.

## Organisation

- `backend/transaction-service/` : API Java/Spring Boot, migrations Flyway et tests.
- `mobile/greenbank_mobile/` : application Flutter Android.
- `infra/` : Docker Compose pour PostgreSQL et l’API.
- `web/` : module web historique conservé ; son périmètre n’est pas encore migré.
- `PLAN.md` : état détaillé des étapes terminées, en cours et à faire.
- `postman/` : collection des appels API de démonstration.

## Lancement local avec Docker

1. Copier `.env.example` vers `.env` à la racine et définir `DATABASE_USERNAME`
   ainsi que le secret JWT (aléatoire, au moins 32 octets).
2. Créer `secrets/database_password.txt` avec un mot de passe PostgreSQL
   aléatoire. Le fichier est ignoré par Git.
3. Démarrer PostgreSQL et l’API :

   ```sh
   docker compose --env-file .env -f infra/docker-compose.yml up --build
   ```

4. API : `http://localhost:8081`; santé : `http://localhost:8081/actuator/health`.
   Swagger : `http://localhost:8081/swagger-ui/index.html`.

   La collection `postman/green-bank-carbon.postman_collection.json` contient les
   requêtes d’inscription, connexion, profil, activités, tableau de bord et défis.
   L’appel `Login` stocke automatiquement le jeton pour les autres requêtes.

Pour créer/promouvoir le compte administrateur au démarrage, définir
`APP_ADMIN_EMAIL` et `APP_ADMIN_PASSWORD` dans `.env`. Le mot de passe admin doit
contenir de 10 à 72 caractères. Aucun compte de test ni mot de passe par défaut
n’est créé.

Arrêt des conteneurs :

```sh
docker compose --env-file .env -f infra/docker-compose.yml down
```

## Lancer le mobile

Depuis `mobile/greenbank_mobile` :

```sh
flutter pub get
flutter run
```

L’URL de l’API est choisie automatiquement : `http://10.0.2.2:8081` sur
l’émulateur Android, `http://localhost:8081` sur Windows et les navigateurs.
Pour un téléphone physique, fournir l’adresse IP locale de la machine :

```sh
flutter run --dart-define=CARBON_API_BASE_URL=http://192.168.1.10:8081
```

## Tests

Backend, depuis `backend/transaction-service` :

```sh
./mvnw test
```

Sous Windows PowerShell, utiliser `.\mvnw.cmd test`.

Mobile, depuis `mobile/greenbank_mobile` :

```sh
flutter test
flutter analyze
```

Le build APK requiert Android SDK configuré. Le suivi des jalons et limites
connues est dans [PLAN.md](PLAN.md).

## Limites de la version actuelle

- Les facteurs de démonstration sont des estimations simplifiées en kg CO₂e par
  MAD et doivent être remplacés/cités à partir de sources reconnues avant
  présentation.
- Le JWT est stateless avec une durée d’une heure ; le bouton de déconnexion
  supprime le jeton du stockage mobile, mais l’API ne révoque pas un jeton déjà
  copié.
- Le mode hors-ligne, les écrans de défis/administration et le rapport final
  figurent encore parmi les étapes à terminer.
