# Docker Compose Setup Guide

Ce `docker-compose.yml` orchestre une application microservices e-commerce complète avec 11 services.

## 🚀 Services Inclus

### Services de Données
- **catalog-db** (MariaDB) - Base de données Catalog
- **orders-db** (MariaDB) - Base de données Orders
- **carts-db** (DynamoDB Local) - Stockage des paniers
- **checkout-redis** (Redis) - Cache de sessions Checkout
- **rabbitmq** (RabbitMQ) - Message broker pour Orders

### Microservices
- **assets** (Nginx) - Serveur d'assets statiques (port 8001)
- **catalog** (Go/Gin) - Catalogue de produits (port 8002)
- **carts** (Java/Spring Boot) - Gestion des paniers (port 8003)
- **orders** (Java/Spring Boot) - Gestion des commandes (port 8004)
- **checkout** (Node.js/NestJS) - Processus de paiement (port 8005)
- **ui** (Java/Spring Boot) - Interface utilisateur principale (port 8888)

### Services de Test
- **e2e** - Tests end-to-end (Protractor)
- **load-generator** - Générateur de charge (Artillery)

## 📋 Prérequis

1. **Docker** et **Docker Compose** installés
2. **Java 17+** (pour construire les services Java)
3. **Go 1.19+** (pour construire le service Catalog)
4. **Node.js 16+** (pour construire le service Checkout)
5. **Maven** (via mvnw fourni)

## 🔨 Build & Démarrage

### Option 1: Build et lancer tous les services
```bash
docker-compose up --build
```

### Option 2: Build en arrière-plan et voir les logs
```bash
docker-compose up -d --build
docker-compose logs -f
```

### Option 3: Reconstruire les images sans démarrer
```bash
docker-compose build
```

## 🌐 Accès aux Services

Une fois démarrés, accédez aux services via:

| Service | URL | Port |
|---------|-----|------|
| **UI (Frontend)** | http://localhost:8888 | 8888 |
| **Assets** | http://localhost:8001 | 8001 |
| **Catalog API** | http://localhost:8002 | 8002 |
| **Carts API** | http://localhost:8003 | 8003 |
| **Orders API** | http://localhost:8004 | 8004 |
| **Checkout API** | http://localhost:8005 | 8005 |
| **RabbitMQ Management** | http://localhost:15672 (guest/guest) | 15672 |
| **Catalog DB** | localhost:3306 (user: catalog_user) | 3306 |
| **Orders DB** | localhost:3307 (user: orders_user) | 3307 |
| **Redis** | localhost:6379 | 6379 |
| **DynamoDB** | http://localhost:8000 | 8000 |

## ⚙️ Configuration

### Variables d'Environnement

Editez le fichier `.env` pour personnaliser:
```env
MYSQL_PASSWORD=votremotdepasse
COMPOSE_PROJECT_NAME=shop
```

### Ordre de Démarrage

Les services sont configurés avec des dépendances (`depends_on`) pour s'assurer qu'ils démarrent dans le bon ordre:

1. Services de données (catalog-db, orders-db, carts-db, checkout-redis, rabbitmq)
2. Microservices (assets, catalog, carts, orders, checkout)
3. UI (dépend de tous les autres)

## 🧪 Exécuter les Tests

### Tests E2E
```bash
docker-compose --profile test up e2e
```

### Générateur de Charge
```bash
docker-compose --profile load-test up load-generator
```

## 📊 Gestion des Conteneurs

### Voir les logs
```bash
# Tous les services
docker-compose logs -f

# Service spécifique
docker-compose logs -f ui

# Dernières 50 lignes
docker-compose logs --tail=50
```

### Arrêter les services
```bash
# Arrêter sans supprimer
docker-compose stop

# Arrêter et supprimer les conteneurs
docker-compose down

# Arrêter, supprimer les conteneurs ET les volumes
docker-compose down -v
```

### Vérifier le statut
```bash
docker-compose ps
```

## 🔍 Dépannage

### Le service ne démarre pas
Vérifiez les logs:
```bash
docker-compose logs <service_name>
```

### Erreur de connexion à la base de données
Attendez que le service DB soit sain:
```bash
docker-compose logs catalog-db
```

Les services ont des `healthcheck` configurés. Attendez ~30-60 secondes avant que tout soit opérationnel.

### Réinitialiser tout
```bash
docker-compose down -v
docker system prune -a
docker-compose up --build
```

## 🔗 Architecture Réseau

Tous les services sont sur le réseau `shop-network` (bridge), permettant la communication entre conteneurs par nom de service.

Les dépendances de service:
```
UI (aggregator)
├── Assets
├── Catalog (→ catalog-db)
├── Carts (→ carts-db)
├── Orders (→ orders-db, rabbitmq)
└── Checkout (→ checkout-redis, orders)
```

## 📦 Volumes de Persistance

Les données sont persistées dans les volumes nommés:
- `catalog-db-data` - Données Catalog
- `orders-db-data` - Données Orders
- `checkout-redis-data` - Cache Redis
- `rabbitmq-data` - Messages RabbitMQ

Pour préserver les données lors de `docker-compose stop`, les volumes ne sont supprimés que avec `docker-compose down -v`.

## 🛠️ Développement Local

Pour développer localement sans Docker:
1. Installez les dépendances (Maven, Go, Node.js)
2. Lancez seulement les services de données:
   ```bash
   docker-compose up -d catalog-db orders-db carts-db checkout-redis rabbitmq
   ```
3. Lancez vos services en local avec les variables d'environnement appropriées

## 📝 Notes Importantes

1. **Build Images**: La première exécution construira toutes les images. Cela peut prendre 5-10 minutes.
2. **Santé des Services**: Les services utilisent des healthchecks. Attendez que tous soient "healthy".
3. **Profils**: Les services `e2e` et `load-generator` ont le profil `test`/`load-test` et ne démarrent que si demandé.
4. **Réseau Interne**: Les services communiquent par nom (ex: `http://orders:8080`), pas par `localhost`.

## 🚀 Exemple de Flux Complet

```bash
# 1. Cloner le repo et se placer dans le répertoire
cd s12-docker-compose-project-main

# 2. Lancer tous les services
docker-compose up --build

# 3. Attendre ~60 secondes pour que tout démarre
# (Attendez "All services are healthy" dans les logs)

# 4. Ouvrir dans le navigateur
# http://localhost:8888

# 5. Voir les logs en temps réel
docker-compose logs -f

# 6. Pour arrêter
Ctrl+C ou docker-compose down
```
