#!/bin/bash
# Zet alle vCPU's 8 minuten op 100 procent. Draaien via Run Command op vm-mh-web.
# Gebruikt bij A11 (module 08), om de alert alert-web-cpu te laten afgaan.
for i in $(seq $(nproc)); do timeout 480 sh -c 'while :; do :; done' & done
wait
echo klaar
