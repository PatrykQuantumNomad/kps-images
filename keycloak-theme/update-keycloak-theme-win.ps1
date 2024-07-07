# Variables
$KEYCLOAK_SERVER = "localhost:8080"
$REALM = "master"
$CLIENT_ID = "admin-cli"
$USERNAME = "admin"
$PASSWORD = "admin"
$THEME = "kubert-theme"

# Obtain access token
Write-Host "Obtaining access token..."
$response = Invoke-RestMethod -Method Post -Uri "http://$KEYCLOAK_SERVER/realms/$REALM/protocol/openid-connect/token" `
                              -ContentType "application/x-www-form-urlencoded" `
                              -Body "grant_type=password&client_id=$CLIENT_ID&username=$USERNAME&password=$PASSWORD&scope=openid"

if ($response -and $response.access_token) {
    $accessToken = $response.access_token
    Write-Host "Access token obtained successfully."
} else {
    Write-Host "Failed to obtain access token. Response: $response"
    exit 1
}

# Display the obtained access token (for debugging purposes)
Write-Host "Access Token: $accessToken"

# Perform GET request to verify access
Write-Host "Performing GET request to verify access..."
$realmResponse = Invoke-RestMethod -Method Get -Uri "http://$KEYCLOAK_SERVER/admin/realms/$REALM" `
                                   -Headers @{ Authorization = "Bearer $accessToken" } `
                                   -ContentType "application/json"

if ($realmResponse) {
    Write-Host "GET request successful. Realm information:"
    $realmResponse | ConvertTo-Json | Write-Host
} else {
    Write-Host "GET request failed."
    exit 1
}

# Update login theme
Write-Host "Updating login theme..."
try {
    $updateResponse = Invoke-RestMethod -Method Put -Uri "http://$KEYCLOAK_SERVER/admin/realms/$REALM" `
                                        -Headers @{ Authorization = "Bearer $accessToken" } `
                                        -ContentType "application/json" `
                                        -Body (@{
                                            realm = $REALM
                                            loginTheme = $THEME
                                        } | ConvertTo-Json)

    Write-Host "Login theme updated successfully to the following theme: $THEME"
    $updateResponse | ConvertTo-Json | Write-Host
} catch {
    Write-Host "Failed to update login theme."
    Write-Host "Error: $_"
    exit 1
}
