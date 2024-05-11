#!/usr/bin/env bats

load '../lib/bats-support/load'
load '../lib/bats-assert/load'

setup() {
    export LOG_TEST_MODE=true

    # Ensure relative paths are resolved correctly.
    BASE_DIR="$(dirname "$BATS_TEST_FILENAME")"
    source "$BASE_DIR/../src/keycloak_support.sh"

    # Define a temporary log file for testing
    TEMP_LOG_FILE=$(mktemp)
    export LOG_FILE="$TEMP_LOG_FILE"
}

teardown() {
    unset LOG_TEST_MODE

    # Clean up the temporary log file after tests
    rm -f "$TEMP_LOG_FILE"
}

@test "validate_input should fail for empty input" {
    run validate_input "" "Test Input"
    assert_failure    
    [ "$(tail -n 1 $TEMP_LOG_FILE)" = "[ERROR]: Error: Test Input is required and cannot be empty." ]   
}

@test "get_access_token should return an access token on success" {
    # Mock the curl command used in get_access_token function
    function curl() {
        echo '{"access_token":"test_token"}'
    }    
    run get_access_token "mock_address" "mock_realm" "mock_user" "mock_pass"
    assert_success
    [ "$(tail -n 1 $TEMP_LOG_FILE)" = "[INFO]: Retrieving Access Token for realm mock_realm..." ]   
    assert_output "test_token"
}

@test "get_access_token should handle failure gracefully" {
    # Mock the curl command to simulate an error response
    function curl() {
        # Simulate an HTTP error response or invalid JSON that would cause jq to fail
        echo '{"error":"invalid_request"}'
        return 0 # Simulate curl succeeding (to ensure the error is handled by jq)
    }
    # Mock jq to simulate failing when trying to extract the access token
    function jq() {
        # Check if the input contains "access_token", simulate failure if not
        if [[ $2 != ".access_token" ]]; then
            echo ""
            return 0
        else
            return 1 # Simulate jq failing to find the access token
        fi
    }
    run get_access_token "invalid_address" "invalid_realm" "invalid_user" "invalid_pass"
    assert_failure    
    [ "$(tail -n 1 $TEMP_LOG_FILE)" = "[ERROR]: Error retrieving access token" ]
}

@test "get_access_token should handle invalid JSON response gracefully" {
    function curl() {
        echo "Not a valid JSON response"
        return 0 # Simulate successful curl execution
    }
    function jq() {
        return 4 # Simulate jq error when processing invalid JSON
    }
    run get_access_token "mock_address" "mock_realm" "mock_user" "mock_pass"
    assert_failure    
    [ "$(tail -n 1 $TEMP_LOG_FILE)" = "[ERROR]: Error retrieving access token" ]
}

@test "create_keycloak_client should succeed with valid inputs" {
    # Mock curl to simulate a successful client creation
    function curl() {
        return 0 # Success
    }
    run create_keycloak_client "mock_address" "mock_realm" "valid_token" '{}'
    assert_success    
    [ "$(tail -n 1 $TEMP_LOG_FILE)" = "[INFO]: Creating Keycloak client..." ]
}

@test "create_keycloak_client should handle failure gracefully" {
    function curl() {
        echo '{"error":"unauthorized_client"}'
        return 22 # Simulate a curl failure with a non-zero exit status
    }
    run create_keycloak_client "invalid_address" "invalid_realm" "invalid_token" '{}'
    assert_failure
    [ "$(tail -n 1 $TEMP_LOG_FILE)" = "[ERROR]: Error creating Keycloak client" ]    
}

@test "create_keycloak_client should handle network issues gracefully" {
    function curl() {
        return 28 # Simulate curl timeout error
    }
    run create_keycloak_client "mock_address" "mock_realm" "valid_token" '{}'
    assert_failure    
    [ "$(tail -n 1 $TEMP_LOG_FILE)" = "[ERROR]: Error creating Keycloak client" ]
}

@test "get_client_id should return a client ID on success" {
    # Mock curl to simulate retrieving client ID
    function curl() {
        echo '[{"clientId":"test_client", "id":"test_id"}]'
    }
    # Mock jq to return the client ID
    function jq() {
        echo "test_id"
    }
    run get_client_id "mock_address" "mock_realm" "valid_token" "test_client"
    assert_success
    [ "$(tail -n 1 $TEMP_LOG_FILE)" = "[INFO]: Retrieving Keycloak client ID for client: test_client" ]
    assert_output "test_id"
}

@test "get_client_id should handle empty response gracefully" {
    function curl() {
        echo "" # Simulate an empty response from the server
        return 0 # Success
    }
    run get_client_id "mock_address" "mock_realm" "valid_token" "test_client"
    assert_failure

    # Extract the last two lines of log output for comparison
    readarray -t last_two_lines < <(tail -n 2 "$TEMP_LOG_FILE")
    
    # Check each expected log message against the corresponding line from the log
    [[ "${last_two_lines[0]}" == *"[INFO]: Retrieving Keycloak client ID for client: test_client"* ]]
    [[ "${last_two_lines[1]}" == *"[ERROR]: Error: Client ID for client test_client could not be retrieved."* ]]
}

