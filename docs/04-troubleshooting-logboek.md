# Troubleshooting-logboek

Ik pakte elke storing op dezelfde manier aan, van symptoom en hypothese tot fix en hertest. T01 tot en met T05 heb ik zelf veroorzaakt om de diagnose te oefenen. T06 was een echte storing.

## T01 NSG

| Veld | Inhoud |
| --- | --- |
| Symptoom | De frontend gaf 200, `/api/` gaf 504 na 5,4 seconden. |
| Hypothese | Een time-out, dus waarschijnlijk werd het verkeer naar vm-mh-app onderweg weggegooid. Eerst uitsluiten dat de VM uit stond, daarna de NSG. |
| Controle | VM-status, IP flow verify inbound op 10.20.2.10:8080 vanaf 10.20.1.10, effective security rules en `ufw status` op vm-mh-app. |
| Bewijs | VM running en ufw inactive. IP flow verify: Access denied door Deny-8080-From-VNet. [Screenshot T01](../evidence/troubleshooting/T01-nsg-diagnose.png) |
| Oorzaak | Allow-8080-From-Web had als bron 10.20.9.0/24, terwijl vm-mh-web in 10.20.1.0/24 staat. Daardoor won Deny-8080-From-VNet. |
| Fix | Bron terug naar 10.20.1.0/24. |
| Hertest | `/api/` gaf 200 na 0,42 seconden. |

**Wat ik leerde.** Een NSG stuurt geen weigering terug. Hij laat het pakket vallen en Nginx geeft na zijn eigen time-out van 5 seconden een 504. Een 504 zegt dus alleen dat er geen antwoord kwam, niet waarom. Een directe 502 had erop gewezen dat het pakket wel aankwam, bijvoorbeeld bij een backend die niet luisterde.

## T02 DNS

| Veld | Inhoud |
| --- | --- |
| Symptoom | Geen foutmelding. vm-mh-app las test.txt nog, maar `getent` gaf het publieke adres 20.150.44.36 en curl verbond via dat adres. |
| Hypothese | De naam werd binnen vnet-mh niet meer via de private DNS zone opgezocht. |
| Controle | `getent` en curl met `%{remote_ip}` op vm-mh-app, `az storage account show`, Recordsets en Virtual Network Links van privatelink.blob.core.windows.net en StorageBlobLogs in law-mh. |
| Bewijs | Public network access stond op Disabled en toch gaf storage HTTP 200 via het publieke adres. Het A-record met 10.20.3.4 bestond nog, maar de VNet-link ontbrak. [Screenshot T02](../evidence/troubleshooting/T02-dns-diagnose.png) |
| Oorzaak | De link tussen de private DNS zone en vnet-mh was verwijderd. |
| Fix | Nieuwe VNet-link link-vnet-mh, auto registration uit. |
| Hertest | `getent` gaf 10.20.3.4 en curl gaf HTTP 200 via 10.20.3.4. |

