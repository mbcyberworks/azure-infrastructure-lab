#!/bin/bash
# Schrijft vlak voor de back-up een markering met de tijd. Draaien via Run Command op vm-mh-app.
# Gebruikt bij A12 (module 09). Na het herstelpunt overschreef ik het bestand met "gewijzigd na de backup".
mkdir -p /opt/mh
echo "origineel $(date -u +%FT%TZ)" > /opt/mh/backup-marker.txt
cat /opt/mh/backup-marker.txt
sync
