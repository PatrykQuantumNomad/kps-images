#!/usr/bin/env bats

load '../lib/bats-support/load'
load '../lib/bats-assert/load'

setup() {
    # Ensure relative paths are resolved correctly.
    BASE_DIR="$(dirname "$BATS_TEST_FILENAME")"
    source "$BASE_DIR/../src/helper.sh"

    # Define a temporary log file for testing
    TEMP_LOG_FILE=$(mktemp)
    export LOG_FILE="$TEMP_LOG_FILE"
}

teardown() {
    # Clean up the temporary log file after tests
    rm -f "$TEMP_LOG_FILE"
}

@test "check_command should succeed for existing commands" { 
  run check_command ls echo
  assert_success
}

@test "check_command should fail for non-existing commands" {  
  run check_command nonexistingcommand
  assert_failure
  assert_output --partial "Error: nonexistingcommand is not installed."
}

@test "log should output with default INFO level" {
  run log "Test message"
  assert_success  
  [ "$(tail -n 1 $TEMP_LOG_FILE)" = "$(date +"%Y-%m-%d %T") [INFO]: Test message" ]
}

@test "log should output ERROR level to stderr" {
  run log ERROR "Error message"
  assert_success
  [ "$(tail -n 1 $TEMP_LOG_FILE)" = "$(date +"%Y-%m-%d %T") [ERROR]: Error message" ]  
}

@test "error_exit should log an error message and exit" {
  # Override the log function to prevent script exit and capture output for testing
  log() {
    if [[ "$1" == "ERROR" ]]; then
      >&2 echo "[ERROR]: $2"
    else
      echo "$@"
    fi
  }
  
  run error_exit "Sample error"
  assert_failure
  # Assuming error_exit outputs to stderr, which is included in $output by BATS
  assert_output --partial "[ERROR]: Sample error"
}