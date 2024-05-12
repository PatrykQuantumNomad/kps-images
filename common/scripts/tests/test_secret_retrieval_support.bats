#!/usr/bin/env sh

load '../lib/bats-support/load'
load '../lib/bats-assert/load'

setup() {
    # Ensure relative paths are resolved correctly.
    BASE_DIR="$(dirname "$BATS_TEST_FILENAME")"
    
    PATH="$BASE_DIR/mocks:$PATH"    
    
    source "$BASE_DIR/../src/sh/secret_retrieval_support.sh"

    # Define a temporary log file for testing
    TEMP_LOG_FILE=$(mktemp)
    export LOG_FILE="$TEMP_LOG_FILE"
}

teardown() {
    rm -f "$LOG_FILE"
}

@test "log_message logs a message to the log file and console" {
    run log_message "This is a test message"
    assert_success
    [ -f "$LOG_FILE" ]
    grep -q "This is a test message" "$LOG_FILE"
}

@test "log_message creates log file if it does not exist" {
    rm -f "$LOG_FILE"  # Ensure the log file does not exist
    run log_message "Creating log file test"
    [ "$status" -eq 0 ]
    [ -f "$LOG_FILE" ]
    grep -q "Creating log file test" "$LOG_FILE"
}

@test "log_message logs to console when LOG_FILE is not set" {
    export LOG_FILE=""
    run log_message "Logging to console only test"
    assert_success    
    echo "$output" | grep -q "Logging to console only test"    
}

@test "Test fetch_and_export_secret with valid parameters" {
    run fetch_and_export_secret "test-secret" "latest" "TEST_VAR" true "/tmp/env_file"    
    assert_success
    [ -f "/tmp/env_file" ]
    grep -q "TEST_VAR='mocked_secret_value'" "/tmp/env_file"
}

@test "Test multiple updates to env file with CSV content" {
    # Initialize the environment file with empty CSV
    : > /tmp/env_file

    # Run fetch_and_export_secret multiple times with different parameters
    run fetch_and_export_secret "first-secret" "latest" "FIRST_VAR" true "/tmp/env_file"
    assert_success
    run fetch_and_export_secret "second-secret" "latest" "SECOND_VAR" true "/tmp/env_file"
    assert_success
    run fetch_and_export_secret "third-secret" "latest" "THIRD_VAR" true "/tmp/env_file"
    assert_success

    cat /tmp/env_file

    # Check if the environment file exists and is not empty
    [ -f "/tmp/env_file" ]
    [ -s "/tmp/env_file" ]

    # Validate the JSON structure and content
    grep -q "FIRST_VAR='mocked_secret_value',SECOND_VAR='mocked_secret_value',THIRD_VAR='mocked_secret_value'" "/tmp/env_file"    
}

@test "Test fetch_and_export_secret with missing parameters" {
  run fetch_and_export_secret "test-secret" "latest"
  assert_failure 
}

@test "Test fetch_and_export_secret with missing secret name" {
    run fetch_and_export_secret "" "latest" "TEST_VAR" true "/tmp/env_file"
    [ "$status" -eq 1 ]
    echo "$output" | grep -q "Secret name not provided"
}

@test "Test fetch_and_export_secret with missing secret version" {
    run fetch_and_export_secret "test-secret" "" "TEST_VAR" true "/tmp/env_file"
    [ "$status" -eq 1 ]
    echo "$output" | grep -q "Version not provided"
}

@test "Test fetch_and_export_secret with invalid secret name or version" {
    run fetch_and_export_secret "invalid-secret" "latest" "TEST_VAR" true "/tmp/env_file"
    [ "$status" -eq 1 ]
    grep -q "Failed to retrieve secret" "$LOG_FILE"
}

@test "Test fetch_and_export_secret with unwritable env file" {
    run fetch_and_export_secret "test-secret" "latest" "TEST_VAR" true "/nonexistent/env_file"
    assert_failure   
}

