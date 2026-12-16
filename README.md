# Green Bank Carbon

Application Flutter de suivi d’activités et d’émissions carbone, reliée à une
API REST Spring Boot et PostgreSQL. L’API propose une authentification JWT,
des rôles `USER`/`ADMIN`, des activités carbone, des catégories, des facteurs,
un tableau de bord et des défis.

## Organisation

- `backend/` : API Java/Spring Boot, migrations Flyway et tests.
- `mobile/` : application Flutter, utilisable sur Android et dans Chrome.
- `infra/` : Docker Compose pour PostgreSQL et l’API.
- `PLAN.md` : état détaillé des étapes terminées, en cours et à faire.
- `postman/` : collection des appels API de démonstration.
- `docs/` : rapports et supports du projet.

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

## Comptes et données de démonstration

Pour créer un compte utilisateur de démonstration, lancer l’application Flutter,
choisir **Créer un compte**, puis utiliser une adresse fictive et un mot de passe
réservé à la démonstration. Le compte reçoit le rôle `USER`; les activités de
démonstration peuvent ensuite être saisies depuis l’écran **Activités**. Le même
parcours est disponible avec `POST /api/auth/register` dans Postman.

Pour présenter l’administration, configurer `APP_ADMIN_EMAIL` et
`APP_ADMIN_PASSWORD` dans le `.env` local avant de lancer l’API, puis se connecter
avec ce compte. Les identifiants sont propres à l’environnement et doivent être
transmis au jury séparément; ne jamais ajouter `.env`, des mots de passe ou des
jetons au dépôt. Le projet ne crée volontairement aucun compte ni secret par
défaut.

Arrêt des conteneurs :

```sh
docker compose --env-file .env -f infra/docker-compose.yml down
```

## Lancer le mobile

Depuis `mobile`, pour Chrome :

```sh
flutter pub get
flutter run -d chrome
```

L’URL de l’API est choisie automatiquement : `http://10.0.2.2:8081` sur
l’émulateur Android, `http://localhost:8081` sur Windows et les navigateurs.
Pour un téléphone physique, fournir l’adresse IP locale de la machine :

```sh
flutter run --dart-define=CARBON_API_BASE_URL=http://192.168.1.10:8081
```

## Générer l’APK Android

Android Studio et un téléphone physique ne sont pas nécessaires pour compiler
l’APK. Sur Windows, il est possible d’installer les outils Android en ligne de
commande seulement. Installer d’abord un JDK 17, puis télécharger les
**Command line tools only** depuis
[Android Developers](https://developer.android.com/studio#command-line-tools-only)
et extraire le contenu dans
`%LOCALAPPDATA%\Android\Sdk\cmdline-tools\latest`.

Dans PowerShell, en adaptant `JAVA_HOME` au dossier réel du JDK 17 :

```powershell
$env:JAVA_HOME = 'C:\Program Files\Eclipse Adoptium\jdk-17'
$env:ANDROID_SDK_ROOT = "$env:LOCALAPPDATA\Android\Sdk"
$env:Path = "$env:JAVA_HOME\bin;$env:ANDROID_SDK_ROOT\cmdline-tools\latest\bin;$env:ANDROID_SDK_ROOT\platform-tools;$env:Path"
& "$env:ANDROID_SDK_ROOT\cmdline-tools\latest\bin\sdkmanager.bat" "platform-tools" "platforms;android-36" "build-tools;36.0.0" "ndk;28.2.13676358"
flutter config --android-sdk "$env:ANDROID_SDK_ROOT"
flutter doctor --android-licenses
flutter doctor
```

Ensuite, depuis le dossier `mobile` :

```sh
flutter build apk --release
```

Le fichier généré se trouve dans
`mobile/build/app/outputs/flutter-apk/app-release.apk`. L’émulateur Android
utilise par défaut `http://10.0.2.2:8081`. Pour un téléphone physique, remplacer
l’URL par l’adresse IP du PC sur le réseau local :

```sh
flutter build apk --release --dart-define=CARBON_API_BASE_URL=http://192.168.1.10:8081
```

Sous Windows, installer le fichier depuis le dossier `mobile` :

```powershell
adb install -r build\app\outputs\flutter-apk\app-release.apk
```

## Rechercher et parcourir les activités

L’écran **Activités** permet de rechercher par catégorie, pays, canal ou devise,
de filtrer par catégorie et de parcourir les résultats par pages. L’API accepte
les mêmes critères, par exemple :

```text
GET /api/transactions?page=0&size=20&category=TRANSPORT&search=mobile
```

## Mode hors-ligne

Après une première connexion, l’application conserve localement les activités
de l’utilisateur. Les ajouts, modifications et suppressions faits sans réseau
sont marqués comme en attente, puis renvoyés automatiquement lorsque la
connexion revient. Le tableau de bord hors-ligne utilise les émissions déjà
connues; une nouvelle activité affiche son calcul carbone après synchronisation.
Chaque utilisateur possède son propre cache local chiffré par Hive; sa clé est
conservée dans `flutter_secure_storage`.

L’API accepte un `clientRequestId` pour rendre les reprises de création
idempotentes. La migration Flyway V2 ajoute la clé unique par utilisateur.
Les défis et les opérations d’administration nécessitent toujours une
connexion au backend.

## Administration

Le menu **Admin** n’apparaît que pour une session portant le rôle `ADMIN`.
Il permet de gérer les catégories, facteurs carbone et défis, et de consulter
les comptes et leurs rôles. La liste des comptes est en lecture seule.
Les autorisations sont également vérifiées par l’API, indépendamment de
l’affichage Flutter.

## Tests

Backend, depuis `backend` :

```sh
./mvnw test
```

Sous Windows PowerShell, utiliser `.\mvnw.cmd test`.

Mobile, depuis `mobile` :

```sh
flutter test
flutter analyze
```

Le build APK requiert Android SDK configuré; les commandes reproductibles sont
ci-dessus. Le suivi des jalons et limites connues est dans [PLAN.md](PLAN.md).

## Limites de la version actuelle

- Les facteurs de démonstration sont des estimations simplifiées en kg CO₂e par
  MAD et doivent être remplacés/cités à partir de sources reconnues avant
  présentation.
- Le JWT est stateless avec une durée d’une heure ; le bouton de déconnexion
  supprime le jeton du stockage mobile, mais l’API ne révoque pas un jeton déjà
  copié.
- La liste administrateur des utilisateurs est consultable mais les changements
  de rôle ne sont pas encore proposés depuis l’interface.
- Le build APK n’a pas encore été exécuté dans l’environnement actuel, faute
  d’Android SDK configuré. Les instructions ci-dessus permettent de le générer.
- Le rapport et les résultats de validation sont dans `docs/`.
- Rapport imprimable : [`docs/rapport-projet.pdf`](docs/rapport-projet.pdf) et
  sa source [`docs/rapport-projet.html`](docs/rapport-projet.html).
- Support de soutenance : [`docs/soutenance.pdf`](docs/soutenance.pdf) ou
  [`docs/soutenance.html`](docs/soutenance.html) (flèches du clavier ou boutons).
- Script chronométré pour préparer la vidéo de 3 à 5 minutes :
  [`docs/script-video-demo.md`](docs/script-video-demo.md).
