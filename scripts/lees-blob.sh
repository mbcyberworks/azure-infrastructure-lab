#!/bin/bash
# Leest test.txt met de managed identity van vm-mh-app. Draaien via Run Command op vm-mh-app.
# Gebruikt bij A09 (module 07), A11 (module 08) en bij T02 en T03 (module 10).
# getent laat zien naar welk adres de naam wijst. curl laat zien met welk adres het echt verbond.
ST=stmhportal6fee42
getent hosts $ST.blob.core.windows.net
TOKEN=$(curl -s -H "Metadata: true" "http://169.254.169.254/metadata/identity/oauth2/token?api-version=2018-02-01&resource=https%3A%2F%2Fstorage.azure.com%2F" | grep -o '"access_token":"[^"]*"' | cut -d'"' -f4)
echo "Token: ${#TOKEN} tekens"
curl -s -w "\nHTTP %{http_code} via %{remote_ip}\n" -H "Authorization: Bearer $TOKEN" -H "x-ms-version: 2023-11-03" "https://$ST.blob.core.windows.net/documenten/test.txt"
