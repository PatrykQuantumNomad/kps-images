# Makefile provide commands for local testing of the image build.
#
# Copyright 2024 Translucent Computing Inc.

# Default Configurations
IMAGE_NAME ?= kube-job-test
IMAGE_TAG ?= latest
BUILD_IMAGE = ${IMAGE_NAME}:${IMAGE_TAG}

# Help target to display available commands
.PHONY: help
help:
	@awk 'BEGIN {FS = ":.*?## "} /^[a-zA-Z_-]+:.*?## / {printf "\033[36m%-30s\033[0m %s\n", $$1, $$2}' $(MAKEFILE_LIST)

# Build the image for arm architecture
.PHONY: build_image
build_image: prepare_context ## Build the image
	@echo "Building image $(BUILD_IMAGE) for platforms linux/arm64..."
	docker build --build-arg ARCH=arm64 -t $(BUILD_IMAGE) .
	$(MAKE) clean_context

# Prepare the context directory
.PHONY: prepare_context
prepare_context: ## Prepare the context directory by copying necessary files
	@echo "Preparing context directory..."
	mkdir -p scripts
	cp -r ../common/scripts/src/* scripts/

# Clean up the context directory
.PHONY: clean_context
clean_context: ## Clean up the context directory after build
	@echo "Cleaning up context directory..."
	rm -rf scripts/