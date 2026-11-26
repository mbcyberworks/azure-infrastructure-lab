# Troubleshooting-logboek

Per storing: symptoom, hypothese, controle, bewijs, oorzaak, fix en hertest. T01 tot en met T05 heb ik zelf veroorzaakt om de diagnose te oefenen. T06 was een echte storing.

## T01 NSG

| Veld | Inhoud |
| --- | --- |
| Symptoom | De frontend gaf 200, `/api/` gaf 504 na 5,4 seconden. |
| Hypothese | Een time-out, dus het verkeer naar vm-mh-app werd onderweg weggegooid. Eerst uitsluiten dat de VM uit stond, daarna de NSG. |
| Controle | VM-status, IP flow verify inbound op 10.20.2.10:8080 vanaf 10.20.1.10, effective security rules en `ufw status` op vm-mh-app. |
| Bewijs | VM running en ufw inactive. IP flow verify: Access denied door Deny-8080-From-VNet. Bewijs: T01. |
| Oorzaak | Allow-8080-From-Web had als bron 10.20.9.0/24, terwijl vm-mh-web in 10.20.1.0/24 staat. Daardoor won Deny-8080-From-VNet. |
| Fix | Bron terug naar 10.20.1.0/24. |
| Hertest | `/api/` gaf 200 na 0,42 seconden. |

**Wat ik leerde.** Een NSG weigert niet hardop. Hij laat het pakket vallen en Nginx geeft na zijn eigen time-out van 5 seconden een 504. Een directe 502 had betekend dat het pakket wel aankwam, maar dat er niets luisterde.

## T02 DNS

| Veld | Inhoud |
| --- | --- |
| Symptoom | Geen foutmelding. vm-mh-app las test.txt nog, maar `getent` gaf het publieke adres 20.150.44.36 en curl verbond via dat adres. |
| Hypothese | De naam werd binnen vnet-mh niet meer via de private DNS zone opgezocht. |
| Controle | `getent` en curl met `%{remote_ip}` op vm-mh-app, `az storage account show`, Recordsets en Virtual Network Links van privatelink.blob.core.windows.net en StorageBlobLogs in law-mh. |
| Bewijs | Public network access stond op Disabled en toch gaf storage HTTP 200 via het publieke adres. Het A-record met 10.20.3.4 bestond nog, maar de VNet-link ontbrak. Bewijs: T02. |
| Oorzaak | De link tussen de private DNS zone en vnet-mh was verwijderd. |
| Fix | Nieuwe VNet-link link-vnet-mh, auto registration uit. |
| Hertest | `getent` gaf 10.20.3.4 en curl gaf HTTP 200 via 10.20.3.4. |

**Wat ik leerde.** Ik verwachtte een 403, omdat public network access uit staat. Microsoft laat verkeer uit het VNet van de private endpoint echter altijd toe, ook via het publieke adres. De storing bleef daardoor onzichtbaar: de backend werkte gewoon door. In de storage-logs stond bij beide paden 10.20.2.10 als bron. Alleen `getent` en het IP-adres waarmee curl verbond lieten zien dat het pad was veranderd. In een netwerk zonder uitgaand internet was dit wel een storing geweest, met een time-out.

## T03 RBAC

| Veld | Inhoud |
| --- | --- |
| Symptoom | HTTP 403 via 10.20.3.4 met de foutcode AuthorizationPermissionMismatch. |
| Hypothese | Het netwerkpad klopte, want de naam wees naar 10.20.3.4. Storage kende de identiteit, maar die miste het recht om te lezen. |
| Controle | `az role assignment list --assignee <principalId> --all` en Check access op het storage account. |
| Bewijs | Geen rollen en geen deny assignments voor de managed identity van vm-mh-app. Bewijs: T03. |
| Oorzaak | Storage Blob Data Reader voor vm-mh-app was verwijderd. |
| Fix | Storage Blob Data Reader opnieuw toegewezen aan de managed identity van vm-mh-app, op het storage account. |
| Hertest | HTTP 200 via 10.20.3.4. Na het verwijderen en na het toevoegen werkte de wijziging steeds binnen drie minuten. |

