#!/bin/bash
# Installeert de demo-workload op een VM.
# Vereist ROLE=web met APP_IP, of ROLE=app met optioneel STORAGE_ACCOUNT.
# Gebruikt in module 05. Ik draaide het via Run Command op beide VM's.
set -euo pipefail

export DEBIAN_FRONTEND=noninteractive

case "${ROLE:?ROLE ontbreekt, gebruik web of app}" in
  web)
    apt-get update -y
    apt-get install -y nginx

    cat > /var/www/html/index.html <<'HTML'
<h1>Merelhof Logistiek</h1>
<p>De frontend draait. Backend: <a href="/api/">/api/</a>. Document: <a href="/api/document">/api/document</a>.</p>
HTML

    cat > /etc/nginx/sites-available/default <<NGINX
server {
    listen 80 default_server;
    root /var/www/html;
    index index.html;

    location /api/ {
        proxy_pass http://${APP_IP:?APP_IP ontbreekt}:8080/;
        proxy_connect_timeout 5s;
    }
}
NGINX

    systemctl restart nginx
    ;;

  app)
    apt-get update -y
    apt-get install -y python3
    mkdir -p /opt/mh

    cat > /opt/mh/backend.py <<'PYTHON'
import json
import os
import socket
import urllib.error
import urllib.request
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

IMDS = ("http://169.254.169.254/metadata/identity/oauth2/token"
        "?api-version=2018-02-01&resource=https%3A%2F%2Fstorage.azure.com%2F")


def lees_document():
    account = os.environ.get("STORAGE_ACCOUNT", "")
    if not account:
        return 500, {"fout": "STORAGE_ACCOUNT is niet ingesteld"}
    try:
        verzoek = urllib.request.Request(IMDS, headers={"Metadata": "true"})
        with urllib.request.urlopen(verzoek, timeout=5) as antwoord:
            token = json.load(antwoord)["access_token"]
        url = f"https://{account}.blob.core.windows.net/documenten/test.txt"
        verzoek = urllib.request.Request(url, headers={
            "Authorization": f"Bearer {token}",
            "x-ms-version": "2023-11-03",
        })
        with urllib.request.urlopen(verzoek, timeout=10) as antwoord:
            return 200, {"status": antwoord.status, "inhoud": antwoord.read().decode()}
    except urllib.error.HTTPError as fout:
        return fout.code, {"status": fout.code, "foutcode": fout.headers.get("x-ms-error-code")}
    except (urllib.error.URLError, TimeoutError, KeyError) as fout:
        return 502, {"fout": str(fout)}


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path == "/document":
            code, inhoud = lees_document()
        else:
            code, inhoud = 200, {"backend": socket.gethostname(), "status": "ok"}
        data = json.dumps(inhoud).encode()
        self.send_response(code)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)


ThreadingHTTPServer(("0.0.0.0", 8080), Handler).serve_forever()
PYTHON

    printf 'STORAGE_ACCOUNT=%s\n' "${STORAGE_ACCOUNT:-}" > /etc/mh-backend.env

    cat > /etc/systemd/system/mh-backend.service <<'UNIT'
[Unit]
Description=Merelhof demo-backend
After=network-online.target

[Service]
EnvironmentFile=/etc/mh-backend.env
ExecStart=/usr/bin/python3 /opt/mh/backend.py
Restart=on-failure

[Install]
WantedBy=multi-user.target
UNIT

    systemctl daemon-reload
    systemctl enable --now mh-backend
    systemctl restart mh-backend
    ;;

  *)
    echo "Onbekende ROLE: $ROLE" >&2
    exit 1
    ;;
esac

echo "Klaar voor rol $ROLE"
