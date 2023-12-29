#!/bin/sh

# Log into gcloud with service account
#
# Copyright 2023 Translucent Computing Inc.

set -e

# Given SERVICE_ACCOUNT_JSON with the JSON string of a service account key,
# initialize the SA credentials.

# Trap handler to delete the temporary directory created by
# setup_trap_handler() and used by maketemp()
finish() {
  if [ -n "${DELETE_AT_EXIT:-}" ]; then
    rm -rf "${DELETE_AT_EXIT}"
  fi
}

# Create a temporary directory and store the path in DELETE_AT_EXIT.  Register
# a trap handler to automatically remove this temporary directory.  Intended
# for use with maketemp() to automatically clean up temporary files, especially
# those used to store credentials.
setup_trap_handler() {
  readonly DELETE_AT_EXIT="$(mktemp -d)"
  trap finish EXIT
}

# If DELETE_AT_EXIT is set (by setup_trap_handler), create a temporary file in
# the auto-cleaned up directory while avoiding overwriting TMPDIR for other
# processes.  Otherwise, create a temporary file or directory normally as per
# mktemp.
#
# shellcheck disable=SC2120 # (Arguments may be passed, e.g. maketemp -d)
maketemp() {
  if [ -n "${DELETE_AT_EXIT:-}" ]; then
    TMPDIR="${DELETE_AT_EXIT}" mktemp "$@"
  else
    mktemp "$@"
  fi
}

# Add service acocunt support for additional tools as needed, preferring the
# use of environment varialbes so that the variable may be removed and an
# instance service account with Google Managed Keys used instead.
init_credentials() {
  if [ -z "${SERVICE_ACCOUNT_JSON:-}" ]; then
    echo "Error: SERVICE_ACCOUNT_JSON must contain the JSON string (not the" >&2
    echo "file path) of the service account credentials.  For example:" >&2
    # shellcheck disable=SC2016
    echo 'export SERVICE_ACCOUNT_JSON=$(< ~/.credentials/my-sa-key.json)' >&2
    return 1
  fi

  local tmpfile
  # shellcheck disable=SC2119
  tmpfile="$(maketemp)"
  printf '%s' "${SERVICE_ACCOUNT_JSON}" > "${tmpfile}"

   # Rename tmpfile to have a .json extension
  local jsonfile="${tmpfile}.json"
  mv "${tmpfile}" "${jsonfile}"

  # Terraform and most other tools respect GOOGLE_CREDENTIALS
  export GOOGLE_CREDENTIALS="${SERVICE_ACCOUNT_JSON}"

  # gcloud variables
  export CLOUDSDK_AUTH_CREDENTIAL_FILE_OVERRIDE="${jsonfile}"

  # InSpec respects GOOGLE_APPLICATION_CREDENTIALS
  export GOOGLE_APPLICATION_CREDENTIALS="${jsonfile}"

  # Login to GCP
  gcloud auth activate-service-account --key-file="${GOOGLE_APPLICATION_CREDENTIALS}"

  # Extract the project ID from the service account key file
  GCLOUD_PROJECT_ID=$(jq -r '.project_id' "${GOOGLE_APPLICATION_CREDENTIALS}")

  # Check if the project ID was extracted successfully
  if [ -z "$GCLOUD_PROJECT_ID" ]; then
      echo "Error: Unable to extract project ID from the service account key file." >&2
      exit 1
  fi

  # Set the GCP project
  gcloud config set project "${GCLOUD_PROJECT_ID}"
}

setup_trap_handler
init_credentials