@test "Test fetch_and_export_secret with missing environment variable name" {
    run fetch_and_export_secret "test-secret" "latest" "" true "/tmp/env_file"
    [ "$status" -eq 1 ]
    echo "$output" | grep -q "Environment variable name not provided"
}

@test "Test fetch_and_export_secret with write_to_file set to false" {
    run fetch_and_export_secret "test-secret" "latest" "TEST_VAR" false
    assert_success    
}

# kcov permission issues
# @test "Test fetch_and_export_secret logs failure when unable to write to file" {
#     # Ensure the file exists and remove write permissions to simulate failure
#     touch /tmp/env_file_no_write
#     chmod -w /tmp/env_file_no_write

#     # Log the initial state of the file permissions
#     ls -l /tmp/env_file_no_write
#     ls -l $(which kcov)

#     run fetch_and_export_secret "test-secret" "latest" "TEST_VAR" true "/tmp/env_file_no_write"
#     assert_failure
#     grep -q "Failed to write to file: /tmp/env_file_no_write" "$LOG_FILE"

#     # Clean up: Restore write permissions and remove the file
#     chmod +w /tmp/env_file_no_write
#     rm /tmp/env_file_no_write
# }

@test "Test fetch_and_save_k8s_secret with valid parameters" {
    mkdir -p "/tmp/k8s"
    run fetch_and_save_k8s_secret "test-secret" "default" "/tmp/k8s"
    assert_success
    [ -f "/tmp/k8s/ca.crt" ]
    [ -f "/tmp/k8s/tls.crt" ]
    [ -f "/tmp/k8s/tls.key" ]
}

@test "Test fetch_and_save_k8s_secret with missing secret name" {
    run fetch_and_save_k8s_secret "" "default" "/tmp/k8s"
    [ "$status" -eq 1 ]
    echo "$output" | grep -q "Secret name not provided"
}

@test "Test fetch_and_save_k8s_secret with missing namespace" {
    run fetch_and_save_k8s_secret "test-secret" "" "/tmp/k8s"
    [ "$status" -eq 1 ]
    echo "$output" | grep -q "Namespace not provided"
}

@test "Test fetch_and_save_k8s_secret with missing directory" {
    run fetch_and_save_k8s_secret "test-secret" "default" ""
    [ "$status" -eq 1 ]
    echo "$output" | grep -q "Directory path not provided"
}

@test "Test fetch_and_save_k8s_secret with invalid secret" {
    run fetch_and_save_k8s_secret "invalid-secret" "default" "/tmp/k8s"
    [ "$status" -eq 1 ]
    grep -q "Failed to fetch Kubernetes secret" "$LOG_FILE"
}

@test "fetch_and_save_k8s_secret creates directory if it does not exist" {
    # Define test parameters
    secret_name="test-secret"
    namespace="default"
    dir="/tmp/test_k8s"

    # Ensure the directory does not exist before running the test
    [ -d "$dir" ] && rm -r "$dir"

    # Call the function
    run fetch_and_save_k8s_secret "$secret_name" "$namespace" "$dir"

    # Assert: Check if the directory was created
    [ -d "$dir" ]

    # Cleanup
    rm -r "$dir"
}

@test "Test fetch_gke_cluster_credentials with valid parameters" {
    run fetch_gke_cluster_credentials "test-cluster" "us-central1-a" "test-project"  
    assert_success
}

@test "Test fetch_gke_cluster_credentials with missing cluster name" {
    run fetch_gke_cluster_credentials "" "us-central1-a" "test-project"  
    [ "$status" -eq 1 ]
    echo "$output" | grep -q "Cluster name not provided"
}

@test "Test fetch_gke_cluster_credentials with invalid cluster name" {
    run fetch_gke_cluster_credentials "invalid-cluster" "us-central1-a" "test-project"
    [ "$status" -eq 1 ]
    grep -q "Failed to fetch GKE cluster credentials for cluster: invalid-cluster, location: us-central1-a" "$LOG_FILE"
}

@test "handle_curl_response handles successful response" {
    status=0
    response='{"data": {"key": "value"}}'
    
    run handle_curl_response "$status" "$response"
    assert_success
}

