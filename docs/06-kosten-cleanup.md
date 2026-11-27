# Kosten en opruimen

## Budget

Op de subscription staat een budget van 30 euro per maand, met een e-mail bij 50, 80 en 100 procent van de werkelijke kosten. Een budget waarschuwt alleen. Het stopt geen uitgaven.

## Werkelijke kosten

Het lab begon op 11 november. Tot en met 26 november kostte het 8,24 euro zonder btw. Virtual Network was de grootste post. Daaronder vallen de private endpoints en het publieke IP-adres. Daarna kwamen Storage en de VM's zelf. Onder Storage vallen vooral de disks van de VM's. De VM's kostten minder dan het netwerk, omdat ze meestal uit stonden.

Van 21 tot en met 24 november stonden de VM's uit en kostte het lab 0,48 euro per dag. Die kosten lopen altijd door. Het gaat om de disks, het publieke IP-adres, de private endpoint en de private DNS zone. Over een hele maand is dat ongeveer 15 euro, de helft van het budget.

De Observability Agent die ik bij module 08 en de Key Vault gebruikte, kostte 1,36 euro. Dat is bijna evenveel als de VM's. In Cost analysis staat hij onder Azure Monitor en niet onder Log Analytics.

## Opruimen

De Recovery Services vault vault-mwja5roq uit module 06 kan pas na 30 november weg. Soft delete staat op Always-on, dus de verwijderde back-updata van share-test blijft tot die datum bewaard. Zolang de vault bestaat, kan ik rg-mh-portal niet in één keer verwijderen.

De Recovery Services vault rsv-mh uit module 09 kan pas na 9 december weg. De back-up van vm-mh-app is gestopt met Delete Backup Data en staat tot die datum in soft delete. Azure maakte voor de snapshots van de back-up ook de resource group AzureBackupRG_swedencentral_1 aan. Die verwijder ik als rsv-mh weg is.

De Key Vault kv-mh-6fee42 blijft na het verwijderen 90 dagen in soft delete, omdat purge protection aan staat. Dat kost niets en houdt het verwijderen van rg-mh-portal niet tegen. Alleen de naam blijft zolang bezet.
