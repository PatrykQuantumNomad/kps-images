#!/usr/bin/env bats

setup() {
    # Ensure relative paths are resolved correctly.
    BASE_DIR="$(dirname "$BATS_TEST_FILENAME")"
    source "$BASE_DIR/../helper.sh"
}

@test "check_command should succeed for existing commands" { 
  run check_command ls echo
  [ "$status" -eq 0 ]
}

@test "check_command should fail for non-existing commands" {  
  run check_command nonexistingcommand
  [ "$status" -eq 1 ]
  [ "${lines[0]}" = "Error: nonexistingcommand is not installed." ]
}

@test "log should output with default INFO level" {
  run log "Test message"
  echo "Actual output: ${lines[0]}"
  [[ "${lines[0]}" =~ [0-9]{4}-[0-9]{2}-[0-9]{2}\ [0-9]{2}:[0-9]{2}:[0-9]{2}\ \[INFO\]:\ Test\ message ]]
}

@test "log should output with specified level" {
  run log ERROR "Error message"
  [[ "${lines[0]}" =~ [0-9]{4}-[0-9]{2}-[0-9]{2}\ [0-9]{2}:[0-9]{2}:[0-9]{2}\ \[ERROR\]:\ Error\ message ]]  
}

@test "error_exit should log an error message" {
  # Mock log function to prevent script exit
  log() {
    echo "$*"
  }
  run error_exit "Sample error"
  [[ "${lines[0]}" =~ "ERROR Sample error" ]]  
}
