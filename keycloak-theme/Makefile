# Makefile provide commands for local testing of the image build.
#
# Copyright 2024 Translucent Computing Inc.

# Default Configurations
IMAGE_NAME ?= keycloak-theme
IMAGE_TAG ?= latest
BUILD_IMAGE = ${IMAGE_NAME}:${IMAGE_TAG}
DOCKER_COMPOSE_FILE = docker-compose.yaml
ENV_FILE = local.env
IMPORT_SCRIPT = scripts/import-realm.sh
EXPORT_SCRIPT = scripts/export-realm.sh

# Help target to display available commands
.PHONY: help
help:
	@awk 'BEGIN {FS = ":.*?## "} /^[a-zA-Z_-]+:.*?## / {printf "\033[36m%-30s\033[0m %s\n", $$1, $$2}' $(MAKEFILE_LIST)

# Build the image for arm architecture
.PHONY: build_image
build_image: ## Build the image
	@echo "Building image $(BUILD_IMAGE) for platforms linux/amd64..."
	docker build --build-arg ARCH=amd64 -t $(BUILD_IMAGE) .	

# Start Docker Compose
.PHONY: start
start: ## Start Docker Compose
	@echo "Starting Docker Compose..."
	docker-compose --env-file $(ENV_FILE) -f $(DOCKER_COMPOSE_FILE) up -d

# Stop Docker Compose
.PHONY: stop
stop: ## Stop Docker Compose
	@echo "Stopping Docker Compose..."
	docker-compose --env-file $(ENV_FILE) -f $(DOCKER_COMPOSE_FILE) down

# Restart Docker Compose
.PHONY: restart
restart: stop start ## Restart Docker Compose

# Clean up Docker Compose volumes
.PHONY: clean
clean: ## Clean up Docker Compose volumes
	@echo "Cleaning up Docker Compose volumes..."
	docker-compose --env-file $(ENV_FILE) -f $(DOCKER_COMPOSE_FILE) down -v

# Import realm into Keycloak
.PHONY: import_realm
import_realm: ## Import the realm into Keycloak
	@echo "Importing realm into Keycloak..."
	./$(IMPORT_SCRIPT)

# Export realm into Keycloak
.PHONY: import_realm
export_realm: ## Export the master realm from Keycloak
	@echo "Exporting master realm from Keycloak..."
	./$(EXPORT_SCRIPT)