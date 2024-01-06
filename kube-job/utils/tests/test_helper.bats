#!/usr/bin/env bats

@test "check_command should succeed for existing commands" {
  source ../helper.sh
  run check_command ls echo
  [ "$status" -eq 0 ]
}

@test "check_command should fail for non-existing commands" {
  source ../helper.sh
  run check_command nonexistingcommand
  [ "$status" -eq 1 ]
  [ "${lines[0]}" = "Error: nonexistingcommand is not installed." ]
}

@test "log should output with default INFO level" {
  source ../helper.sh
  run log "Test message"
  echo "Actual output: ${lines[0]}"
  [[ "${lines[0]}" =~ [0-9]{4}-[0-9]{2}-[0-9]{2}\ [0-9]{2}:[0-9]{2}:[0-9]{2}\ \[INFO\]:\ Test\ message ]]
}

@test "log should output with specified level" {
  source ../helper.sh
  run log ERROR "Error message"
  [[ "${lines[0]}" =~ [0-9]{4}-[0-9]{2}-[0-9]{2}\ [0-9]{2}:[0-9]{2}:[0-9]{2}\ \[ERROR\]:\ Error\ message ]]  
}

@test "error_exit should log an error message" {
  source ../helper.sh
  # Mock log function to prevent script exit
  log() {
    echo "$*"
  }
  run error_exit "Sample error"
  [[ "${lines[0]}" =~ "ERROR Sample error" ]]  
}
