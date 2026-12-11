# E-commerce microservices avec Docker Compose

Déploiement local d'une application e-commerce complète, composée de microservices Java, Go et Node.js, orchestrés avec Docker Compose.

> L'interface web est accessible sur **http://localhost:8888** après le démarrage de la stack.

## Architecture

![Architecture de l'application e-commerce](architecture.png)

Le navigateur communique uniquement avec le service `ui`. Les appels entre services passent par le réseau Docker interne `retail-store`.

| Service | Rôle | Technologie | Port interne |
|---|---|---|---:|
| `ui` | Interface web et agrégation des API | Java / Spring Boot | 8080 |
| `catalog` | Catalogue produits | Go | 8080 |
| `carts` | Gestion du panier | Java / Spring Boot | 8080 |
| `orders` | Gestion des commandes | Java / Spring Boot | 8080 |
| `checkout` | Orchestration du paiement | Node.js / NestJS | 8080 |
| `assets` | Fichiers statiques | Nginx | 8080 |
| `catalog-db` | Base du catalogue | MariaDB | 3306 |
| `orders-db` | Base des commandes | MariaDB | 3306 |
| `carts-db` | Stockage des paniers | DynamoDB Local | 8000 |
| `checkout-redis` | Sessions de paiement | Redis | 6379 |
| `rabbitmq` | Broker de messages | RabbitMQ | 5672 |

## Prérequis

- Docker Engine ou Docker Desktop
- Docker Compose v2
- Git

## Démarrage rapide

1. Cloner le dépôt :

   ```bash
   git clone git@github.com:BEGUIL/E-commerce-docker-compose.git
   cd E-commerce-docker-compose
   ```

2. Créer la configuration locale :

   ```bash
   cp .env.example .env
   ```

   Sous PowerShell :

   ```powershell
   Copy-Item .env.example .env
   ```

3. Construire et lancer tous les services :

   ```bash
   docker compose up --build -d
   ```

4. Vérifier leur état :

   ```bash
   docker compose ps
   ```

5. Ouvrir **http://localhost:8888**.

L'interface d'administration RabbitMQ est disponible sur **http://localhost:1600** avec les identifiants locaux `guest` / `guest`.

## Commandes utiles

```bash
# Suivre les journaux
docker compose logs -f

# Reconstruire les images après une modification
docker compose up --build -d

# Arrêter la stack
docker compose down

# Arrêter la stack et supprimer ses volumes de données
docker compose down -v
```

## Vérification

```bash
curl -L http://localhost:8888/
curl -L http://localhost:8888/catalog
curl -L http://localhost:8888/cart
```

Les services applicatifs sont construits directement depuis les sources du dépôt. Seuls MariaDB, DynamoDB Local, Redis et RabbitMQ utilisent des images publiques.

## Persistance et sécurité

Les données MariaDB, Redis et RabbitMQ sont conservées dans des volumes Docker nommés. Le fichier `.env` est volontairement ignoré par Git : adaptez sa copie locale et ne publiez jamais de secret réel.

## Documentation

- [Description détaillée de l'architecture](ARCHITECTURE.md)
- [Notes Docker Compose](DOCKER-COMPOSE-README.md)

## CI/CD

Le workflow GitHub Actions [`ci-cd.yml`](.github/workflows/ci-cd.yml) valide le fichier Compose, construit les images, démarre la stack et exécute des vérifications HTTP sur l'interface. Sur un push vers `main`, il publie les six images applicatives dans Docker Hub.

- Toutes les branches et les pull requests déclenchent la validation et les tests de fumée.
- Les images publiées sont `beguilzone/e-commerce-ui`, `beguilzone/e-commerce-catalog`, `beguilzone/e-commerce-carts`, `beguilzone/e-commerce-orders`, `beguilzone/e-commerce-checkout` et `beguilzone/e-commerce-assets`.
- Après la publication sur `main`, le workflow se connecte à EC2 en SSH, installe Docker Engine et Compose si nécessaire, copie `docker-compose.yml` dans `$HOME/beguilzone`, puis exécute `docker compose pull` et `docker compose up -d`. Le fichier `.env` y est créé au premier déploiement avec `COMPOSE_PROJECT_NAME=shop` et n'est pas écrasé par les suivants. `beguilzone` est le nom du dossier de déploiement, pas celui du projet Compose.
- Dans **Settings > Secrets and variables > Actions** du dépôt GitHub, ajouter les variables `EC2_HOST` (adresse publique) et `EC2_USER` (par exemple `ubuntu`).
- Ajouter comme secrets `EC2_SSH_PRIVATE_KEY` (clé privée SSH), `MYSQL_PASSWORD` (mot de passe fort utilisé pour initialiser `.env`) et `DOCKERHUB_TOKEN` (access token autorisant la publication).
- La vérification de la clé d'hôte SSH est désactivée pour ce déploiement automatisé; cela réduit la protection contre l'interception de la connexion.
- L'utilisateur EC2 doit pouvoir utiliser `sudo` sans interaction. Le groupe de sécurité de l'instance doit autoriser SSH depuis le runner GitHub; ne pas ouvrir SSH à tout Internet. Les dépôts Docker Hub sont supposés publics.

## Licence

Ce projet est distribué sous la licence décrite dans [LICENSE](LICENSE).
