#!/usr/bin/env bats

load '../lib/bats-support/load'
load '../lib/bats-assert/load'

setup() {
    export LOG_TEST_MODE=true
    
    # Ensure relative paths are resolved correctly.
    BASE_DIR="$(dirname "$BATS_TEST_FILENAME")"
    source "$BASE_DIR/../src/vault_support.sh"

    # Define a temporary log file for testing
    TEMP_LOG_FILE=$(mktemp)
    export LOG_FILE="$TEMP_LOG_FILE"
}

teardown() {
    unset LOG_TEST_MODE

    # Clean up the temporary log file after tests
    rm -f "$TEMP_LOG_FILE"
}

# Mocking validate_vault_config
validate_vault_config() {
    return 0  # Assume validation always succeeds in these tests
}

@test "validate_vault_config failure and log output" {
    vault_token=""
    vault_addr=""

    run validate_vault_config   
    assert_failure
    
    [ "$(tail -n 1 $TEMP_LOG_FILE)" = "[ERROR]: Vault token or address is not set." ]
}

@test "validate_vault_config success" {
    vault_token="dummy"
    vault_addr="dummy"

    run validate_vault_config   
    assert_success
}

@test "convert_hcl_to_json with existing file" {
    # Create a temporary file
    local temp_hcl_file="$(mktemp)"
    echo -e "path \"test\"\n{\n capabilities = [\"read\"]\n}" > "$temp_hcl_file"

    # Run the function with the temporary file
    run convert_hcl_to_json "$temp_hcl_file"
    assert_success
    echo "Test ${lines[0]}"
    [ "${lines[0]}" = "{\"policy\" : \"path \\\"test\\\"\n{\n capabilities = [\\\"read\\\"]\n}\"}" ]

    # Clean up the temporary file
    rm -f "$temp_hcl_file"
}

@test "convert_hcl_to_json with non-existing file" {
    # Use a file path that does not exist
    local non_existing_file="/path/to/nonexistent.hcl"

    run convert_hcl_to_json "$non_existing_file"
    assert_failure

    # Use a regex to match the expected output format    
    [[ "$(tail -n 1 $TEMP_LOG_FILE)" == *"[INFO]: HCL file not found: $non_existing_file"* ]]
}

@test "create_policy with valid data" {
    # Mocking convert_hcl_to_json, curl
    convert_hcl_to_json() {
        echo "{\"policy\" : \"mocked_policy_data\"}"
    }

    # Mock curl to capture its arguments without executing
    curl() {
        echo "{\"success\": true}"
        return 0
    }

    local curl_opts=("--location" "--fail" "-vvv")
    
    run create_policy "vault_token" "vault_addr" "policy_file.hcl" "policy_name" "admin" "${curl_opts[@]}"

    assert_success        
}

@test "create_policy for password policy type" {
    convert_hcl_to_json() {
        echo "{\"policy\" : \"mocked_policy_data\"}"
    }

    # Mock curl to capture its arguments without executing
    curl() {
        echo "{\"success\": true}"
    }

    curl_opts=("--location" "--fail" "-vvv")
    run create_policy "vault_token" "vault_addr" "policy_file.hcl" "policy_name" "password" "${curl_opts[@]}"
    
    assert_success
}

@test "create_policy with invalid policy type" {
    curl_opts=("--location" "--fail" "-vvv")
    run create_policy "vault_token" "vault_addr" "policy_file.hcl" "policy_name" "invalid_type" "${curl_opts[@]}"
    assert_failure    
    [[ "$(tail -n 1 $TEMP_LOG_FILE)" == *"[ERROR]: Invalid policy type: invalid_type"* ]]
}

@test "validate curl_opts in create_policy" {
    # Create a temporary file to capture curl arguments
    local temp_file="$(mktemp)"

    convert_hcl_to_json() {
        echo "{\"policy\" : \"mocked_policy_data\"}"
    }

    # Mock curl to write its arguments to the temporary file
    curl() {
        printf "%s " "$@" >> "$temp_file"
    }

    curl_opts=("--location" "--fail" "-vvv")
    run create_policy "vault_token" "vault_addr" "policy_file.hcl" "policy_name" "admin" "${curl_opts[@]}"
    assert_success

    # Read the contents of the temporary file into a variable
    local captured_curl_args
    captured_curl_args=$(<"$temp_file")

    # Clean up the temporary file
    rm -f "$temp_file"

    # Assert that curl_opts are part of the captured arguments
    [[ "$captured_curl_args" == *"--location --fail -vvv"* ]]
}

