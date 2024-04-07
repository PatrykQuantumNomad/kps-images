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
    local log_file="${LOG_FILE:-/kubert/logfile.log}"  # Default to /kubert/logfile.log if LOG_FILE is not set

    # Check if the first argument is a known log level
    for lvl in "${known_levels[@]}"; do
        if [[ $1 == "$lvl" ]]; then
            level=$1
            shift # Remove the first argument, so $2 becomes $1, etc.
            break
        fi
    done

    # Modify behavior if in test mode
    if [[ "$in_test_mode" == "true" ]]; then
        # Omit the timestamp entirely and write directly to the log file
        echo "[$level]: $*" >> "$log_file"
        return
    fi
    
    # Write the log with timestamp to the log file
    echo "$timestamp [$level]: $*" >> "$log_file"    
}

# Error Handling
error_exit() {
    log "ERROR" "$1"
    exit ${2:-1}
}