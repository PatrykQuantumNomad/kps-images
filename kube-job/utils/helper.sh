#!/usr/bin/env bash

# Script Name: helper.sh
# Description: This script provides common utility functions for the Bash framework.
# 
# Copyright 2024 Translucent Computing Inc.

# Bash safeties: exit on error, no unset variables, pipelines can't hide errors
set -o errexit -o nounset -o pipefail

# Function to check for required commands
check_command() {
    for cmd in "$@"; do
        if ! command -v "$cmd" &> /dev/null; then
            echo "Error: $cmd is not installed." >&2
            exit 1
        fi
    done
}

# Function to log messages
log() {
    local known_levels=("INFO" "ERROR" "WARN" "DEBUG")
    local level="INFO"  # Default log level
    local timestamp=$(date +"%Y-%m-%d %T")
    local in_test_mode="${LOG_TEST_MODE:-false}"
    local msg_output

    # Check if the first argument is a known log level
    for lvl in "${known_levels[@]}"; do
        if [[ $1 == "$lvl" ]]; then
            level=$1
            shift # Remove the first argument, so $2 becomes $1, etc.
            break
        fi
    done

    # Determine output destination based on log level
    if [[ "$level" == "ERROR" ]]; then
        msg_output=">&2"
    else
        msg_output=">&1"
    fi

    # Modify behavior if in test mode
    if [[ "$in_test_mode" == "true" ]]; then
        # Omit the timestamp entirely
        eval echo "[$level]: $*" $msg_output
        return
    fi
    
    # Use eval to handle redirection properly
    eval echo "\"$timestamp [$level]: $*\"" $msg_output    
}

# Error Handling
error_exit() {
    log "ERROR" "$1"
    exit ${2:-1}
}