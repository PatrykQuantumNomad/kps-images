# Makefile for Vault PKI Exporter
#
# Copyright 2024 Translucent Computing Inc.

# Variables
IMAGE_NAME := vault-pki-exporter
DOCKER_FILE := Dockerfile
COMPOSE_FILE := compose.yaml
VENOM_FILE := tests.yml

# Help target to display available commands
.PHONY: help
help:
	@awk 'BEGIN {FS = ":.*?## "} /^[a-zA-Z_-]+:.*?## / {printf "\033[36m%-30s\033[0m %s\n", $$1, $$2}' $(MAKEFILE_LIST)

# Build the Docker container
build: ## Build docker
	docker build -t $(IMAGE_NAME) -f $(DOCKER_FILE) .

# Run Venom tests
test: ## Run Venom tests
	venom run $(VENOM_FILE)

# Run the application using Docker Compose
run: ## Run docker compose
	docker-compose -f $(COMPOSE_FILE) up

# Clean up Docker artifacts
clean: ## Clean up docker compose
	docker-compose -f $(COMPOSE_FILE) down
	docker rmi $(IMAGE_NAME)