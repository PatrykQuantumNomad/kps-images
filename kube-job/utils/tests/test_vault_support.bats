#!/usr/bin/env bats

# Mocking validate_vault_config
validate_vault_config() {
    return 0  # Assume validation always succeeds in these tests
}

@test "convert_hcl_to_json with existing file" {
    source ../vault_support.sh

    # Create a temporary file
    local temp_hcl_file="$(mktemp)"
    echo -e "policy \"test\"\n{ capabilities = [\"read\"] }" > "$temp_hcl_file"

    # Run the function with the temporary file
    run convert_hcl_to_json "$temp_hcl_file"
    [ "$status" -eq 0 ]
    [ "${lines[0]}" = "{\"policy\" : \"policy \\\"test\\\" { capabilities = [\\\"read\\\"] } \"}" ]

    # Clean up the temporary file
    rm -f "$temp_hcl_file"
}

@test "convert_hcl_to_json with non-existing file" {
    source ../vault_support.sh

    # Use a file path that does not exist
    local non_existing_file="/path/to/nonexistent.hcl"

    run convert_hcl_to_json "$non_existing_file"
    [ "$status" -ne 0 ]

    # Use a regex to match the expected output format
    [[ "${lines[0]}" =~ \[INFO\]:\ HCL\ file\ not\ found:\ $non_existing_file ]]
}

@test "create_policy with valid data" {
    source ../vault_support.sh

    # Mocking convert_hcl_to_json, curl
    convert_hcl_to_json() {
        echo "{\"policy\" : \"mocked_policy_data\"}"
    }

    curl() {
        echo "curl $*"
    }

    curl_opts=("--location" "--fail" "-vvv")
    run create_policy "vault_token" "vault_addr" "policy_file.hcl" "policy_name" "admin" "${curl_opts[@]}"
    [ "$status" -eq 0 ]    
}

@test "create_policy with invalid policy type" {
    source ../vault_support.sh
    curl_opts=("--location" "--fail" "-vvv")
    run create_policy "vault_token" "vault_addr" "policy_file.hcl" "policy_name" "invalid_type" "${curl_opts[@]}"
    [ "$status" -ne 0 ]
    [[ "${lines[0]}" =~ \[INFO\]:\ Invalid\ policy\ type:\ invalid_type ]]
}

@test "validate curl_opts in create_policy" {
    source ../vault_support.sh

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
    [ "$status" -eq 0 ]

    # Read the contents of the temporary file into a variable
    local captured_curl_args
    captured_curl_args=$(<"$temp_file")

    # Clean up the temporary file
    rm -f "$temp_file"

    # Assert that curl_opts are part of the captured arguments
    [[ "$captured_curl_args" == *"--location --fail -vvv"* ]]
}

@test "generate_password success" {
    source ../vault_support.sh

    # Mocking curl
    curl() {             
        echo "{\"data\": {\"password\": \"mocked_password_for_policy_name\"}}"        
    }

    curl_opts=("--location" "--fail" "-vvv")
    run generate_password "vault_token" "vault_addr" "policy_name" "${curl_opts[@]}"
    [ "$status" -eq 0 ]    
    [ "${lines[0]}" = "mocked_password_for_policy_name" ]
}

@test "enable_userpass_auth" {
    source ../vault_support.sh

    # Mocking curl
    curl() {
        echo "{\"data\": {\"token/\": {}}}"
    }

    curl_opts=("--location" "--fail" "-vvv")
    run enable_userpass_auth "vault_token" "vault_addr" "${curl_opts[@]}"
    [ "$status" -eq 0 ]
    
    # Mocking curl for an already enabled userpass
    curl() {
        echo "{\"data\": {\"userpass/\": {}}}"
    }

    run enable_userpass_auth "vault_token" "vault_addr" "${curl_opts[@]}"
    [ "$status" -eq 0 ]    
}

@test "create_vault_user with valid data" {
    source ../vault_support.sh

    # Mocking curl
    curl() {
        echo "{\"data\": {\"created\": true}}"
    }

    curl_opts=("--location" "--fail" "-vvv")
    run create_vault_user "vault_token" "vault_addr" "user_name" "user_password" "policy_name" "${curl_opts[@]}"
    [ "$status" -eq 0 ]
}

@test "create_vault_user with invalid data" {
    source ../vault_support.sh

    # Mocking curl
    curl() {
        echo "{\"data\": {\"error\": \"invalid_data\"}}"
        exit 1
    }

    run create_vault_user "vault_token" "vault_addr" "user_name" "user_password" "policy_name"
    [ "$status" -ne 0 ]
}