@test "handle_curl_response handles curl failure" {
    status=1
    response='{"data": {"key": "value"}}'
    
    run handle_curl_response "$status" "$response"
    assert_failure
    grep -q "Curl request failed with status 1" "$LOG_FILE"
}

@test "handle_curl_response detects error in response" {
    status=0
    response='{"errors": ["error message"]}'
    
    run handle_curl_response "$status" "$response"
    assert_failure
    grep -q "Curl request failed with status 0" "$LOG_FILE"
}

@test "validate_vault_config succeeds when vault_token and vault_addr are set" {
    # Set the environment variables
    vault_token="test-token"
    vault_addr="http://vault-server"

    run validate_vault_config
    assert_success
}

@test "validate_vault_config fails when vault_token is not set" {
    # Unset vault_token and set vault_addr
    unset vault_token
    vault_addr="http://vault-server"

    run validate_vault_config    
    assert_failure
    echo "$output" | grep -q "Vault token or address is not set."    
}

@test "validate_vault_config fails when vault_addr is not set" {
    # Set vault_token and unset vault_addr
    vault_token="test-token"
    unset vault_addr

    run validate_vault_config
    assert_failure
    echo "$output" | grep -q "Vault token or address is not set."    
}

@test "validate_vault_config fails when both vault_token and vault_addr are not set" {
    # Unset both vault_token and vault_addr
    unset vault_token
    unset vault_addr

    run validate_vault_config
    assert_failure
    echo "$output" | grep -q "Vault token or address is not set."
}

@test "read_kv2_secret fetches latest version successfully" {
    # Mocking validate_vault_config to always return success
    validate_vault_config() {
        return 0
    }

    # Mocking log_message to avoid actual logging
    log_message() {
        :
    }

    # Mocking curl to simulate fetching the latest secret version
    curl() {
        echo '{"data": {"data": {"key": "value"}}}'
        return 0
    }

    vault_token="test-token"
    vault_addr="http://vault-server"
    kv_path="secret"
    secret_path="mysecret"
    version="-"

    run read_kv2_secret "$vault_token" "$vault_addr" "$kv_path" "$secret_path" "$version"
    assert_success
    echo "$output" | jq -e '.key == "value"' > /dev/null
}

@test "read_kv2_secret fetches specific version successfully" {
    # Mocking validate_vault_config to always return success
    validate_vault_config() {
        return 0
    }

    # Mocking log_message to avoid actual logging
    log_message() {
        :
    }

    # Mocking curl to simulate fetching a specific secret version
    curl() {
        echo '{"data": {"data": {"key": "value"}}}'
        return 0
    }

    vault_token="test-token"
    vault_addr="http://vault-server"
    kv_path="secret"
    secret_path="mysecret"
    version="1"

    run read_kv2_secret "$vault_token" "$vault_addr" "$kv_path" "$secret_path" "$version"
    assert_success
    echo "$output" | jq -e '.key == "value"' > /dev/null
}

@test "read_kv2_secret fails with invalid version" {
    vault_token="test-token"
    vault_addr="http://vault-server"
    kv_path="secret"
    secret_path="mysecret"
    version="invalid"

    run read_kv2_secret "$vault_token" "$vault_addr" "$kv_path" "$secret_path" "$version"
    assert_failure
    echo "$output" | grep -q "Error: version must be a positive integer or -"
}

@test "read_kv2_secret fails with validation error" {
    # Mocking validate_vault_config to return failure
    validate_vault_config() {
        return 1
    }

    # Mocking log_message to avoid actual logging
    log_message() {
        :
    }

    vault_token="test-token"
    vault_addr="http://vault-server"
    kv_path="secret"
    secret_path="mysecret"
    version="-"

    run read_kv2_secret "$vault_token" "$vault_addr" "$kv_path" "$secret_path" "$version"
    assert_failure
}

