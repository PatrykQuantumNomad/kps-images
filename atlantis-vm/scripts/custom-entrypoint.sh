#!/bin/sh

# Configure Google Cloud environment and retrieve secrets for Atlantis server.
#
# Copyright 2023 Translucent Computing Inc.

set -eu # Exit immediately if a command exits with a non-zero status or an undefined variable is used.

# Path to the environment file
# Define paths for environment and log files
ENV_FILE="/home/atlantis/env_var.csv"
LOG_DIR="/home/atlantis/log/"
LOG_FILE="$LOG_DIR/audit.log"

# Ensure log directory exists
if [ ! -d "$LOG_DIR" ]; then
    mkdir -p "$LOG_DIR"
fi

# Initialize environment file
: > "$ENV_FILE"

# Configure gcloud
/kubert/scripts/gcloud_setup.sh

# Import the functions
. /kubert/utils/sh/secret_retrieval_support.sh

# Fetch each secret, export it, and write some to the env file
fetch_and_export_secret "tc-tekstack-kps-infracost-sm" "latest" "INFRACOST_API_KEY" true "$ENV_FILE"
fetch_and_export_secret "tc-tekstack-kps-bitbucket-username-sm" "1" "ATLANTIS_BITBUCKET_USER" false
fetch_and_export_secret "tc-tekstack-kps-bitbucket-password-sm" "latest" "ATLANTIS_BITBUCKET_TOKEN" false
fetch_and_export_secret "tc-tekstack-kps-atlantis-api-sm" "1" "ATLANTIS_API_SECRET" false
fetch_and_export_secret "tc-tekstack-kps-atlantis-web-username-sm" "1" "ATLANTIS_WEB_USERNAME" false
fetch_and_export_secret "tc-tekstack-kps-atlantis-web-password-sm" "latest" "ATLANTIS_WEB_PASSWORD" false 
fetch_and_export_secret "tc-tekstack-kps-kubert-slack-token-sm" "latest" "ATLANTIS_SLACK_TOKEN" true "$ENV_FILE"
fetch_and_export_secret "tc-tekstack-kps-openai-api-key-sm" "latest" "OPENAI_API_KEY" true "$ENV_FILE"

# Python libs with pipx
CHECKOV_VERSION=3.2.179

pipx ensurepath
#Install Checkov
pipx install --force checkov==${CHECKOV_VERSION}

# Test install
checkov -v

# Execute the original entrypoint script with the desired command
exec docker-entrypoint.sh server
