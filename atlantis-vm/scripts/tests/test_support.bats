#!/usr/bin/env bats

# Load the script to test
load '../support.sh'

setup() {
    PATH="$PWD/mocks:$PATH"
    export LOG_FILE="$BATS_TMPDIR/support.log"
}

teardown() {
    rm -f "$LOG_FILE"
}

@test "Test fetch_and_export_secret with valid parameters" {
    run fetch_and_export_secret "test-secret" "latest" "TEST_VAR" true "/tmp/env_file"    
    [ "$status" -eq 0 ]
    [ -f "/tmp/env_file" ]
    grep -q "TEST_VAR='mocked_secret_value'" "/tmp/env_file"
}

@test "Test multiple updates to env file with CSV content" {
    # Initialize the environment file with empty CSV
    : > /tmp/env_file

    # Run fetch_and_export_secret multiple times with different parameters
    run fetch_and_export_secret "first-secret" "latest" "FIRST_VAR" true "/tmp/env_file"
    [ "$status" -eq 0 ]
    run fetch_and_export_secret "second-secret" "latest" "SECOND_VAR" true "/tmp/env_file"
    [ "$status" -eq 0 ]
    run fetch_and_export_secret "third-secret" "latest" "THIRD_VAR" true "/tmp/env_file"
    [ "$status" -eq 0 ]

    cat /tmp/env_file

    # Check if the environment file exists and is not empty
    [ -f "/tmp/env_file" ]
    [ -s "/tmp/env_file" ]

    # Validate the JSON structure and content
    grep -q "FIRST_VAR='mocked_secret_value',SECOND_VAR='mocked_secret_value',THIRD_VAR='mocked_secret_value'" "/tmp/env_file"    
}

@test "Test fetch_and_export_secret with missing parameters" {
  run fetch_and_export_secret "test-secret" "latest"
  [ "$status" -eq 1 ]  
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
    [ "$status" -eq 1 ]    
}

@test "Test fetch_and_export_secret with missing environment variable name" {
    run fetch_and_export_secret "test-secret" "latest" "" true "/tmp/env_file"
    [ "$status" -eq 1 ]
    echo "$output" | grep -q "Environment variable name not provided"
}

@test "Test fetch_and_export_secret with write_to_file set to false" {
    run fetch_and_export_secret "test-secret" "latest" "TEST_VAR" false
    [ "$status" -eq 0 ]    
}

@test "Test fetch_and_save_k8s_secret with valid parameters" {
    mkdir -p "/tmp/k8s"
    run fetch_and_save_k8s_secret "test-secret" "default" "/tmp/k8s"
    [ "$status" -eq 0 ]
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

@test "Test fetch_gke_cluster_credentials with valid parameters" {
    run fetch_gke_cluster_credentials "test-cluster" "us-central1-a" "test-project"  
    [ "$status" -eq 0 ]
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