.PHONY: help up up-bg down logs ps build rebuild restart clean health test load-test

# Colors for output
BLUE := \033[0;34m
GREEN := \033[0;32m
YELLOW := \033[0;33m
RED := \033[0;31m
NC := \033[0m # No Color

help:
	@echo "╔════════════════════════════════════════════════════════════════╗"
	@echo "║    Makefile - Docker Compose Helper (Shop Microservices)      ║"
	@echo "╚════════════════════════════════════════════════════════════════╝"
	@echo ""
	@echo "$(BLUE)TARGETS:$(NC)"
	@echo "  make up              Start all services in foreground"
	@echo "  make up-bg           Start services in background"
	@echo "  make down            Stop and remove containers"
	@echo "  make logs            Show live logs from all services"
	@echo "  make logs-ui         Show UI service logs"
	@echo "  make logs-catalog    Show Catalog service logs"
	@echo "  make logs-carts      Show Carts service logs"
	@echo "  make logs-orders     Show Orders service logs"
	@echo "  make logs-checkout   Show Checkout service logs"
	@echo "  make ps              Show running containers"
	@echo "  make build           Build all service images"
	@echo "  make rebuild         Rebuild all images (no cache)"
	@echo "  make restart         Restart all services"
	@echo "  make shell-ui        Open shell in UI container"
	@echo "  make shell-catalog   Open shell in Catalog container"
	@echo "  make test            Run E2E tests"
	@echo "  make load-test       Run load testing"
	@echo "  make clean           Remove all containers/volumes"
	@echo "  make health          Check services health"
	@echo "  make help            Show this help message"
	@echo ""

up:
	@echo "$(GREEN)🚀 Starting all services...$(NC)"
	docker-compose up --build

up-bg:
	@echo "$(GREEN)🚀 Starting services in background...$(NC)"
	docker-compose up -d --build
	@echo "$(GREEN)✅ Services started!$(NC)"
	@docker-compose ps

down:
	@echo "$(YELLOW)⏹️  Stopping services...$(NC)"
	docker-compose down
	@echo "$(GREEN)✅ Services stopped!$(NC)"

logs:
	@echo "$(BLUE)📋 Showing live logs...$(NC)"
	docker-compose logs -f

logs-%:
	@echo "$(BLUE)📋 Showing logs for $*...$(NC)"
	docker-compose logs -f $*

ps:
	@echo "$(BLUE)📊 Services Status:$(NC)"
	docker-compose ps

build:
	@echo "$(GREEN)🔨 Building images...$(NC)"
	docker-compose build
	@echo "$(GREEN)✅ Build complete!$(NC)"

rebuild:
	@echo "$(YELLOW)🔨 Rebuilding images (no cache)...$(NC)"
	docker-compose build --no-cache
	@echo "$(GREEN)✅ Rebuild complete!$(NC)"

restart:
	@echo "$(YELLOW)🔄 Restarting services...$(NC)"
	docker-compose restart
	@echo "$(GREEN)✅ Services restarted!$(NC)"

shell-%:
	@echo "$(GREEN)🐚 Opening shell in $*...$(NC)"
	docker-compose exec $* sh

test:
	@echo "$(GREEN)🧪 Running E2E tests...$(NC)"
	docker-compose --profile test up --build e2e
	@echo "$(GREEN)✅ Tests complete!$(NC)"

load-test:
	@echo "$(GREEN)⚡ Running load tests...$(NC)"
	docker-compose --profile load-test up --build load-generator
	@echo "$(GREEN)✅ Load test complete!$(NC)"

clean:
	@echo "$(RED)🗑️  Cleaning up all containers and volumes...$(NC)"
	docker-compose down -v
	docker system prune -a -f
	@echo "$(GREEN)✅ Cleanup complete!$(NC)"

health:
	@echo "$(GREEN)💚 Checking services health...$(NC)"
	docker-compose ps
	@echo ""
	@echo "$(BLUE)Service Health Checks:$(NC)"
	@for service in ui assets catalog carts orders checkout; do \
		if docker-compose exec -T $$service sh -c "curl -s http://localhost:8080/health" >/dev/null 2>&1; then \
			echo "  $(GREEN)✅$(NC) $$service"; \
		else \
			echo "  $(YELLOW)⏳$(NC) $$service"; \
		fi; \
	done

.DEFAULT_GOAL := help
