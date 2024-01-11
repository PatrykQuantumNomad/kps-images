#!/bin/sh

# Script Description:
# This script is designed to configure a Google Cloud environment and retrieve secrets for the Atlantis server. 
# It performs the following key tasks:
#   1. Sets the script to exit immediately if any command returns a non-zero exit status.
#   2. Specifies the path to an environment file where certain environment variables will be stored.
#   3. Executes a gcloud setup script to configure Google Cloud SDK.
#   4. Defines a function 'fetch_and_export_secret' for retrieving secrets from Google Cloud Secret Manager.
#      - This function takes four parameters: the secret name, its version, the environment variable name to store the secret, 
#        and a flag to determine if the secret should also be written to an environment file.
#      - The retrieved secrets are exported as environment variables. Optionally, they are also written to a specified file.
#   5. Clears the content of the environment file at the beginning, ensuring it's ready for new entries.
#   6. Fetches various secrets, exports them as environment variables, and conditionally writes some of them to the environment file.
#   7. Finally, the script executes the Atlantis server by calling 'docker-entrypoint.sh' with the 'server' argument.
#
# Copyright 2023 Translucent Computing Inc.

set -eu # Exit immediately if a command exits with a non-zero status or an undefined variable is used.

# Path to the environment file
ENV_FILE="/home/atlantis/env_var.sh"

# Create log dir for audit logs
if [ ! -d "/home/atlantis/log/" ]; then
    mkdir -p /home/atlantis/log/
fi

# Log file path
LOG_FILE="/home/atlantis/log/audit.log"

# Configure gcloud
/kubert/scripts/gcloud_setup.sh

# Import the functions
. /kubert/scripts/support.sh

# Ensure the environment file is empty or create it if it doesn't exist
> "$ENV_FILE"

# Fetch each secret, export it, and write some to the env file
fetch_and_export_secret "tc-tekstack-kps-infracost-sm" "latest" "INFRACOST_API_KEY" true "$ENV_FILE"
fetch_and_export_secret "tc-tekstack-kps-bitbucket-username-sm" "1" "ATLANTIS_BITBUCKET_USER" false
fetch_and_export_secret "tc-tekstack-kps-bitbucket-password-sm" "latest" "ATLANTIS_BITBUCKET_TOKEN" false
fetch_and_export_secret "tc-tekstack-kps-atlantis-api-sm" "1" "ATLANTIS_API_SECRET" false
fetch_and_export_secret "tc-tekstack-kps-atlantis-web-username-sm" "1" "ATLANTIS_WEB_USERNAME" false
fetch_and_export_secret "tc-tekstack-kps-atlantis-web-password-sm" "latest" "ATLANTIS_WEB_PASSWORD" false 
fetch_and_export_secret "tc-tekstack-kps-kubert-slack-token-sm" "latest" "ATLANTIS_SLACK_TOKEN" true "$ENV_FILE"

# Execute the original entrypoint script with the desired command
exec docker-entrypoint.sh server