**Wat ik leerde.** Storage geeft bij een 403 verschillende foutcodes. AuthenticationFailed betekent dat het token niet klopt, AuthorizationFailure dat de firewall of public network access het verzoek tegenhoudt en AuthorizationPermissionMismatch dat de identiteit de juiste rol mist. De foutcode vertelt dus in welke laag ik moet zoeken.

## T04 VM

| Veld | Inhoud |
| --- | --- |
| Symptoom | De frontend gaf 200, `/api/` gaf 504 na 5,5 seconden. Hetzelfde symptoom als bij T01. |
| Hypothese | Aan het symptoom was T04 niet van T01 te onderscheiden. Daarom eerst de snelste controle: stond vm-mh-app aan? |
| Controle | `az vm get-instance-view` en het Activity Log van vm-mh-app. |
| Bewijs | VM deallocated. Het Activity Log toonde Deallocate Virtual Machine om 13:33 door mijn eigen account. Bewijs: T04. |
| Oorzaak | vm-mh-app was gedeallocate. |
| Fix | VM gestart. De backend startte vanzelf mee. |
| Hertest | `/api/` gaf 200 na 0,54 seconden. |

**Wat ik leerde.** Hetzelfde symptoom kan verschillende oorzaken hebben. Daarom begin ik met de controle die het snelst is en de meeste oorzaken uitsluit. IP flow verify werkt niet bij een VM die uit staat.

## T05 Uitgaand verkeer

| Veld | Inhoud |
| --- | --- |
| Symptoom | `apt-get update` op vm-mh-app gaf "connection timed out" voor azure.archive.ubuntu.com op poort 80. Run Command bleef werken. |
| Hypothese | Een time-out terwijl de VM aan stond, dus een NSG gooide het uitgaande verkeer weg. |
| Controle | IP flow verify outbound van 10.20.2.10 naar 51.12.153.52, op poort 80 en op poort 443. |
| Bewijs | Poort 80: Access denied door Deny-Internet-80-Test in nsg-app. Poort 443: Access allowed door AllowInternetOutBound. Bewijs: T05. |
| Oorzaak | De outbound-regel Deny-Internet-80-Test met prioriteit 100 blokkeerde poort 80 naar de service tag Internet. |
| Fix | Regel verwijderd. |
| Hertest | `apt-get update` haalde alle vier de lijsten op, exitcode 0. |

**Wat ik leerde.** Bij IP flow verify moet de richting kloppen. Mijn eerste test stond op Inbound en gaf DenyAllInBound. Dat antwoord klopte, maar op een andere vraag. apt begint de verbinding vanaf de VM, dus het is outbound. De service tag Internet omvat ook de publieke adressen van Azure zelf, zoals de Ubuntu-server in Sweden Central.

## T06 Echte storing: AllocationFailed

| Veld | Inhoud |
| --- | --- |
| Symptoom | Na een paar dagen deallocate startten beide VM's niet meer. Azure gaf AllocationFailed. |
| Hypothese | Geen capaciteit voor deze VM-grootte in Sweden Central. |
| Controle | De foutmelding bij het starten, de beschikbare groottes en mijn quota in de regio. |
| Bewijs | Opnieuw proberen hielp niet. Standard_D2ads_v6 was wel beschikbaar en paste binnen mijn quota. |
| Oorzaak | Geen capaciteit voor Standard_D2as_v4 in Sweden Central. Een gedeallocate VM heeft geen gegarandeerde plek. |
| Fix | Beide VM's omgezet naar Standard_D2ads_v6, met de schijfcontroller van SCSI naar NVMe. |
| Hertest | Beide VM's startten. Disk, IP-adres, managed identity en backend bleven behouden. |

Meer hierover staat bij module 07 in [docs/02](02-portal-modules.md) en bij ontwerpkeuze 9.
