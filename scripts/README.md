# Scripts

Deze scripts draaide ik op de VM's van het lab, steeds via Run Command. Ik heb ze met hulp van AI geschreven. Wat ze laten zien, staat bij de modules in [docs/02](../docs/02-portal-modules.md).

| Script | Module | Wat het doet |
| --- | --- | --- |
| [setup-demo-app.sh](setup-demo-app.sh) | 05 | Installeert Nginx op vm-mh-web en de Python-backend op vm-mh-app |
| [run-op-vm.sh](run-op-vm.sh) | Hulpscript | Draait een script vanaf mijn laptop via Run Command op een VM |
| [lees-blob.sh](lees-blob.sh) | 07, 08 en 10 | Leest test.txt met de managed identity en laat zien via welk IP-adres dat ging |
| [cpu-belasting.sh](cpu-belasting.sh) | 08 | Zet alle vCPU's 8 minuten op 100 procent, zodat de alert afgaat |
| [backup-markering.sh](backup-markering.sh) | 09 | Schrijft vlak voor de back-up een bestand met de tijd |
| [herstel-controleren.sh](herstel-controleren.sh) | 09 | Koppelt de herstelde schijf alleen-lezen en leest dat bestand |
| [lees-geheim.sh](lees-geheim.sh) | Key Vault | Leest het geheim met de managed identity en verbergt de waarde |

Er staan geen sleutels of wachtwoorden in. De managed identity haalt bij elke run zelf een token op.

## Wat ik nu anders zou doen

De scripts staan hier zoals ik ze heb gedraaid. Bij een volgende keer zou ik dit veranderen:

- setup-demo-app.sh laat de backend als root draaien. Poort 8080 heeft dat niet nodig. Een eigen serviceaccount, met `User=` in de systemd-dienst, is veiliger.
- lees-geheim.sh verbergt de waarde met sed. Bevat de waarde een aanhalingsteken, dan gaat dat mis en komt het geheim alsnog in de uitvoer van Run Command. Beter is de JSON met Python te lezen en de waarde weg te laten.
- herstel-controleren.sh heeft de naam van de partitie vast in het script en gaat door als het mounten mislukt. De partitie hoort een parameter te zijn, met `set -euo pipefail` bovenaan.
- lees-blob.sh en lees-geheim.sh controleren niet of er een token is en welke statuscode terugkomt.
