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

set -e

# Path to the environment file
ENV_FILE="/home/atlantis/env_var.sh"

# Configure gcloud
/usr/local/bin/gcloud_setup.sh

# Function to fetch and export a secret
fetch_and_export_secret() {
    secret_name=$1
    version=$2
    env_var_name=$3
    write_to_file=$4

    echo "Retrieving secret: $secret_name (version $version)"
    secret_value=$(gcloud secrets versions access $version --secret="$secret_name")
    if [ $? -eq 0 ]; then
        export $env_var_name="$secret_value"        
        echo "Exported $env_var_name"

        if [ "$write_to_file" = true ]; then
            echo "export $env_var_name='$secret_value'" >> "$ENV_FILE"
            echo "Written $env_var_name to file"
        fi
    else
        echo "Failed to retrieve secret: $secret_name"
    fi
}

# Ensure the environment file is empty or create it if it doesn't exist
> "$ENV_FILE"

# Fetch each secret, export it, and write some to the env file
fetch_and_export_secret "tc-tekstack-kps-infracost-sm" "1" "INFRACOST_API_KEY" true
fetch_and_export_secret "tc-tekstack-kps-bitbucket-username-sm" "1" "ATLANTIS_BITBUCKET_USER" false
fetch_and_export_secret "tc-tekstack-kps-bitbucket-password-sm" "1" "ATLANTIS_BITBUCKET_TOKEN" false
fetch_and_export_secret "tc-tekstack-kps-atlantis-api-sm" "1" "ATLANTIS_API_SECRET" false
fetch_and_export_secret "tc-tekstack-kps-atlantis-web-username-sm" "1" "ATLANTIS_WEB_USERNAME" false
fetch_and_export_secret "tc-tekstack-kps-atlantis-web-password-sm" "1" "ATLANTIS_WEB_PASSWORD" false
fetch_and_export_secret "tc-tekstack-kps-kubert-slack-token-sm" "1" "ATLANTIS_SLACK_TOKEN" true

# Execute the original entrypoint script with the desired command
exec docker-entrypoint.sh server
