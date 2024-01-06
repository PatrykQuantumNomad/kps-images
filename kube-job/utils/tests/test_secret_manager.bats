#!/usr/bin/env bats

@test "retrieve_secret retrieves a secret successfully" {  
    source ../secret_manager.sh

    # Mock curl command
    curl() {
        echo '{"payload": {"data": "c2VjcmV0LWRhdGE="}}'  # base64 encoded 'secret-data'
    }
    # Mock jq command
    jq() {
        echo 'c2VjcmV0LWRhdGE='  # base64 encoded 'secret-data'
    }
    # Mock base64 command
    base64() {
        echo -n 'secret-data'
    }
    
    # Setup test secret in GCP Secret Manager before running this test
    run retrieve_secret project_id secret_name access_token
    [ "$status" -eq 0 ]
    [ "${lines[0]}" = "secret-data" ]
}

@test "secret_exists returns true for an existing secret" {
    source ../secret_manager.sh

    # Mock curl command to simulate a successful API response
    curl() {
        echo '{"name": "projects/project_id/secrets/existing_secret_name"}'
    }

    # Run the secret_exists function with mocked parameters
    run secret_exists "mock_project_id" "mock_existing_secret_name" "mock_access_token"

    # Assert that the function returns a status code of 0 (success)
    [ "$status" -eq 0 ]
}

@test "create_secret creates a new secret" {
    source ../secret_manager.sh

    # Mock secret_exists to simulate the secret not existing
    secret_exists() {
        return 1  # Return 1 to indicate the secret does not exist
    }

    # Mock curl command to simulate a successful API response for secret creation
    curl() {
        echo '{"name": "projects/mock_project_id/secrets/mock_new_secret_name"}'
    }

    # Mock log function if necessary
    log() {
        :  # No-op (do nothing)
    }

    # Run the create_secret function with mocked parameters
    run create_secret "mock_project_id" "mock_region" "mock_new_secret_name" "mock_access_token"

    # Assert that the function returns a status code of 0 (success)
    [ "$status" -eq 0 ]
}


@test "store_secret stores a secret successfully" {
    source ../secret_manager.sh

    # Mock base64 command
    base64() {
        echo -n 'mock_encoded_secret_value'
    }

    # Mock curl command to simulate a successful API response
    curl() {
        echo '{"name": "projects/mock_project_id/secrets/mock_secret_name/versions/latest"}'
    }

    # Run the store_secret function with mocked parameters
    run store_secret "mock_project_id" "mock_secret_name" "mock_secret_value" "mock_access_token"

    # Assert that the function returns a status code of 0 (success)
    [ "$status" -eq 0 ]
}

@test "retrieve_secret handles API errors" {
    source ../secret_manager.sh

    curl() { echo '{"error": "API error"}'; return 22; }  # Simulate an API error

    run retrieve_secret "mock_project_id" "mock_secret_name" "mock_access_token"
    [ "$status" -ne 0 ]  # Expect non-zero status on error
}

@test "retrieve_secret handles missing arguments" {
    source ../secret_manager.sh

    run retrieve_secret "mock_project_id" "mock_secret_name"
    [ "$status" -ne 0 ]  # Expect non-zero status on missing arguments
}

@test "create_secret handles API errors during creation" {
    source ../secret_manager.sh

    # Assume secret does not exist
    secret_exists() { return 1; }
    curl() { echo '{"error": "API error"}'; return 22; }  # Simulate an API error

    run create_secret "mock_project_id" "mock_region" "mock_new_secret_name" "mock_access_token"
    [ "$status" -ne 0 ]  # Expect non-zero status on error
}

@test "create_secret handles missing arguments" {
    source ../secret_manager.sh

    run create_secret "mock_project_id" "mock_region"
    [ "$status" -ne 0 ]  # Expect non-zero status on missing arguments
}

@test "log function outputs correctly" {
    source ../helper.sh

    run log "INFO" "Test message"
    [ "$status" -eq 0 ]
    [[ "${lines[0]}" =~ \[INFO\]:\ Test\ message ]]  # Regex to match expected log format
}

@test "store_secret handles different response structures" {
    source ../secret_manager.sh

    base64() { echo -n 'mock_encoded_secret_value'; }
    # Test with a successful response structure
    curl() { echo '{"name": "projects/mock_project_id/secrets/mock_secret_name/versions/latest"}'; }
    run store_secret "mock_project_id" "mock_secret_name" "mock_secret_value" "mock_access_token"
    [ "$status" -eq 0 ]

    # Test with an error response structure
    curl() { echo '{"error": "Some error"}'; return 22; }
    run store_secret "mock_project_id" "mock_secret_name" "mock_secret_value" "mock_access_token"
    [ "$status" -ne 0 ]
}