**Wat ik leerde.** Ik verwachtte een 403, omdat public network access uit staat. Volgens [de documentatie van Microsoft](https://learn.microsoft.com/en-us/azure/storage/common/storage-private-endpoints) is verkeer uit het VNet van een private endpoint altijd toegestaan, ook als public network access uit staat. Mijn test liet zien dat dit ook geldt voor verkeer naar het publieke adres. Hoe Azure dat verzoek als verkeer uit het VNet herkent, heb ik niet kunnen vaststellen. De storing bleef daardoor onzichtbaar. De backend werkte gewoon door. In de storage-logs stond bij beide paden 10.20.2.10 als bron. Alleen `getent` en het IP-adres waarmee curl verbond lieten zien dat het pad was veranderd. In een netwerk zonder uitgaand internet was dit wel een storing geweest, met een time-out.

## T03 RBAC

| Veld | Inhoud |
| --- | --- |
| Symptoom | HTTP 403 via 10.20.3.4 met de foutcode AuthorizationPermissionMismatch. |
| Hypothese | Het netwerkpad klopte, want de naam wees naar 10.20.3.4. Storage kende de identiteit, maar die miste het recht om te lezen. |
| Controle | `az role assignment list --assignee <principalId> --all` en Check access op het storage account. |
| Bewijs | Geen rollen en geen deny assignments voor de managed identity van vm-mh-app. [Screenshot T03](../evidence/troubleshooting/T03-rbac-diagnose.png) |
| Oorzaak | Storage Blob Data Reader voor vm-mh-app was verwijderd. |
| Fix | Storage Blob Data Reader opnieuw toegewezen aan de managed identity van vm-mh-app, op het storage account. |
| Hertest | HTTP 200 via 10.20.3.4. Na het verwijderen en na het toevoegen werkte de wijziging steeds binnen drie minuten. |

**Wat ik leerde.** Storage geeft bij een 403 verschillende foutcodes.

- AuthenticationFailed: het token klopt niet.
- AuthorizationFailure: de firewall of public network access houdt het verzoek tegen.
- AuthorizationPermissionMismatch: de identiteit mist de juiste rol.

Aan de foutcode zie ik dus in welke laag ik moet zoeken.

## T04 VM

| Veld | Inhoud |
| --- | --- |
| Symptoom | De frontend gaf 200, `/api/` gaf 504 na 5,5 seconden. Hetzelfde symptoom als bij T01. |
| Hypothese | Aan het symptoom was T04 niet van T01 te onderscheiden. Daarom keek ik eerst of vm-mh-app aan stond. Dat is de snelste controle. |
| Controle | `az vm get-instance-view` en het Activity Log van vm-mh-app. |
| Bewijs | VM deallocated. Het Activity Log toonde Deallocate Virtual Machine om 13:33 door mijn eigen account. [Screenshot T04](../evidence/troubleshooting/T04-vm-diagnose.png) |
| Oorzaak | vm-mh-app stond op deallocated. |
| Fix | VM gestart. De backend startte vanzelf mee. |
| Hertest | `/api/` gaf 200 na 0,54 seconden. |

**Wat ik leerde.** Hetzelfde symptoom kan verschillende oorzaken hebben. Daarom begin ik met de controle die het snelst is en de meeste oorzaken uitsluit. IP flow verify werkt niet bij een VM die uit staat.

## T05 Uitgaand verkeer

| Veld | Inhoud |
| --- | --- |
| Symptoom | `apt-get update` op vm-mh-app gaf "connection timed out" voor azure.archive.ubuntu.com op poort 80. Run Command bleef werken. |
| Hypothese | Een time-out terwijl de VM aan stond. Waarschijnlijk gooide een NSG het uitgaande verkeer weg. |
| Controle | IP flow verify outbound van 10.20.2.10 naar 51.12.153.52, op poort 80 en op poort 443. |
| Bewijs | Poort 80: Access denied door Deny-Internet-80-Test in nsg-app. Poort 443: Access allowed door AllowInternetOutBound. [Screenshot T05](../evidence/troubleshooting/T05-outbound-diagnose.png) |
| Oorzaak | De outbound-regel Deny-Internet-80-Test met prioriteit 100 blokkeerde poort 80 naar de service tag Internet. |
| Fix | Regel verwijderd. |
| Hertest | `apt-get update` haalde alle vier de lijsten op, exitcode 0. |

**Wat ik leerde.** Bij IP flow verify moet de richting kloppen. Mijn eerste test stond op Inbound en gaf DenyAllInBound. Dat antwoord klopte, maar op een andere vraag. De verbinding van apt begint op de VM, dus het is outbound. De service tag Internet omvat ook de publieke adressen van Azure zelf, zoals de Ubuntu-mirror van Azure in Sweden Central.

## T06 Echte storing: AllocationFailed

| Veld | Inhoud |
| --- | --- |
| Symptoom | Nadat ze een paar dagen op deallocated hadden gestaan, startten beide VM's niet meer. Azure gaf AllocationFailed. |
| Hypothese | Geen capaciteit voor deze VM-grootte in Sweden Central. |
| Controle | De foutmelding bij het starten, de beschikbare groottes en mijn quota in de regio. |
| Bewijs | Opnieuw proberen hielp niet. Standard_D2ads_v6 was wel beschikbaar en paste binnen mijn quota. |
| Oorzaak | Geen capaciteit voor Standard_D2as_v4 in Sweden Central. Een VM die op deallocated staat, heeft geen gegarandeerde plek. |
| Fix | Beide VM's omgezet naar Standard_D2ads_v6, met de schijfcontroller van SCSI naar NVMe. |
| Hertest | Beide VM's startten. Disk, IP-adres, managed identity en backend bleven behouden. |

Meer hierover staat bij module 07 in [docs/02](02-portal-modules.md) en bij ontwerpkeuze 9.
