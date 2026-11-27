#!/bin/bash
# Leest het geheim vervoerder-api-key met de managed identity van vm-mh-app. Draaien via Run Command op vm-mh-app.
# Gebruikt bij A14 (Key Vault). sed vervangt de waarde door VERBORGEN, zodat het geheim niet in de uitvoer komt.
KV=kv-mh-6fee42
getent hosts $KV.vault.azure.net
TOKEN=$(curl -s -H "Metadata: true" "http://169.254.169.254/metadata/identity/oauth2/token?api-version=2018-02-01&resource=https://vault.azure.net" | grep -o '"access_token":"[^"]*"' | cut -d'"' -f4)
curl -s -H "Authorization: Bearer $TOKEN" "https://$KV.vault.azure.net/secrets/vervoerder-api-key?api-version=7.4" | sed 's/"value":"[^"]*"/"value":"VERBORGEN"/'
