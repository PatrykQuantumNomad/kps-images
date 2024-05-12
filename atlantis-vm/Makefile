# Makefile provide commands for local testing of the image build.
#
# Copyright 2023 Translucent Computing Inc.

# Default Configurations
BUILDER_NAME ?= atlantis-builder
PLATFORMS ?= linux/arm64,linux/amd64
IMAGE_NAME ?= atlantis-test
IMAGE_TAG ?= latest
BUILD_IMAGE = ${IMAGE_NAME}:${IMAGE_TAG}

# Help target to display available commands
.PHONY: help
help:
	@awk 'BEGIN {FS = ":.*?## "} /^[a-zA-Z_-]+:.*?## / {printf "\033[36m%-30s\033[0m %s\n", $$1, $$2}' $(MAKEFILE_LIST)

# Step 1: Create a buildx builder
.PHONY: create_builder
create_builder: ## Step 1: Create a buildx builder
	@echo "Creating buildx builder..."
	docker buildx create --name $(BUILDER_NAME) --platform $(PLATFORMS)

# Step 2: Use the buildx builder
.PHONY: use_builder
use_builder: ## Step 2: Use the buildx builder
	@echo "Using builder $(BUILDER_NAME)..."
	docker buildx use $(BUILDER_NAME)

# Step 3: Inspect the builder and bootstrap it
.PHONY: inspect_builder
inspect_builder: ## Step 3: Inspect the builder and bootstrap it
	@echo "Inspecting and bootstrapping builder..."
	docker buildx inspect --bootstrap

# Build the image for multiple architectures
.PHONY: build_atlantis_image
build_atlantis_image: prepare_context ## Build the image for multiple architectures
	@echo "Building $(BUILD_IMAGE) for platforms $(PLATFORMS)..."
	docker buildx build --platform $(PLATFORMS) -t $(BUILD_IMAGE) -f Dockerfile .
	$(MAKE) clean_context

# Build the image for arm architecture
.PHONY: build_atlantis_image_arm
build_atlantis_image_arm: prepare_context ## Build the image for arm architecture
	@echo "Building image $(BUILD_IMAGE) for platforms linux/arm64..."
	docker buildx build --platform linux/arm64 -t $(BUILD_IMAGE) -f Dockerfile --load .
	$(MAKE) clean_context

# Prepare the context directory
.PHONY: prepare_context
prepare_context: ## Prepare the context directory by copying necessary files
	@echo "Preparing context directory..."
	mkdir -p utils
	cp -r ../common/scripts/src/* utils/

# Clean up the context directory
.PHONY: clean_context
clean_context: ## Clean up the context directory after build
	@echo "Cleaning up context directory..."
	rm -rf utils/