@test "generate_password success" {
    # Mocking curl
    curl() {             
        echo "{\"data\": {\"password\": \"mocked_password_for_policy_name\"}}"        
    }

    curl_opts=("--location" "--fail" "-vvv")
    run generate_password "vault_token" "vault_addr" "policy_name" "${curl_opts[@]}"
    assert_success    
    [ "${lines[0]}" = "mocked_password_for_policy_name" ]
}

@test "enable_userpass_auth" {
    # Mocking curl
    curl() {
        echo "{\"data\": {\"token/\": {}}}"
    }

    curl_opts=("--location" "--fail" "-vvv")
    run enable_userpass_auth "vault_token" "vault_addr" "${curl_opts[@]}"
    assert_success
    
    # Mocking curl for an already enabled userpass
    curl() {
        echo "{\"data\": {\"userpass/\": {}}}"
    }

    run enable_userpass_auth "vault_token" "vault_addr" "${curl_opts[@]}"
    assert_success    
}

@test "create_vault_user with valid data" {
    # Mocking curl
    curl() {
        echo "{\"data\": {\"created\": true}}"
    }

    curl_opts=("--location" "--fail" "-vvv")
    run create_vault_user "vault_token" "vault_addr" "user_name" "user_password" "policy_name" "${curl_opts[@]}"
    assert_success
}

@test "create_vault_user with invalid data" {
    # Mocking curl
    curl() {
        echo "{\"data\": {\"error\": \"invalid_data\"}}"
        exit 1
    }

    run create_vault_user "vault_token" "vault_addr" "user_name" "user_password" "policy_name"
    assert_failure
}

@test "store_kv2_secret with valid data" {
    # Mocking curl
    curl() {             
        echo "{\"data\": {\"success\": true}}"
    }

    secret_data='{"key":"value"}'
    curl_opts=("--location" "--fail" "-vvv")
    run store_kv2_secret "vault_token" "vault_addr" "kv_path" "secret_path" "$secret_data" "${curl_opts[@]}"
    assert_success
}

@test "store_kv2_secret with invalid data" {
    # Mocking curl to simulate an error
    curl() {
        echo "{\"errors\":[\"Invalid request\"]}"
        return 1 # Simulate curl exiting with an error status
    }

    secret_data='{"key":"value"}'
    curl_opts=("--location" "--fail" "-vvv")
    run store_kv2_secret "vault_token" "vault_addr" "kv_path" "secret_path" "$secret_data" "${curl_opts[@]}"
    assert_failure
    # The error message check depends on how handle_curl_response() is implemented    
    [[ "$(tail -n 1 $TEMP_LOG_FILE)" == *"Curl request failed"* ]]
}

@test "rotate_root_db_password with valid data" {
    # Mocking validate_vault_config to always succeed
    validate_vault_config() {
        return 0
    }

    # Mocking handle_curl_response to handle the response
    handle_curl_response() {
        local status=$1
        local response=$2
        if [[ $status -ne 0 ]] || echo "$response" | grep -q "error"; then
            echo "Curl request failed with status $status: $response"
            return 1
        fi
    }

    # Mocking curl to simulate a successful response from Vault
    curl() {
        echo "{\"data\": {\"rotated\": true}}"
        return 0  # Simulate a successful curl command execution
    }

    curl_opts=("--silent" "--output" "/dev/null")
    run rotate_root_db_password "vault_token" "vault_addr" "database" "db_name" "${curl_opts[@]}"
    assert_success    
}

@test "rotate_root_db_password with curl error" {
    # Mocking validate_vault_config and handle_curl_response as above

    # Mocking curl to simulate an error response from Vault
    curl() {
        echo "{\"errors\": [\"Unauthorized\"]}"
        return 1  # Simulate a curl command execution error
    }

    curl_opts=("--silent" "--output" "/dev/null")
    run rotate_root_db_password "vault_token" "vault_addr" "database" "db_name" "${curl_opts[@]}"
    assert_failure
    [[ "$(tail -n 1 $TEMP_LOG_FILE)" == *"Curl request failed with status"* ]]    
}