@test "read_kv2_secret handles curl error" {
    # Mocking validate_vault_config to always return success
    validate_vault_config() {
        return 0
    }

    # Mocking curl to simulate an error
    curl() {
        echo '{"errors": ["error message"]}'
        return 1
    }

    vault_token="test-token"
    vault_addr="http://vault-server"
    kv_path="secret"
    secret_path="mysecret"
    version="-"

    run read_kv2_secret "$vault_token" "$vault_addr" "$kv_path" "$secret_path" "$version"
    assert_failure
    grep -q "Curl request failed" "$LOG_FILE"
}

@test "read_kv2_secret handles additional curl options correctly" {
    # Mocking validate_vault_config to always return success
    validate_vault_config() {
        return 0
    }

    # Mocking log_message to avoid actual logging
    log_message() {
        :
    }

    # Create a temporary file to capture curl arguments
    temp_file="$(mktemp)"

    # Mocking curl to capture options
    curl() {
        printf "%s " "$@" >> "$temp_file"
        echo '{"data": {"data": {"key": "value"}}}'        
        return 0
    }

    vault_token="test-token"
    vault_addr="http://vault-server"
    kv_path="secret"
    secret_path="mysecret"
    version="-"
    curl_opts="-s -H 'Additional-Header: value'"

    run read_kv2_secret "$vault_token" "$vault_addr" "$kv_path" "$secret_path" "$version" $curl_opts    
    assert_success
    
    captured_curl_args=$(<"$temp_file")
    echo "$captured_curl_args"
    # Clean up the temporary file
    rm -f "$temp_file"

    # Assert that curl_opts are part of the captured arguments
    [[ "$captured_curl_args" == *"-s -H Additional-Header: value"* ]]    
}

@test "read_kv2_secret handles multiple additional curl options" {
    # Mocking validate_vault_config to always return success
    validate_vault_config() {
        return 0
    }

    # Mocking log_message to avoid actual logging
    log_message() {
        :
    }

    # Create a temporary file to capture curl arguments
    temp_file="$(mktemp)"

    # Mocking curl to capture options
    curl() {
        printf "%s " "$@" >> "$temp_file"
        echo '{"data": {"data": {"key": "value"}}}'
        return 0
    }

    vault_token="test-token"
    vault_addr="http://vault-server"
    kv_path="secret"
    secret_path="mysecret"
    version="1"
    curl_opts="--connect-timeout 10 -s"

    run read_kv2_secret "$vault_token" "$vault_addr" "$kv_path" "$secret_path" "$version" $curl_opts
    assert_success

    captured_curl_args=$(<"$temp_file")
    echo "$captured_curl_args"
    # Clean up the temporary file
    rm -f "$temp_file"

    # Assert that curl_opts are part of the captured arguments
    [[ "$captured_curl_args" == *"--connect-timeout 10 -s"* ]]    
}

@test "read_kv2_secret constructs and executes curl command correctly" {
    # Mocking validate_vault_config to always return success
    validate_vault_config() {
        return 0
    }

    # Mocking log_message to avoid actual logging
    log_message() {
        :
    }

    # Create a temporary file to capture curl command
    temp_file="$(mktemp)"

    # Mocking curl to capture the full command and write to a temp file
    curl() {
        printf "%s " "$@" > "$temp_file"
        echo '{"data": {"data": {"key": "value"}}}'
        return 0
    }

    vault_token="test-token"
    vault_addr="http://vault-server"
    kv_path="secret"
    secret_path="mysecret"
    version="1"
    curl_opts="--silent --location"

    run read_kv2_secret "$vault_token" "$vault_addr" "$kv_path" "$secret_path" "$version" $curl_opts
    assert_success

    captured_curl_command=$(<"$temp_file")
    echo "$captured_curl_command"
    # Clean up the temporary file
    rm -f "$temp_file"

    # Assert that the full curl command is constructed correctly
    expected_curl_command="--silent --location --header X-Vault-Token: $vault_token --request GET $vault_addr/v1/$kv_path/data/$secret_path?version=$version"
    [[ "$captured_curl_command" == *"$expected_curl_command"* ]]
}
