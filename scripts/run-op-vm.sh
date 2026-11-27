#!/bin/bash
# Draait een lokaal script op een VM via Run Command.
# Gebruik: scripts/run-op-vm.sh <resource-group> <vm> <script> [NAAM=waarde ...]
set -euo pipefail

rg=$1
vm=$2
script=$3
shift 3

tijdelijk=$(mktemp)
trap 'rm -f "$tijdelijk"' EXIT

printf '#!/bin/bash\n' > "$tijdelijk"
for paar in "$@"; do
  printf 'export %q\n' "$paar" >> "$tijdelijk"
done
cat "$script" >> "$tijdelijk"

az vm run-command invoke -g "$rg" -n "$vm" --command-id RunShellScript \
  --scripts @"$tijdelijk" --query "value[0].message" -o tsv
