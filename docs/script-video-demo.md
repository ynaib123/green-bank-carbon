# Script de démonstration vidéo — 4 min 30

Préparer un compte utilisateur fictif et au moins douze activités de démonstration
afin que la recherche, le filtre et la pagination soient visibles. Ne pas filmer
de mot de passe, de jeton ou de données personnelles. Le compte admin est
configuré localement via `.env`; ne pas enregistrer ses identifiants dans la
vidéo.

| Temps | Écran et action | Narration |
|---|---|---|
| 0:00–0:25 | Titre du projet, puis lancement de l’application | « Green Bank Carbon est une application Flutter reliée à une API Spring Boot et PostgreSQL. Elle aide à comprendre les émissions estimées associées à des activités, sans prétendre fournir une mesure carbone certifiée. » |
| 0:25–0:55 | Connexion avec un compte fictif déjà créé | « L’accès est protégé par JWT. Les comptes standards et administrateurs ont des rôles différents; les autorisations sont vérifiées par l’API, pas seulement masquées dans l’interface. » |
| 0:55–1:30 | Tableau de bord : total, tendance sur sept jours, ventilation par catégorie | « Le tableau de bord présente le total estimé, son évolution récente et les catégories qui contribuent le plus. Les valeurs dépendent des facteurs carbone configurés et doivent être interprétées comme des estimations. » |
| 1:30–2:20 | Historique : chercher un terme, choisir une catégorie, passer à la page suivante, modifier puis supprimer une activité de démonstration | « Dans l’historique, je peux rechercher par catégorie, pays, canal ou devise, filtrer par catégorie et parcourir les résultats par pages. Chaque activité peut être corrigée ou supprimée avec confirmation. » |
| 2:20–2:55 | Défis : afficher un défi, rejoindre ou consulter la progression | « Les défis proposent un budget carbone et une période. La progression compare les activités de l’utilisateur au plafond défini; l’inscription répétée est évitée côté serveur. » |
| 2:55–3:25 | Ouvrir l’administration avec un compte admin et montrer catégories/facteurs/défis | « L’administrateur gère les référentiels et les défis. Les comptes restent consultables en lecture seule. La base vérifie également les relations entre utilisateurs, activités, catégories et participations. » |
| 3:25–4:00 | Montrer le statut hors-ligne, créer une activité de test hors réseau puis rétablir la connexion et montrer la synchronisation | « Le cache local est chiffré et séparé par compte. Les écritures hors-ligne attendent le réseau puis se synchronisent; une clé idempotente évite de créer un doublon lors d’une reprise. » |
| 4:00–4:30 | Afficher brièvement la documentation Swagger, les commandes/tests ou la conclusion | « Le backend et le mobile sont couverts par des tests automatisés. L’APK reste à générer sur une machine équipée de l’Android SDK. Les facteurs carbone doivent être sourcés avant tout usage externe. Merci. » |

Avant le tournage, vérifier que les douze activités donnent au moins deux pages,
que l’API et PostgreSQL répondent, et que la session admin est disponible. La
capture WebM actuelle de 24,7 secondes est seulement une vérification courte;
ce script ne remplace pas l’enregistrement de la vidéo de 3 à 5 minutes.