@test "get_service_account_user_id should return a service account user ID on success" {
    # Mock curl to simulate successful retrieval
    function curl() {
        echo '{"id":"service_account_id"}'
    }
    run get_service_account_user_id "mock_address" "mock_realm" "valid_token" "client_id"
    assert_success
    [ "$(tail -n 1 $TEMP_LOG_FILE)" = "[INFO]: Retrieving service account user ID for client ID: client_id" ]
    assert_output "service_account_id"
}

@test "assign_admin_role should successfully assign the admin role" {
    # Mock curl to simulate role retrieval and assignment
    function curl() {
        if [[ $@ == *GET* ]]; then
            echo '{"name":"admin","id":"admin_role"}'
        fi
    }
    run assign_admin_role "mock_address" "mock_realm" "valid_token" "service_account_id"
    assert_success    
    [ "$(tail -n 1 $TEMP_LOG_FILE)" = "[INFO]: Assigning admin role to service account ID: service_account_id" ]
}

@test "assign_admin_role should handle failure gracefully" {
     # Mock curl to differentiate between GET (success) and POST (failure) requests
    function curl() {
        if [[ $* == *POST* ]]; then
            # Simulate a failure in role assignment
            return 1 # Non-zero to indicate failure
        else
            # Default mock response for other curl uses
            echo '{"name":"admin","id":"admin_role"}' # Simulated successful GET response
            return 0 # Success
        fi
    }

    run assign_admin_role "valid_address" "valid_realm" "valid_token" "invalid_service_account_id"
    assert_failure # Expect the script to exit with an error for this test
}

@test "assign_admin_role should handle non-existent role gracefully" {
    function curl() {
        if [[ $* == *GET* ]]; then
            echo "" # Simulate a failed attempt to retrieve the role
            return 22 # Indicate failure
        fi
    }
    run assign_admin_role "mock_address" "mock_realm" "valid_token" "service_account_id"
    assert_failure    
    [ "$(tail -n 1 $TEMP_LOG_FILE)" = "[ERROR]: Error: admin role does not exist." ]
}

@test "get_client_secret should return a client secret on success" {
    # Mock curl to simulate retrieving the client secret
    function curl() {
        echo '{"value":"client_secret"}'
    }
    run get_client_secret "mock_address" "mock_realm" "valid_token" "client_id"
    assert_success
    [ "$(tail -n 1 $TEMP_LOG_FILE)" = "[INFO]: Retrieving client secret for client ID: client_id" ]
    assert_output "client_secret"
}

@test "create_keycloak_client should delete and recreate client if it already exists" {
    # Mock curl to first return a client indicating it exists, then to simulate successful deletion and creation
    function curl() {
        echo "Mock curl called with args: $*" >&2
        if [[ $* == *GET* ]]; then
            # Simulate finding the existing client
            echo '[{"clientId":"test_client", "id":"test_id"}]'
            return 0 # Success
        elif [[ $* == *DELETE* ]]; then
            # Simulate successful deletion
            return 0 # Success
        elif [[ $* == *POST* ]]; then
            # Simulate successful creation
            return 0 # Success
        fi
    }

    # Mock jq to process JSON
    function jq() {        
        # Check the input arguments to see what we're being asked to extract
        case "$2" in
            ".clientId")
                # Simulate extracting clientId from the client_config JSON
                echo "test_client"
                ;;
            ".[0].id")
                # Simulate extracting the first client's ID from a list
                echo "test_id"
                ;;
            # Add more cases here as needed to simulate different jq operations
            *)
                echo "Unexpected jq query: $2" >&2
                return 1
                ;;
        esac
    }

    run create_keycloak_client "mock_address" "mock_realm" "valid_token" '{"clientId":"test_client"}'    
    assert_success
    [ "$(tail -n 1 $TEMP_LOG_FILE)" = "[INFO]: Creating Keycloak client..." ]
}

@test "create_keycloak_client should log error if deletion fails" {
    # Mock curl to simulate client exists and deletion fails
    function curl() {
        if [[ $* == *GET* ]]; then
            # Simulate finding the existing client
            echo '[{"clientId":"test_client", "id":"test_id"}]'
            return 0 # Success
        elif [[ $* == *DELETE* ]]; then
            # Simulate deletion failure
            return 1 # Failure
        fi
    }

    # Mock jq to return the client ID
    function jq() {
        echo "test_id"
    }

    run create_keycloak_client "mock_address" "mock_realm" "valid_token" '{"clientId":"test_client"}'
    assert_failure
    [ "$(tail -n 1 $TEMP_LOG_FILE)" = "[ERROR]: Error deleting existing Keycloak client" ]
}
