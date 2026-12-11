# Docker Compose Architecture

## System Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                        Load Balancer / Router                    │
│                   (Reverse Proxy - Optional)                     │
└──────────────────────────┬──────────────────────────────────────┘
                           │
                    ┌──────▼──────┐
                    │   UI (8888)  │ ◄─── Port d'accès utilisateur
                    │   Port:8080  │
                    └──────┬───┬──────┬─────────────┐
                           │   │      │             │
        ┌──────────┬────────┘   │      │             │
        │          │            │      │             │
   ┌────▼──┐  ┌───▼────┐  ┌────▼──┐ ┌┴───────┐  ┌──▼──────┐
   │Assets │  │Catalog │  │ Carts │ │Orders  │  │Checkout │
   │(8001) │  │ (8002) │  │(8003) │ │(8004)  │  │ (8005)  │
   │ Nginx │  │Go/Gin  │  │ Java  │ │ Java   │  │ Node.js │
   └─┬───┬─┘  └───┬─┬──┘  └───┬───┘ └────┬───┘  └────┬────┘
     │   │        │ │          │          │           │
  ┌──────────┐    │ │          │      ┌───┴───┬──────┤
  │  Redis   │    │ │          │      │       │      │
  │  (6379)  │    │ │          │      │       │      │
  └────┬─────┘    │ │          │      │       │      │
       │          │ │          │      │       │      │
       │      ┌───▼─▼──┐   ┌───▼─┐   │   ┌────▼───┐ │
       └──────┤catalog-db  │orders-db├───┤ RabbitMQ │ │
              │ MariaDB  │  MariaDB  │   │   (5672) │ │
              └────────┬─┘  └────────┘   └──────────┘ │
                       │                              │
                   ┌───▼────┐                      ┌──▼────────┐
                   │carts-db│                      │DynamoDB   │
                   │DynamoDB│                      │Local      │
                   └────────┘                      │(8000)     │
                                                   └───────────┘
```

## Services et Ports

| Service | Type | Port Interne | Port Hôte | Technologie | Persistance |
|---------|------|--------------|-----------|-------------|-------------|
| **UI** | Frontend | 8080 | 8888 | Java/Spring Boot | Aucune |
| **Assets** | Web Server | 8080 | 8001 | Nginx | Aucune |
| **Catalog** | Backend API | 8080 | 8002 | Go/Gin | MariaDB |
| **Carts** | Backend API | 8080 | 8003 | Java/Spring Boot | DynamoDB |
| **Orders** | Backend API | 8080 | 8004 | Java/Spring Boot | MariaDB |
| **Checkout** | Backend API | 8080 | 8005 | Node.js/NestJS | Redis |
| **RabbitMQ Admin** | Web UI | 15672 | 15672 | RabbitMQ | RabbitMQ Data |
| **RabbitMQ Broker** | Broker | 5672 | 5672 | RabbitMQ | RabbitMQ Data |

## Data Services

| Service | Image | Port | Login | Données |
|---------|-------|------|-------|---------|
| **catalog-db** | mariadb:10.9 | 3306 → 3306 | user: `catalog_user` | Database: `sampledb` |
| **orders-db** | mariadb:10.9 | 3306 → 3307 | user: `orders_user` | Database: `orders` |
| **carts-db** | amazon/dynamodb-local:1.20.0 | 8000 → 8000 | Aucune auth | In-memory |
| **checkout-redis** | redis:6-alpine | 6379 → 6379 | Aucune auth | En-memory cache |
| **rabbitmq** | rabbitmq:3-management | 5672 → 5672 | guest/guest | Persistent queues |

## Flux de Données

### 1. Requête Utilisateur
```
User Browser (8888)
    ↓
UI Service (8080)
    ├→ Catalog Service (pour les produits)
    ├→ Assets Service (pour images/CSS)
    ├→ Carts Service (pour gestion panier)
    └→ Checkout Service (pour paiement)
```

### 2. Panier → Commande
```
UI → Carts Service
         ↓
    Panier stocké dans DynamoDB Local
```

### 3. Processus de Paiement
```
UI → Checkout Service (Node.js/NestJS)
         ├→ Redis (sessions)
         └→ Orders Service (validation)
                ├→ MariaDB (persistance)
                └→ RabbitMQ (notification)
