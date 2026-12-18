# Déploiement de WordPress avec Docker

Eddy Etame Etame · EPSI Toulouse · Virtualisation & conteneurs Docker · TP individuel · intervenant Tristan Besombe

**Niveau atteint : 3 · Architect.** Le même article, `http://localhost:3000/?p=5`, s'affiche à l'identique à trois moments : avant toute suppression (C11), après suppression et recréation des deux conteneurs en ligne de commande (C14), puis après `docker compose down` et `up` (C29). Les conteneurs ont changé à chaque fois. Les volumes `epsi-db-data` et `epsi-wp-data` sont restés.

| Moment | Conteneurs en service | Article `?p=5` |
|---|---|---|
| C10 · premier déploiement CLI | `epsi-db` `ec925d0c4af5` · `epsi-wp` `ed1c05871669` | publié en C11 |
| C13 · après `docker rm` et recréation | `epsi-db` `3d699e476b94` · `epsi-wp` `c32fe52139b5` | identique (C14) |
| C18 · image personnalisée | `epsi-wp` `5fe8a26c8417` (même `epsi-db`) | identique (C19-d) |
| C28 · Compose après `down` puis `up` | `epsi-docker-tp-db-1`, `-wordpress-1`, `-phpmyadmin-1` | identique (C29) |

Le détail qui permet de reconnaître l'article : la phrase « Le volume se souvient de ce que le conteneur oublie. » et le code `EPSI-ORQUE-7342`.

## Sommaire

