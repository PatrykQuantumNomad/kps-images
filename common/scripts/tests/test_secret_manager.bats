#!/usr/bin/env bats

load '../lib/bats-support/load'
load '../lib/bats-assert/load'

setup() {
    # Ensure relative paths are resolved correctly.
    BASE_DIR="$(dirname "$BATS_TEST_FILENAME")"
    source "$BASE_DIR/../src/secret_manager.sh"

    # Define a temporary log file for testing
    TEMP_LOG_FILE=$(mktemp)
    export LOG_FILE="$TEMP_LOG_FILE"
}

teardown() {
    # Clean up the temporary log file after tests
    rm -f "$TEMP_LOG_FILE"
}

@test "retrieve_secret retrieves a secret successfully" {
    # Mock curl command
    curl() {
        echo '{"payload": {"data": "c2VjcmV0LWRhdGE="}}'  # base64 encoded 'secret-data'        
    }
    
    # Run the function and check results
    run retrieve_secret project_id secret_name access_token
    assert_success
    [ "${lines[0]}" = "secret-data" ]
}

@test "secret_exists returns true for an existing secret" {
    # Mock curl command to simulate a successful API response
    curl() {
        # Simulate the output of --write-out "%{http_code}"
        echo -n 200
        return 0  # Simulate successful execution of curl
    }

    # Run the secret_exists function with mocked parameters
    run secret_exists "mock_project_id" "mock_existing_secret_name" "mock_access_token"

    # Assert that the function returns a status code of 0 (success)
    assert_success  
}

@test "secret_exists returns false for an existing secret" {
    # Mock curl command to simulate a successful API response
    curl() {
        # Simulate the output of --write-out "%{http_code}"
        echo -n 404
        return 0  # Simulate successful execution of curl
    }

    # Run the secret_exists function with mocked parameters
    run secret_exists "mock_project_id" "mock_existing_secret_name" "mock_access_token"

    # Assert that the function returns a status code of 0 (success)
    assert_failure 
}

@test "create_secret creates a new secret" {
    # Mock secret_exists to simulate the secret not existing
    secret_exists() {
        return 1  # Return 1 to indicate the secret does not exist
    }

    # Mock curl command to simulate a successful API response for secret creation
    curl() {
        echo -n 200
        return 0 
    }

    # Mock log function if necessary
    log() {
        :  # No-op (do nothing)
    }

    # Run the create_secret function with mocked parameters
    run create_secret "mock_project_id" "mock_region" "mock_new_secret_name" "mock_access_token"

    # Assert that the function returns a status code of 0 (success)
    assert_success
}

@test "create_secret creates a new secret fails" {
    # Mock secret_exists to simulate the secret not existing
    secret_exists() {
        return 1  # Return 1 to indicate the secret does not exist
    }

    # Mock curl command to simulate a successful API response for secret creation
    curl() {
        echo -n 400
        return 0 
    }

    # Mock log function if necessary
    log() {
        :  # No-op (do nothing)
    }

    # Run the create_secret function with mocked parameters
    run create_secret "mock_project_id" "mock_region" "mock_new_secret_name" "mock_access_token"

    # Assert that the function returns a status code of 0 (success)
    assert_failure
}

@test "store_secret stores a secret successfully" {
    # Mock base64 command
    base64() {
        echo -n 'mock_encoded_secret_value'
    }

    # Mock curl command to simulate a successful API response
    curl() {
        echo 201
        return 0
    }

    # Run the store_secret function with mocked parameters
    run store_secret "mock_project_id" "mock_secret_name" "mock_secret_value" "mock_access_token"

    # Assert that the function returns a status code of 0 (success)
    assert_success
}

@test "retrieve_secret handles API errors" {
    curl() { echo '{"error": "API error"}'; return 22; }  # Simulate an API error

    run retrieve_secret "mock_project_id" "mock_secret_name" "mock_access_token"
    assert_failure  # Expect non-zero status on error
}

@test "retrieve_secret handles missing arguments" {
    run retrieve_secret "mock_project_id" "mock_secret_name"
    assert_failure  # Expect non-zero status on missing arguments
}

@test "create_secret handles API errors during creation" {
    # Assume secret does not exist
    secret_exists() { return 1; }
    curl() { echo '{"error": "API error"}'; return 22; }  # Simulate an API error

    run create_secret "mock_project_id" "mock_region" "mock_new_secret_name" "mock_access_token"
    assert_failure  # Expect non-zero status on error
}

@test "create_secret handles missing arguments" {
    run create_secret "mock_project_id" "mock_region"
    assert_failure  # Expect non-zero status on missing arguments
}