```

### 4. Catalogue Produits
```
UI → Catalog Service (Go/Gin)
         ↓
     MariaDB (sampledb)
```

## Dépendances de Démarrage

```
Phase 1: Données (Parallèle - démarrage immédiat)
├─ catalog-db (MariaDB)
├─ orders-db (MariaDB)
├─ carts-db (DynamoDB Local)
├─ checkout-redis (Redis)
└─ rabbitmq (RabbitMQ)

Phase 2: Services Simples (Après données saines)
├─ assets (Nginx) - Pas de dépendances données
├─ catalog (Go) - Attend catalog-db
└─ carts (Java) - Attend carts-db

Phase 3: Services Complexes
├─ orders (Java) - Attend orders-db + rabbitmq
└─ checkout (Node.js) - Attend checkout-redis + orders

Phase 4: Agrégateur
└─ ui (Java) - Attend TOUS les autres services
```

## Variables d'Environnement Critiques

### Connectivité Inter-services
```
ENDPOINTS_CATALOG=http://catalog:8080
ENDPOINTS_CARTS=http://carts:8080
ENDPOINTS_ORDERS=http://orders:8080
ENDPOINTS_CHECKOUT=http://checkout:8080
ENDPOINTS_ASSETS=http://assets:8080
```

### Base de Données
```
SPRING_DATASOURCE_URL=jdbc:mariadb://catalog-db:3306/sampledb
DB_ENDPOINT=catalog-db:3306
REDIS_URL=redis://checkout-redis:6379
CARTS_DYNAMODB_ENDPOINT=http://carts-db:8000
```

### Message Broker
```
SPRING_RABBITMQ_HOST=rabbitmq
SPRING_RABBITMQ_PORT=5672
SPRING_RABBITMQ_USERNAME=guest
SPRING_RABBITMQ_PASSWORD=guest
```

## Profils et Services Optionnels

### Profile: `test`
Services inclus seulement avec `--profile test`:
- **e2e**: Tests end-to-end Protractor
```bash
docker-compose --profile test up e2e
```

### Profile: `load-test`
Services inclus seulement avec `--profile load-test`:
- **load-generator**: Tests de charge Artillery
```bash
docker-compose --profile load-test up load-generator
```

## Healthchecks

Tous les services de données incluent des healthchecks:

```yaml
- catalog-db: mysqladmin ping
- orders-db: mysqladmin ping
- carts-db: curl http://localhost:8000/
- checkout-redis: redis-cli ping
- rabbitmq: rabbitmq-diagnostics ping
```

Ceux-ci garantissent que les services ne démarrent que quand les dépendances sont prêtes.

## Réseau

Tous les services partagent le réseau `shop-network` (driver bridge).

Les services se découvrent par nom de service (DNS interne Docker).

**Exemples de communication interne:**
- `http://catalog:8080/api/catalog/products`
- `jdbc:mariadb://catalog-db:3306/sampledb`
- `redis://checkout-redis:6379`
- `amqp://guest:guest@rabbitmq:5672`

## Volumes de Persistance

Tous les volumes utilisent des drivers nommés:

```
catalog-db-data:/var/lib/mysql          → Stockage Catalog DB
orders-db-data:/var/lib/mysql           → Stockage Orders DB
checkout-redis-data:/data                → AOF Redis
rabbitmq-data:/var/lib/rabbitmq         → Queues RabbitMQ
```

## Stratégies de Restart

- **Services**: `restart_policy: unless-stopped` (implicite)
- **Pas d'autorestart** pour e2e et load-generator (one-off tasks)

## Limits Ressources (Optionnels)

Pour un contrôle plus fin, ajoutez dans le compose:

```yaml
services:
  ui:
    deploy:
      resources:
        limits:
          cpus: '1.0'
          memory: 512M
        reservations:
          cpus: '0.5'
          memory: 256M
```

## Logging

Utiliser `docker-compose logs` pour:
- Tous les logs: `docker-compose logs -f`
- Un service: `docker-compose logs -f ui`
- Avec timestamps: `docker-compose logs -f -t`
- Dernières N lignes: `docker-compose logs --tail=100`