[Environnement](#objectif-et-environnement) · [Reproduire](#reproduire-le-projet) · [Niveau 1](#niveau-1--déploiement-en-cli-et-persistance) · [Niveau 2](#niveau-2--image-personnalisée) · [Niveau 3](#niveau-3--docker-compose) · [Publication](#publication-du-dépôt--c30-et-c31) · [Difficultés](#difficultés-rencontrées) · [Bilan](#bilan)

## Objectif et environnement

L'objectif est de prouver qu'un site WordPress garde ses données quand on détruit ses conteneurs, parce que ces données vivent dans des volumes Docker nommés et non dans les conteneurs.

| Élément | Valeur relevée le 17/12/2026 |
|---|---|
| Système | Windows 11 Pro, WSL 2 (3.0.5), Ubuntu 26.04.1 LTS, terminal Windows Terminal |
| Docker | Docker Desktop 4.92.0 · client et serveur 29.8.0 · Docker Compose v5.5.1 |
| Images | `mysql:8.4` (MySQL 8.4.13) · `wordpress:php8.3-apache` (WordPress 7.2, PHP 8.3.37) · `phpmyadmin:5.2-apache` · `epsi-wordpress:1.0` (construite, 1,15 Go) |
| Ports | WordPress `127.0.0.1:3000` · phpMyAdmin `127.0.0.1:8081` · MySQL aucun port publié |

Les deux ports web sont liés à `127.0.0.1` : le site n'est joignable que depuis ma machine, pas depuis le réseau local.

![C01-a · versions du client et du serveur Docker](screenshots/C01-a.png)
![C01-b · version de Compose](screenshots/C01-b.png)
![C01-c · git, curl et openssl présents](screenshots/C01-c.png)

## Reproduire le projet

Sur une machine neuve avec Docker et Compose :

```bash
git clone https://github.com/EddyEtame/tp-docker-epsi.git && cd tp-docker-epsi
(
  set -eC; umask 077
  printf 'MYSQL_PASSWORD=%s\nMYSQL_ROOT_PASSWORD=%s\n' "$(openssl rand -hex 24)" "$(openssl rand -hex 32)" > .env
)
docker volume create epsi-db-data
docker volume create epsi-wp-data
docker compose up -d --build
```

Puis ouvrir <http://localhost:3000>. Les volumes sont neufs et vides : on arrive sur l'assistant d'installation et on crée son propre site. Le dépôt ne contient ni la base ni l'article ; mes captures montrent ce qui a persisté sur ma machine. Le fichier `.env` reste local (il est ignoré par Git, voir C03 et C04), et MySQL ne lit ses mots de passe qu'à la première initialisation d'un volume vide : changer `.env` plus tard ne modifie pas un compte déjà créé.

### Fichiers du dépôt

| Chemin | Rôle |
|---|---|
| `Dockerfile` | Image WordPress avec `curl` et une sonde HTTP `HEALTHCHECK` |
| `docker-compose.yml` | Les trois services, le réseau `app` et les deux volumes externes |
| `.env.example` | Les deux variables attendues, sans valeur |
| `.gitignore` | Exclut `.env`, `.env.*` (sauf l'exemple) et les journaux |
| `.dockerignore` | N'envoie que le `Dockerfile` au moteur pendant la construction |
| `screenshots/` | Une capture par commande, nommée d'après les repères C01 à C31 |
| `screenshots/erreurs/` | L'incident réellement rencontré (E01) |

## Préparation

### C02 · Le dépôt

![C02-a · création du dossier](screenshots/C02-a.png)
![C02-b · initialisation de Git sur la branche main](screenshots/C02-b.png)
![C02-c · dossiers des preuves et README](screenshots/C02-c.png)
![C02-d · chemin du dépôt](screenshots/C02-d.png)

### C03 · Protéger les secrets avant qu'ils existent

J'ai écrit `.gitignore` avant de générer `.env`. La règle `.gitignore:1:.env` confirme que Git ignorera le fichier, et `.env.example` apparaît bien parmi les fichiers à suivre.

![C03-a · la règle qui ignore .env](screenshots/C03-a.png)
![C03-b · fichiers à suivre, dont .env.example](screenshots/C03-b.png)

### C04 · Deux mots de passe générés sans jamais être affichés

`openssl rand` produit un mot de passe applicatif de 48 caractères hexadécimaux et un mot de passe root de 64. `umask 077` crée `.env` lisible par mon seul utilisateur, et `set -C` refuse d'écraser un `.env` existant. Seuls les noms des variables apparaissent à l'écran ; la ligne `!! .env` confirme que Git l'ignore.

![C04-a · génération silencieuse du .env](screenshots/C04-a.png)
![C04-b · noms des variables, sans les valeurs](screenshots/C04-b.png)
![C04-c · .env ignoré par Git](screenshots/C04-c.png)

### C05 · Images officielles

![C05-a · mysql:8.4](screenshots/C05-a.png)
![C05-b · wordpress:php8.3-apache](screenshots/C05-b.png)

## Niveau 1 — Déploiement en CLI et persistance

### C06 · Un réseau dédié et deux volumes nommés

![C06-a · réseau bridge epsi-net](screenshots/C06-a.png)
![C06-b · volume de la base](screenshots/C06-b.png)
![C06-c · volume des fichiers WordPress](screenshots/C06-c.png)

### C07 et C08 · MySQL, sans port publié

`--network-alias db` donne à MySQL le nom `db` sur `epsi-net`. Il n'y a pas d'option `-p` : WordPress le joint par le réseau Docker, et rien n'écoute sur l'hôte. `--env-file .env` transmet les deux mots de passe sans qu'ils apparaissent dans la commande.

![C07 · lancement de MySQL](screenshots/C07.png)
![C08 · MySQL répond en TCP](screenshots/C08.png)

### C09 · WordPress, relié à `db:3306`

`source ./.env` charge les variables dans le shell sans rien afficher. Dans la commande suivante, `-e WORDPRESS_DB_PASSWORD` sans valeur transmet la variable du shell au conteneur : le mot de passe ne figure pas dans la ligne de commande. Seul le mot de passe du compte `wp` est donné à WordPress ; le mot de passe root reste réservé à MySQL.

![C09-a · chargement du .env](screenshots/C09-a.png)
![C09-b · lancement de WordPress sur 127.0.0.1:3000](screenshots/C09-b.png)

### C10 · État avant installation

Les identifiants courts à retenir : `epsi-wp` **`ed1c05871669`** et `epsi-db` **`ec925d0c4af5`**. Le nom `db` se résout en `172.20.0.2`. La page d'accueil répond `HTTP 302` : WordPress redirige vers son assistant, car la base est encore vide.

![C10-a · identifiants et ports](screenshots/C10-a.png)
![C10-b · résolution du nom db](screenshots/C10-b.png)
![C10-c · HTTP 302 vers l'installation](screenshots/C10-c.png)

Entre C10 et C11, la machine a redémarré : c'est l'incident [E01](#e01--docker-ne-répond-plus-après-le-redémarrage-du-pc--entre-c10-et-c11). Les deux conteneurs ont été relancés avec `docker start`, sans être recréés : ils gardent les identifiants ci-dessus.

### C11 · Installation et article

J'ai installé WordPress en français, créé un compte administrateur avec un mot de passe distinct des comptes MySQL, puis publié l'article. Ce mot de passe n'apparaît ni dans le dépôt ni dans les captures.

![C11-a · choix de la langue, avant toute saisie](screenshots/C11-a.png)
![C11-b · tableau de bord en français](screenshots/C11-b.png)
![C11-editeur · rédaction de l'article](screenshots/C11-editeur.png)
![C11-c · article publié, vu dans une fenêtre privée, avant suppression](screenshots/C11-c.png)

### C12 · Suppression des deux conteneurs

Les noms s'affichent pendant l'arrêt et la suppression, puis la liste des conteneurs `epsi-` est vide. Les deux volumes sont toujours là.

![C12-a · arrêt](screenshots/C12-a.png)
![C12-b · suppression](screenshots/C12-b.png)
![C12-c · plus aucun conteneur epsi-](screenshots/C12-c.png)
![C12-d · les deux volumes restent](screenshots/C12-d.png)

### C13 · Recréation à l'identique

Mêmes commandes, même réseau, mêmes volumes, même `.env`. Les identifiants ont changé : `epsi-wp` **`c32fe52139b5`**, `epsi-db` **`3d699e476b94`**. Cette fois la page d'accueil répond `HTTP 200` au lieu de `302` : WordPress trouve une installation existante dans la base. C'est le premier signe de la persistance, avant même d'ouvrir le navigateur. La dernière commande montre que les nouveaux conteneurs montent bien `epsi-db-data` sur `/var/lib/mysql` et `epsi-wp-data` sur `/var/www/html`.

![C13-a · nouveau MySQL](screenshots/C13-a.png)
![C13-b · MySQL répond](screenshots/C13-b.png)
![C13-c · chargement du .env](screenshots/C13-c.png)
![C13-d · nouveau WordPress](screenshots/C13-d.png)
![C13-e · nouveaux identifiants](screenshots/C13-e.png)
![C13-f · db se résout toujours](screenshots/C13-f.png)
![C13-g · HTTP 200, plus de redirection vers l'installation](screenshots/C13-g.png)
![C13-h · volumes montés sur les nouveaux conteneurs](screenshots/C13-h.png)

### C11 puis C14 · Le même article

Même adresse `?p=5`, même titre, même phrase témoin, ouverts chacun dans une nouvelle fenêtre InPrivate, sans session.

![Article avant la suppression](screenshots/C11-c.png)
![Même article après recréation](screenshots/C14.png)

**Pourquoi il survit.** Le texte de l'article est une ligne de la table `wp_posts`, stockée par MySQL dans `/var/lib/mysql`, c'est-à-dire dans le volume `epsi-db-data`. Le volume `epsi-wp-data` garde les fichiers de WordPress (`wp-config.php`, thèmes, extensions, médias). `docker rm` supprime la couche inscriptible du conteneur, pas les volumes nommés qui y étaient montés.

## Niveau 2 — Image personnalisée

### C15 et C16 · Le Dockerfile et la sonde

![C15 · Dockerfile ouvert dans nano](screenshots/C15.png)

- `RUN command -v curl || (...)` n'installe `curl` que s'il manque, puis vide le cache `apt` pour ne pas alourdir l'image.
- `HEALTHCHECK` lance toutes les 15 secondes, **dans le conteneur**, une requête vers `http://127.0.0.1:80/wp-login.php`. La sonde vise le port interne `80` d'Apache, pas le `3000` de ma machine, qui n'existe que côté hôte.
- `curl -f` échoue si le code HTTP est une erreur ; `--max-time 4` reste sous le `--timeout=5s` de Docker.
- `--start-period=30s` laisse WordPress démarrer sans compter les échecs ; il faut ensuite `--retries=3` échecs consécutifs pour passer à `unhealthy`.

L'image enregistre la sonde sous la forme `CMD-SHELL`, ce qui confirme qu'elle passe par un shell (nécessaire pour le `|| exit 1`).

![C16-a · construction de epsi-wordpress:1.0](screenshots/C16-a.png)
![C16-b · sonde enregistrée dans l'image](screenshots/C16-b.png)

### C17 et C18 · Remplacer WordPress sans toucher à la base

Seul `epsi-wp` est retiré ; `epsi-db` continue de tourner. Le nouveau conteneur reprend le même volume et ajoute `--restart unless-stopped` et `--memory 512m`.

![C17-a · arrêt de epsi-wp](screenshots/C17-a.png)
![C17-b · suppression de epsi-wp](screenshots/C17-b.png)
![C17-c · chargement du .env](screenshots/C17-c.png)
![C18 · WordPress sur l'image personnalisée](screenshots/C18.png)

### C19 · Les réglages réellement appliqués

| Contrôle | Résultat | Ce que ça veut dire |
|---|---|---|
| `State.Health.Status` | `healthy` | la sonde a réussi : Apache et PHP servent `wp-login.php` |
| `HostConfig.RestartPolicy.Name` | `unless-stopped` | Docker relance le conteneur s'il s'arrête de lui-même ou au redémarrage du moteur, sauf si je l'ai arrêté à la main |
| `HostConfig.Memory` | `536870912` octets | 512 × 1024 × 1024 : au-delà, le noyau tue le processus plutôt que de laisser WordPress saturer la machine |

Un état `unhealthy` ne provoque pas à lui seul de redémarrage : la politique de redémarrage réagit à l'arrêt du conteneur, pas au résultat de la sonde.

![C19-a · healthy](screenshots/C19-a.png)
![C19-b · unless-stopped](screenshots/C19-b.png)
![C19-c · 536870912 octets](screenshots/C19-c.png)
![C19-d · l'article répond sur l'image personnalisée](screenshots/C19-d.png)

### C20 · Le réseau dédié

`epsi-net` utilise le pilote `bridge`. `epsi-db` a l'adresse `172.20.0.2/16`, `epsi-wp` `172.20.0.3/16`. WordPress n'utilise jamais ces adresses : sur un réseau défini par l'utilisateur, le DNS intégré de Docker résout le nom `db` vers l'adresse actuelle du conteneur MySQL. Si un conteneur est recréé et reçoit une autre adresse, le nom reste valable.

![C20 · inspection du réseau epsi-net](screenshots/C20.png)

### Variables d'environnement

Les seules valeurs secrètes sont `MYSQL_PASSWORD` et `MYSQL_ROOT_PASSWORD`, dans `.env` (C04). MySQL lit les deux via `--env-file`. WordPress ne reçoit que `MYSQL_PASSWORD`, sous le nom `WORDPRESS_DB_PASSWORD`. Les autres variables (`MYSQL_DATABASE`, `MYSQL_USER`, `WORDPRESS_DB_HOST`…) ne sont pas secrètes et restent visibles dans les commandes.

## Niveau 3 — Docker Compose

### C21 · Les trois services dans un fichier

Le fichier est ouvert dans `nano` en trois vues qui se recouvrent (lignes 1 à 26, 25 à 50, 49 à 64).

![C21-a · service db et sa sonde](screenshots/C21-a.png)
![C21-b · service wordpress et début de phpmyadmin](screenshots/C21-b.png)
![C21-c · fin de phpmyadmin, réseau et volumes](screenshots/C21-c.png)

- `db` est le nom du service : WordPress et phpMyAdmin le joignent sur le réseau `app` que Compose crée pour le projet.
- `depends_on` avec `condition: service_healthy` fait attendre WordPress et phpMyAdmin tant que la sonde `mysqladmin ping` de MySQL n'a pas réussi. La sortie de C24 le montre : `db-1` est `Healthy` à 12,9 s, et WordPress ne démarre qu'ensuite, à 13,3 s.
- `db` n'a aucune section `ports`.
- `${MYSQL_PASSWORD:?…}` fait échouer Compose avec un message clair si la variable manque, au lieu de démarrer MySQL avec un mot de passe vide.
- `external: true` et `name: epsi-db-data` réutilisent les volumes créés en C06 par leur nom exact. Sans cela, Compose créerait des volumes neufs préfixés par le nom du projet, et le site serait vide.
- `build: .` et `image: epsi-wordpress:1.0` réutilisent l'image du niveau 2 et permettent de la reconstruire avec `--build`.

### C22 · Valider avant de basculer

`config --quiet` valide le fichier sans afficher la configuration résolue, qui contiendrait les mots de passe.

![C22-a · configuration valide](screenshots/C22-a.png)
![C22-b · trois services](screenshots/C22-b.png)
![C22-c · image phpMyAdmin](screenshots/C22-c.png)

### C23 · Libérer les volumes

Deux serveurs MySQL ne doivent pas écrire en même temps dans le même dossier de données : j'arrête et supprime les conteneurs CLI avant de lancer Compose. Les volumes restent.

![C23-a · arrêt des conteneurs CLI](screenshots/C23-a.png)
![C23-b · suppression](screenshots/C23-b.png)
![C23-c · volumes présents](screenshots/C23-c.png)

### C24 et C25 · La pile en service

WordPress et MySQL sont `healthy`, phpMyAdmin est `Up`. Les ports web sont `127.0.0.1:3000` et `127.0.0.1:8081`.

**MySQL n'a aucun port publié.** La colonne `PORTS` affiche `3306/tcp, 33060/tcp` : ce sont les ports déclarés par l'image, ouverts dans le conteneur. Une publication sur l'hôte s'écrirait `0.0.0.0:3306->3306/tcp`. La commande filtrée de C25-b tranche : `PortBindings` vaut `{}`.

![C24 · docker compose up -d](screenshots/C24.png)
![C25-a · état et ports des trois services](screenshots/C25-a.png)
![C25-b · aucune liaison hôte pour MySQL](screenshots/C25-b.png)
![C25-c · port de WordPress](screenshots/C25-c.png)
![C25-d · port de phpMyAdmin](screenshots/C25-d.png)

### C26 · phpMyAdmin relié à la base

Connexion avec l'utilisateur `wp` (le serveur `db:3306` est déjà configuré par `PMA_HOST`). La base `wordpress` contient ses 12 tables, et la requête de lecture retrouve l'article : `ID 5`, `Mon article survit-il à la suppression des conteneurs ?`, `publish`. C'est le même identifiant que dans l'URL `?p=5`.

![C26-a · écran de connexion](screenshots/C26-a.png)
![C26-b · tables de la base wordpress](screenshots/C26-b.png)
![C26-c · l'article retrouvé par SQL](screenshots/C26-c.png)

### C27 · Arrêt complet

`docker compose down` retire les trois conteneurs et le réseau `epsi-docker-tp_app`. La liste du projet est vide ; les deux volumes externes restent, car `down` sans `--volumes` ne supprime pas de volume, et Compose ne supprime jamais un volume déclaré `external`.

Les commandes de C27 et C28 s'enchaînent sans effacer l'écran : chaque capture garde les précédentes au-dessus. C27-c reprend la commande de C23-c et donne le même résultat, ce qui est attendu : après l'arrêt complet de la pile, les deux volumes sont toujours là.

![C27-a · docker compose down](screenshots/C27-a.png)
![C27-b · projet vide](screenshots/C27-b.png)
![C27-c · volumes présents](screenshots/C27-c.png)

### C28 · Relance

![C28-a · docker compose up -d](screenshots/C28-a.png)
![C28-b · état stabilisé : deux healthy, phpMyAdmin Up](screenshots/C28-b.png)

## Publication du dépôt — C30 et C31

Avant le premier commit, je vérifie ce qui part sur GitHub. `git diff --cached --stat` liste les fichiers indexés, et `git ls-files -- .env .env.example` n'affiche que `.env.example` : le fichier des mots de passe n'est pas suivi. Le commit est ensuite envoyé sur le dépôt public `EddyEtame/tp-docker-epsi` ; `git config credential.username EddyEtame` fixe le compte GitHub utilisé pour ce dépôt. La sortie du commit est longue : C31-a-1 en montre le début (remonté dans l'historique du terminal), C31-a-2 la fin.

![C30-a · indexation des fichiers du rendu](screenshots/C30-a.png)
![C30-b · fichiers indexés](screenshots/C30-b.png)
![C30-c · seul .env.example est suivi](screenshots/C30-c.png)
![C31-a-1 · premier commit, début de la sortie](screenshots/C31-a-1.png)
![C31-a-2 · premier commit, fin de la sortie](screenshots/C31-a-2.png)
![C31-b · ajout du dépôt distant](screenshots/C31-b.png)
![C31-c · compte GitHub utilisé pour ce dépôt](screenshots/C31-c.png)
![C31-d · envoi sur GitHub](screenshots/C31-d.png)

## Difficultés rencontrées

### E01 — Docker ne répond plus après le redémarrage du PC · entre C10 et C11

- **Objectif** — Reprendre le TP le lendemain matin, au moment d'installer WordPress (C11).
- **Observation** — Dans le terminal, `docker version` répond : `The command 'docker' could not be found in this WSL 2 distro. We recommend to activate the WSL integration in Docker Desktop settings.` Docker Desktop affichait « WSL needs updating », son moteur restait sur « Engine starting », et `wsl -l -v` montrait la distribution `docker-desktop` à l'état `Stopped`.
- **Diagnostic** — La machine avait redémarré pendant la nuit et Docker Desktop n'était pas relancé. Une fois relancé, son journal (`com.docker.backend.exe.log`) indiquait `wsl.exe --version failed: exit status 1`, puis `WSL update required`. Pourtant `wsl --version` répondait normalement juste après (WSL 3.0.5). Hypothèse retenue : au démarrage, WSL était encore occupé et la vérification de Docker Desktop a échoué ponctuellement ; la version de WSL n'était pas en cause.
- **Correction** — Avant de lancer une mise à jour système, j'ai redémarré Docker Desktop (`docker desktop restart`). La distribution `docker-desktop` est passée à `Running` et la commande `docker` est revenue dans Ubuntu. Les deux conteneurs étaient arrêtés (`Exited (255)`) : je les ai relancés avec `docker start`, sans les recréer.
- **Contrôle** — `docker version` affiche à nouveau `Client 29.8.0 | Serveur 29.8.0`, et `curl` sur `localhost:3000` répond `HTTP 302`, comme en C10-c. Aucune donnée perdue, mêmes identifiants de conteneurs.

![E01 · retour dans le projet après la réouverture du terminal](screenshots/erreurs/E01-avant-a.png)
![E01 · la commande docker n'existe plus dans Ubuntu](screenshots/erreurs/E01-avant-b.png)
![E01 · Docker Desktop bloqué sur « WSL needs updating »](screenshots/erreurs/E01-docker-desktop.png)
![E01 · après redémarrage de Docker Desktop, le moteur répond](screenshots/erreurs/E01-apres-a.png)
![E01 · conteneurs arrêtés par le redémarrage](screenshots/erreurs/E01-apres-b.png)
![E01 · relance des deux conteneurs](screenshots/erreurs/E01-apres-c.png)
![E01 · WordPress répond comme avant l'incident](screenshots/erreurs/E01-apres-d.png)

Trois autres points se prêtaient à une mauvaise lecture ; je les ai tranchés par une mesure :

- **Le premier démarrage de MySQL.** Pendant l'initialisation d'un volume vide, l'image MySQL lance d'abord un serveur temporaire sans réseau : un `ping` TCP envoyé trop tôt échoue alors que le conteneur est déjà `Up`. J'ai attendu que le serveur accepte les connexions avant de lancer C08 et C13-b.
- **`302` puis `200`.** Le même `curl` donne `HTTP 302` avant l'installation (C10-c) et `HTTP 200` après la recréation (C13-g). L'écart vient de l'état de la base, pas du conteneur.
- **`3306/tcp` dans `docker ps`.** Cette mention ressemble à un port publié ; `PortBindings = {}` (C25-b) montre qu'il ne l'est pas.

## Bilan

La pile tourne avec Compose : WordPress sur `localhost:3000`, phpMyAdmin sur `localhost:8081`, MySQL sans port publié, joint par son nom de service `db`. L'article publié au niveau 1 a traversé un redémarrage du PC et trois générations de conteneurs : une recréation en ligne de commande, un changement d'image, puis `down` et `up`. Ce qui a persisté, ce sont les deux volumes nommés ; tout le reste a été détruit et reconstruit.

![Article après la relance de Compose](screenshots/C29.png)