@test "read_kv2_secret with valid data" {
    # Mocking curl
    curl() {
        # Simulate a successful response with a secret value
        echo "{\"data\": {\"data\": {\"key\": \"value\"}, \"metadata\": {\"version\": 1}}}"
    }

    curl_opts=("--location" "--fail" "-vvv")
    run read_kv2_secret "vault_token" "vault_addr" "kv_path" "secret_path" "-" "${curl_opts[@]}"
    assert_success

    run jq --argjson expected '{"key": "value"}' -e '. == $expected' <<< "${output}"
    assert_success
}

@test "read_kv2_secret with specific version" {
    # Mocking curl to return a specific version of a secret
    curl() {
        # Check if the correct version query parameter is used
        if [[ "$*" == *"version=2"* ]]; then
            echo "{\"data\": {\"data\": {\"key\": \"value_v2\"}, \"metadata\": {\"version\": 2}}}"
        else
            echo "{\"errors\": [\"Version not specified\"]}"
            return 1
        fi
    }

    # Specify version 2 for the secret
    version="2"
    curl_opts=("--location" "--fail" "-vvv")
    run read_kv2_secret "vault_token" "vault_addr" "kv_path" "secret_path" "$version" "${curl_opts[@]}"
    assert_success
    
    run jq --argjson expected '{"key": "value_v2"}' -e '. == $expected' <<< "${output}"
    assert_success
}

@test "read_kv2_secret with valid data and metadata" {
    # Mocking curl to return a sample response
    curl() {
        echo '{
          "data": {
            "data": {
              "foo": "bar"
            },
            "metadata": {
              "created_time": "2018-03-22T02:24:06.945319214Z",
              "custom_metadata": {
                "owner": "jdoe",
                "mission_critical": "false"
              },
              "deletion_time": "",
              "destroyed": false,
              "version": 2
            }
          }
        }'
    }

    curl_opts=("--location" "--fail" "-vvv")
    run read_kv2_secret "vault_token" "vault_addr" "kv_path" "secret_path" "-" "${curl_opts[@]}"
    assert_success
    
    run jq --argjson expected '{"foo": "bar"}' -e '. == $expected' <<< "${output}"
    assert_success
}

@test "read_kv2_secret with specific version and metadata" {
    # Mocking curl to return a specific version of a secret
    curl() {
        # Include version in the response to simulate fetching a specific version
        if [[ "$*" == *"version=2"* ]]; then
            echo '{
              "data": {
                "data": {
                  "foo": "bar_v2"
                },
                "metadata": {
                  "created_time": "2018-03-22T02:24:06.945319214Z",
                  "custom_metadata": {
                    "owner": "jdoe",
                    "mission_critical": "true"
                  },
                  "deletion_time": "",
                  "destroyed": false,
                  "version": 2
                }
              }
            }'
        else
            echo "{\"errors\": [\"Version not specified\"]}"
            return 1
        fi
    }

    version="2"
    curl_opts=("--location" "--fail" "-vvv")
    run read_kv2_secret "vault_token" "vault_addr" "kv_path" "secret_path" "$version" "${curl_opts[@]}"
    assert_success

    run jq --argjson expected '{"foo": "bar_v2"}' -e '. == $expected' <<< "${output}"
    assert_success
}

@test "read_kv2_secret with non-existing secret" {
    # Mocking curl to simulate an error response
    curl() {
        echo "{\"errors\": [\"Secret not found\"]}"
        return 1  # Simulate a curl command execution error
    }

    curl_opts=("--location" "--fail" "-vvv")
    run read_kv2_secret "vault_token" "vault_addr" "kv_path" "non_existing_secret_path" "-" "${curl_opts[@]}"
    assert_failure    
    [[ "$(tail -n 1 $TEMP_LOG_FILE)" == *"Secret not found"* ]]
}

@test "read_kv2_secret with invalid version format" {
    # Since the validation happens before the curl command, mocking curl is not necessary
    run read_kv2_secret "vault_token" "vault_addr" "kv_path" "secret_path" "invalid_version" "${curl_opts[@]}"
    
    assert_failure    
    [ "$(tail -n 1 $TEMP_LOG_FILE)" = "[ERROR]: Error: version must be a positive integer or -" ]
}