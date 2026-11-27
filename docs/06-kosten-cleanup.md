# Kosten en cleanup

## Budget

## Werkelijke kosten

## Cleanup

De Recovery Services vault vault-mwja5roq uit module 06 kan pas na 30 november weg. Soft delete staat op Always-on, dus de verwijderde back-updata van share-test blijft tot die datum bewaard. Zolang de vault bestaat, kan ik rg-mh-portal niet in één keer verwijderen.

De Recovery Services vault rsv-mh uit module 09 kan pas na 9 december weg. De back-up van vm-mh-app is gestopt met Delete Backup Data en staat tot die datum in soft delete. Azure maakte voor de snapshots van de back-up ook de resource group AzureBackupRG_swedencentral_1 aan. Die verwijder ik als rsv-mh weg is.

De Key Vault kv-mh-6fee42 blijft na het verwijderen 90 dagen in soft delete, omdat purge protection aan staat. Dat kost niets en houdt het verwijderen van rg-mh-portal niet tegen. Alleen de naam blijft zolang bezet.
