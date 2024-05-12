# Makefile for running Bats tests and generating coverage with kcov
#
# Copyright 2023 Translucent Computing Inc.

# Directories
TESTS_DIR := tests
COVERAGE_DIR := coverage
LIB_DIR := lib

# Test file to run, use like this: make tests TEST_FILE=tests/test_specific.bats
# If not specified, runs all tests in the TESTS_DIR.
TEST_FILE ?= $(TESTS_DIR)

# Pattern to filter tests, use like this: make tests TEST_PATTERN="specific test"
# Leave empty to run all tests within the TEST_FILE or TESTS_DIR.
TEST_PATTERN ?=

# Image name
DOCKER_IMAGE_NAME ?= my_kcov

# Shell command
SHELL_CMD ?= /bin/bash

# Docker run command
DOCKER_RUN_CMD := docker run --rm $(DOCKER_SECURITY_OPTS) \
	-v "$(shell pwd):/source"

# Docker security options
DOCKER_SECURITY_OPTS ?= --security-opt seccomp=unconfined

# Bats command
BATS := $(LIB_DIR)/bats-core/bin/bats

# kcov command, change to "kcov" if not using Docker
KCOV := $(DOCKER_RUN_CMD) $(DOCKER_IMAGE_NAME) kcov

# Paths to include/exclude in coverage
EXCLUDE_PATH := /source/$(LIB_DIR)

# Verbose mode (set VERBOSE=1 to enable)
ifeq ($(VERBOSE),1)
    Q :=
else
    Q := @
endif

# Help target to display available commands
.PHONY: help
help:
	@awk 'BEGIN {FS = ":.*?## "} /^[a-zA-Z_-]+:.*?## / {printf "\033[36m%-30s\033[0m %s\n", $$1, $$2}' $(MAKEFILE_LIST)

# Build custom Docker image
.PHONY: build-docker
build-docker: ## Build kcov container with additional tools
	$(Q)docker build -t $(DOCKER_IMAGE_NAME) ./support

# Target for running tests
.PHONY: tests
tests: ## Run bats and tests
	$(Q)if [ -z "$(TEST_PATTERN)" ]; then \
        $(BATS) $(TEST_FILE); \
    else \
        $(BATS) -f "$(TEST_PATTERN)" $(TEST_FILE); \
    fi

# Target for running tests with kcov
.PHONY: coverage
coverage: ## Run kcov and tests
	$(Q)$(KCOV) --exclude-path=$(EXCLUDE_PATH) /source/$(COVERAGE_DIR) /source/$(BATS) /source/$(TEST_FILE)

# Clean up coverage directory
.PHONY: clean
clean: ## Remove coverage dir
	$(Q)rm -rf $(COVERAGE_DIR)

# Dependency check
.PHONY: check-deps
check-deps: ## Check for required dependencies
	$(Q)command -v docker >/dev/null 2>&1 || { echo >&2 "Docker is not installed. Aborting."; exit 1; }
	$(Q)command -v awk >/dev/null 2>&1 || { echo >&2 "awk is not installed. Aborting."; exit 1; }
