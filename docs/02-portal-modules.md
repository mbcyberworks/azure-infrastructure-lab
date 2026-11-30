# Modules

Bij elke module beschrijf ik wat ik bouwde, waarom, hoe ik het testte en wat eruit kwam.

- [Module 01: Foundation en governance](#module-01-foundation-en-governance)
- [Module 02: Entra ID en Azure RBAC](#module-02-entra-id-en-azure-rbac)
- [Module 03: VNet en subnetten](#module-03-vnet-en-subnetten)
- [Module 04: NSG-regels](#module-04-nsg-regels)
- [Module 05: Virtual machines en demo-workload](#module-05-virtual-machines-en-demo-workload)
- [Module 06: Azure Storage](#module-06-azure-storage)
- [Module 07: Private Endpoint, Private DNS en managed identity](#module-07-private-endpoint-private-dns-en-managed-identity)
- [Module 08: Monitoring en alerts](#module-08-monitoring-en-alerts)
- [Module 09: Back-up en herstel](#module-09-back-up-en-herstel)
- [Module 10: Troubleshooting](#module-10-troubleshooting)
- [Extra: Key Vault](#extra-key-vault)

## Module 01: Foundation en governance

**Wat ik bouwde.** De resource group rg-mh-portal in Sweden Central, met de tags project=AzureInfrastructureLab, environment=lab en owner=student. Daarnaast een maandbudget van 30 euro op de subscription, met e-mailmeldingen bij 50, 80 en 100 procent van de werkelijke kosten.

**Waarom.** De resource group houdt alle resources van de portal-route bij elkaar, zodat ik ze aan het eind in één keer kan opruimen. Resources nemen tags niet over van hun resource group, dus ik zet ze bij elke resource zelf. Het budget staat op de subscription, zodat het alles in die subscription dekt. Een budget waarschuwt alleen en stopt geen uitgaven.

**Lock.** Ik heb tijdelijk een Delete-lock op de resource group gezet. Verwijderen werd daarna geweigerd, ook voor mij als Owner. Daarna heb ik de lock weer verwijderd.

**Wat misging.** Mijn eerste budget kwam op het billing account terecht. In het formulier ligt de scope al vast. Je kiest hem op de pagina Budgets, voordat je op Add klikt. Ik heb het budget opnieuw gemaakt op de subscription en het oude verwijderd.

**Test A01.** `az group show -n rg-mh-portal` toont de resource group in swedencentral met de drie tags. Bewijs: [P01](../evidence/portal/P01-resourcegroup-tags.png), [P02](../evidence/portal/P02-budget-alert.png) en [P03](../evidence/portal/P03-resource-lock.png).

## Module 02: Entra ID en Azure RBAC

**Wat ik bouwde.** Drie testgebruikers en drie security groups met toegewezen lidmaatschap. De gebruikers heten mh-operator, mh-viewer en mh-reader. MH-LAB-Operators kreeg Contributor op rg-mh-portal en MH-LAB-Viewers kreeg Reader. MH-LAB-Storage-Readers krijgt zijn rol in module 06, op het storage account. Bewijs: [E01](../evidence/entra/E01-testgebruikers.png), [E02](../evidence/entra/E02-securitygroepen.png) en [E03](../evidence/entra/E03-groepsleden.png).

**Waarom groepen.** Rechten hangen aan een groep en niet aan een persoon. Een nieuwe medewerker zet ik in de juiste groep, zonder opnieuw rollen toe te wijzen.

**Rechten van mijn eigen account.** Mijn account heeft Global Administrator in Entra ID, om gebruikers en groepen te maken. Op de subscription ben ik Owner, zodat ik rollen kan toewijzen. Global Administrator alleen geeft geen rechten op Azure-resources. Voor gebruikers en groepen is User Administrator genoeg. In productie zou ik die rol gebruiken, en alleen tijdelijk via PIM.

**Tests.** A02: mh-viewer kreeg AuthorizationFailed bij het toevoegen van een tag aan rg-mh-portal. A03: mh-operator kon dezelfde tag wel toevoegen. Daarna heb ik de tag weer verwijderd. Bewijs: [E04](../evidence/entra/E04-rg-role-assignments.png), [E05](../evidence/entra/E05-check-access.png) en [E06](../evidence/entra/E06-reader-geweigerd.png).

**Wat opviel.** mh-reader zag geen enkele resource group. Zonder rol zie je niets. Check access toonde bij mh-viewer de scope This resource, omdat de rol direct op de resource group staat en via de groep binnenkomt.

## Module 03: VNet en subnetten

**Wat ik bouwde.** vnet-mh met de adresruimte 10.20.0.0/16 en drie subnetten van /24: snet-web (10.20.1.0/24), snet-app (10.20.2.0/24) en snet-private-endpoints (10.20.3.0/24). Elk subnet heeft 251 bruikbare adressen, omdat Azure er vijf reserveert.

**Uitgaand verkeer.** Sinds 31 maart 2026 zijn nieuwe subnetten standaard privé en de portal zette die optie bij alle drie aan. Bij snet-app heb ik hem bewust uitgezet, zodat de backend zonder publiek IP updates kan ophalen. In productie zou ik daar een NAT Gateway voor gebruiken.

**Kosten.** DDoS Network Protection, Bastion en Firewall heb ik uitgelaten. Een VNet en subnetten zijn gratis.

**Controle.** `az network vnet subnet list` toont drie subnetten zonder overlap, met default outbound access alleen op snet-app. Bewijs: [P04](../evidence/portal/P04-vnet-address-space.png) en [P05](../evidence/portal/P05-subnet-overview.png).

## Module 04: NSG-regels

**Wat ik bouwde.** Twee Network Security Groups. nsg-web op snet-web laat SSH op poort 22 en HTTP op poort 80 alleen toe vanaf mijn eigen IP-adres. nsg-app op snet-app staat TCP 8080 toe vanaf snet-web op prioriteit 100 en weigert TCP 8080 vanaf de rest van het VNet op prioriteit 200.

**Waarom de deny.** De standaardregel AllowVNetInBound op prioriteit 65000 laat al het verkeer binnen het VNet toe. Zonder de deny kon elk subnet bij poort 8080 van de backend. De allow voor snet-web heeft een lager nummer dan de deny, zodat de web-VM er als eerste doorheen komt.

**Waarschuwingen in de portal.** Bij de deny gaf de portal twee meldingen. Volgens de eerste omvat de service tag VirtualNetwork ook 168.63.129.16, het adres waarvandaan een Azure Load Balancer zijn health probes stuurt. Volgens de tweede gaat de deny vóór AllowVNetInBound. In dit lab hebben ze geen gevolgen, omdat er geen load balancer voor de backend staat en de deny alleen poort 8080 raakt.

**Wat misging.** Bij de eerste regel vulde ik poort 22 in als bronpoort en 8080 als bestemmingspoort. De bronpoort kiest de client zelf, dus die blijft op *. De poort van de dienst hoort bij de bestemming. Het protocol stond twee keer op Any in plaats van TCP. Ook ontbraken de tags op vnet-mh en nsg-web, omdat resources ze niet overnemen van hun resource group. Ik heb ze met één CLI-lus alsnog gezet. In productie zou ik dit afdwingen met de Azure Policy "Inherit a tag from the resource group if missing".

**Controle.** `az network nsg rule list` toont de verwachte regels en beide NSG's hangen aan het juiste subnet. Het echte verkeer test ik in module 05, als de VM's bestaan. Bewijs: [P06](../evidence/portal/P06-web-nsg-rules.png), [P07](../evidence/portal/P07-app-nsg-rules.png) en [P08](../evidence/portal/P08-nsg-associations.png).

## Module 05: Virtual machines en demo-workload

**Wat ik bouwde.** Twee Ubuntu 24.04-VM's van het type Standard_D2as_v4, met een SSH-sleutel voor de gebruiker labadmin. In module 07 heb ik ze omgezet naar Standard_D2ads_v6. vm-mh-web staat in snet-web op 10.20.1.10 en heeft het publieke IP-adres pip-mh-web. vm-mh-app staat in snet-app op 10.20.2.10 en heeft geen publiek IP-adres. Beide adressen staan op Static op de netwerkkaart. Op beide VM's staat auto-shutdown om 21:00 met een e-mail vooraf. Disk, netwerkkaart en publiek IP-adres verdwijnen mee als ik de VM verwijder.

**Workload.** Op vm-mh-web draait Nginx op poort 80. Nginx stuurt alles onder /api/ door naar 10.20.2.10:8080. Op vm-mh-app draait de ingebouwde webserver van Python als systemd-dienst mh-backend op poort 8080. Die geeft een vast JSON-antwoord terug. De backend heeft geen publiek IP-adres, dus ik beheer hem met Run Command. Script: [setup-demo-app.sh](../scripts/setup-demo-app.sh).

**Waarschuwingen in de portal.** Bij vm-mh-app meldde de portal dat de VM een default outbound IP heeft. Dat is de bewuste labafwijking uit ontwerpkeuze 7. Met Run Command zag ik dat de VM naar buiten gaat via een adres van Microsoft dat niet in mijn resource group staat. Bij de effective security rules stond daarnaast een Azure Virtual Network Manager met de regel DefaultIPv6OutboundDeny. In het Activity Log vond ik geen create-event voor deze resource. Ik ga er daarom van uit dat Azure hem zelf heeft aangemaakt. De regel blokkeert alleen uitgaand IPv6-verkeer naar een paar adressen van Microsoft. Mijn VNet gebruikt alleen IPv4, dus het lab merkt er niets van.

**Wat misging.** Bij vm-mh-app stond NIC network security group op Basic in plaats van None. De portal maakte daardoor de NSG vm-mh-app-nsg aan op de netwerkkaart. In de effective security rules zag ik toen twee NSG's. Het verkeer werkte nog, omdat AllowVNetInBound in die extra NSG het verkeer binnen het VNet doorliet. Toch ging het in tegen ontwerpkeuze 12, dus ik heb de NSG losgekoppeld en verwijderd.

**Test A04.** Beide VM's staan in het juiste subnet met een vast adres uit het IP-plan. vm-mh-app heeft geen publiek IP-adres. Bewijs: [P09](../evidence/portal/P09-web-vm-overview.png) en [P10](../evidence/portal/P10-app-vm-private-ip.png).

**Test A05.** Vanaf mijn laptop gaf /api/ het antwoord van de backend. Het verzoek ging naar vm-mh-web op poort 80 en van daar naar vm-mh-app op poort 8080. Poort 8080 op het publieke IP-adres gaf een time-out, omdat nsg-web daar geen regel voor heeft. SSH vanaf mijn eigen IP-adres werkte. Bewijs: [P11](../evidence/portal/P11-frontend-backend-test.png).

**Test A06.** Met IP flow verify heb ik drie pakketten naar vm-mh-app gesimuleerd. Een pakket van 10.20.1.10 naar poort 8080 kreeg Allowed door Allow-8080-From-Web. Een pakket van 10.20.3.10 naar poort 8080 kreeg Denied door Deny-8080-From-VNet. Op 10.20.3.10 staat geen VM. IP flow verify berekent alleen welke regel zou beslissen. Een pakket van 10.20.1.10 naar poort 22 kreeg Allowed door AllowVNetInBound. Dat is de afweging uit ontwerpkeuze 10. De deny geldt alleen voor poort 8080. Bewijs: [P26](../evidence/portal/P26-network-watcher-effective-rules.png) en [P26b](../evidence/portal/P26b-ip-flow-verify-deny.png).

**Weigering en time-out.** Ik heb de verbinding tussen web en app op twee manieren verbroken. Met de backend gestopt gaf /api/ binnen 0,06 seconden een 502. De app-VM weigerde de verbinding meteen, omdat er niets op 8080 luisterde. Met een tijdelijke outbound deny in nsg-web gaf /api/ na 5,07 seconden een 504. Het pakket werd weggegooid en Nginx wachtte zijn time-out van 5 seconden af. IP flow verify op de inbound van vm-mh-app gaf daarbij nog steeds Allowed. Pas de outbound-test op vm-mh-web toonde de deny. Bij een netwerkprobleem controleer ik dus beide kanten. Een deny in nsg-app boven de allow kon niet, omdat een NSG-prioriteit minimaal 100 is en dat nummer al door de allow werd gebruikt.

**Uitgaand verkeer.** Met Run Command op vm-mh-app werkten apt-get update en een HTTPS-verzoek naar de Ubuntu-repository. De backend kan dus zonder publiek IP-adres naar buiten. Bewijs: [P27](../evidence/portal/P27-app-egress-apt-runcommand.png).

**Temp disk.** Ik schreef een bestand naar /mnt op de temp disk en een bestand in de thuismap op de OS-disk. Na deallocate en opnieuw starten was het bestand op de temp disk weg en stond het andere bestand er nog. mh-backend startte vanzelf en /api/ gaf weer 200. Pas als een VM op deallocated staat, betaal je niet meer voor rekenkracht. Disks en het publieke IP-adres blijven wel geld kosten. Bewijs: [P12](../evidence/portal/P12-vm-disks-status.png).

## Module 06: Azure Storage

**Wat ik bouwde.** Het storage account stmhportal6fee42 in Sweden Central, Standard met LRS. Account key access staat uit en de portal gebruikt standaard Microsoft Entra ID. Anonieme toegang staat uit en alleen HTTPS met minimaal TLS 1.2 is toegestaan. Soft delete voor blobs en containers staat op 7 dagen. Public network access staat tijdelijk open voor alle netwerken. Dat zet ik in module 07 dicht, als de private endpoint er staat. In de private container documenten staat het testbestand test.txt.

**Rechten.** Als Owner kon ik de container aanmaken, maar niet openen. Owner heeft alleen Actions en geen DataActions. Om het testbestand te uploaden gaf ik mezelf tijdelijk Storage Blob Data Contributor op de container. Na de upload heb ik die rol weer verwijderd. De groep MH-LAB-Storage-Readers kreeg Storage Blob Data Reader en Reader op het storage account.

**Lifecycle.** De regel documenten-naar-cool verplaatst blobs in documenten/ naar Cool als ze 30 dagen niet zijn gewijzigd. Bewijs: [P15](../evidence/portal/P15-lifecycle-rule.png).

**Test A07.** Met de access key gaf de portal de melding "Key based authentication is not permitted on this storage account". Via Microsoft Entra ID lukte de upload wel. Daarna testte ik als mh-reader. Zonder de Reader-rol zag mh-reader geen enkel storage account in de portal. Met Reader erbij kon hij test.txt openen en downloaden. Uploaden mislukte, omdat Storage Blob Data Reader alleen leesrecht geeft. Bewijs: [P13](../evidence/portal/P13-storage-account.png), [P14](../evidence/portal/P14-blob-container.png) en [P28](../evidence/portal/P28-blob-shared-key-disabled.png).

**Azure Files.** Voor SMB gebruikte ik de account key, omdat ik geen identity-based authenticatie voor Azure Files had ingericht. Op stmhportal6fee42 staat account key access uit. Daarom oefende ik op het tijdelijke account stmhfiles6fee42 met de file share share-test. Bij de facturering koos ik pay-as-you-go in plaats van Provisioned v2, omdat ik voor een korte test niet voor gereserveerde capaciteit wil betalen. Het Connect-script koppelt de share via SMB op poort 445. Het zet de account key in leesbare tekst in /etc/smbcredentials en voegt een regel toe aan /etc/fstab. Bewijs: [P15b](../evidence/portal/P15b-fileshare.png).

**Wat misging.** Bij het aanmaken van de file share stond back-up standaard aan. Azure maakte daardoor de Recovery Services vault vault-mwja5roq aan en zette een AzureBackupProtectionLock op het storage account, waardoor verwijderen werd geweigerd. Ik heb in de vault de back-up gestopt met verwijdering van de back-updata en het storage account losgekoppeld. Daarmee verdween ook de lock en kon ik het account verwijderen. De vault zelf kan nog niet weg. Soft delete staat daar op Always-on. Die stand is niet uit te zetten. De verwijderde back-updata blijft daardoor nog 14 dagen bewaard. Daarnaast voerde ik het Connect-script per ongeluk uit op mijn laptop. Het bestand met de key en de regel in /etc/fstab heb ik daarna verwijderd. Omdat het storage account niet meer bestaat, is die key ook waardeloos.

## Module 07: Private Endpoint, Private DNS en managed identity

**Wat ik bouwde.** De private endpoint pe-mh-blob in snet-private-endpoints, gekoppeld aan de Blob-dienst van stmhportal6fee42. Hij kreeg het adres 10.20.3.4. Azure maakte daarbij de private DNS zone privatelink.blob.core.windows.net aan, met een A-record voor het storage account en een link naar vnet-mh. vm-mh-app kreeg een system-assigned managed identity met de rol Storage Blob Data Reader op het storage account. Daarna zette ik public network access uit.

**DNS.** Voordat de private endpoint er was, wees de naam stmhportal6fee42.blob.core.windows.net vanaf mijn laptop rechtstreeks naar een publiek IP-adres. Daarna kwam er een CNAME tussen, naar stmhportal6fee42.privatelink.blob.core.windows.net. Op mijn laptop leidt die naam nog steeds naar het publieke adres. Binnen vnet-mh geeft de private DNS zone 10.20.3.4 terug. Applicaties blijven dus de gewone naam gebruiken. Bewijs: [P16](../evidence/portal/P16-private-endpoint-approved.png) en [P17](../evidence/portal/P17-private-dns-records-link.png).

**Test A08.** Met Run Command op vm-mh-app gaf getent voor de gewone naam 10.20.3.4. Bewijs: [P18](../evidence/portal/P18-internal-dns-blob-test.png).

**Test A09.** De backend-VM heeft een eigen identiteit in Entra ID. Met Run Command vroeg ik namens die identiteit een tijdelijk token aan bij de Instance Metadata Service (IMDS) van de VM. Met dat token las ik test.txt uit de container documenten. Het antwoord was "vertrouwelijke testdata". Er staat dus nergens een sleutel of wachtwoord op de VM. Het token zelf heb ik niet getoond, alleen de lengte. Wie het token heeft, kan het bestand namelijk lezen zolang het geldig is. Script: [lees-blob.sh](../scripts/lees-blob.sh). Bewijs: [E07](../evidence/entra/E07-vm-managed-identity.png), [E08](../evidence/entra/E08-blob-data-reader.png) en [P18](../evidence/portal/P18-internal-dns-blob-test.png).

**Test A10.** Na het uitzetten van public network access kon vm-mh-app het bestand nog steeds lezen. Vanaf mijn laptop gaf een verzoek zonder inlog een 403. Dat bewijst alleen weinig, want anonieme toegang stond al uit. Daarom testte ik ook als mh-reader in de portal. mh-reader heeft de datarol, maar kreeg een 403 met de melding dat de netwerkinstellingen van het storage account de toegang blokkeren. Bewijs: [P19](../evidence/portal/P19-external-access-denied.png).

**Connection troubleshoot.** Met Network Watcher testte ik de verbinding van vm-mh-app naar het storage account op poort 443. Op naam testte de tool het publieke adres en niet 10.20.3.4. De tool gebruikte dus niet de DNS van de VM. Op IP-adres gaf de test next hop type PrivateEndpoint, een systeemroute die Azure zelf toevoegt. Een tool test dus niet altijd hetzelfde pad als de applicatie. Bewijs: [P18b](../evidence/portal/P18b-connection-troubleshoot.png).

**Wat misging.** Nadat ze een paar dagen op deallocated hadden gestaan, startten beide VM's niet meer. Azure gaf AllocationFailed, omdat er in Sweden Central geen capaciteit was voor de Standard_D2as_v4. Wachten hielp niet. Ik heb beide VM's omgezet naar Standard_D2ads_v6, de huidige generatie. Die werkt alleen met NVMe, dus ik heb in hetzelfde commando de schijfcontroller van SCSI naar NVMe omgezet. De OS-disk ondersteunde dat al. Disk, vast IP-adres, managed identity en backend bleven behouden. Wel is de temp disk veranderd: die heet nu /dev/nvme1n1 en wordt niet meer vanzelf aan /mnt gekoppeld. Een bestand in /mnt komt nu op de OS-disk terecht.

**Grens van deze controle.** Een Contributor kan account key access en public network access weer aanzetten. Dit bewijst dus dat het lab nu zonder sleutels en zonder publiek pad werkt, niet dat een kwaadwillende Contributor nooit bij de data kan.

## Module 08: Monitoring en alerts

**Wat ik bouwde.** De action group ag-mh-beheer, de alert rule alert-web-cpu op vm-mh-web, de Log Analytics workspace law-mh in Sweden Central en de diagnostic setting diag-blob-law op de Blob-dienst van stmhportal6fee42.

**Activity Log.** In Monitor → Activity log zocht ik op wanneer ik in module 07 public network access had uitgezet. De gebeurtenis "Update Storage Account Create" zag ik eerst niet. Hij stond gegroepeerd onder een controle van Azure Policy en kwam pas tevoorschijn toen ik die regel openklapte. Change history liet precies zien wat er veranderde. De instelling publicNetworkAccess ging van Enabled naar Disabled en networkAcls.defaultAction van Allow naar Deny. Het Activity Log toont alleen beheeracties. Wie een bestand leest, staat er niet in. Bewijs: [P20](../evidence/portal/P20-activitylog.png).

**Metrics.** Percentage CPU en Available Memory Bytes van vm-mh-web zijn host metrics. Azure meet ze buiten de VM, zonder agent. Zolang de VM op deallocated stond, waren er geen meetpunten. De portal tekende daar een stippellijn.

**Alert.** De action group ag-mh-beheer stuurt een mail naar mijn adres. Een nieuw adres moest ik eerst bevestigen met een eenmalige code. Zonder die bevestiging krijgt het adres geen meldingen. De alert rule alert-web-cpu kijkt elke minuut naar de gemiddelde CPU over de laatste 5 minuten. Boven 60 procent gaat hij af.

**Test A11.** Met Run Command liet ik beide vCPU's van vm-mh-web 8 minuten op 100 procent draaien. Na 5 minuten ging de alert af met een gemiddelde van 60,8 procent en kreeg ik een mail. Een paar minuten na het einde van de belasting kwam een tweede mail dat de alert was opgelost. Script: [cpu-belasting.sh](../scripts/cpu-belasting.sh). Bewijs: [P21](../evidence/portal/P21-metrics-alert.png).

Daarna stuurde ik met een diagnostic setting de resource logs van de Blob-dienst naar de Log Analytics workspace law-mh. Via Run Command liet ik vm-mh-app test.txt drie keer lezen met zijn managed identity. Een KQL-query op StorageBlobLogs toonde drie leesacties met AuthenticationType OAuth, het IP-adres 10.20.2.10 en status 200. Bewijs: [P22](../evidence/portal/P22-log-analytics-query.png).

**Wat opviel.** De diagnostic setting moest op de Blob-dienst staan en niet op het storage account zelf. Op het niveau van het account kun je alleen metrics doorsturen. Log Analytics toont tijden in UTC, dus 13:37 in de logs was 14:37 bij mij. Ik heb ook de nieuwe Observability Agent geprobeerd. Hij vond de drie leesacties en koppelde het object-ID via Azure Resource Graph aan de managed identity van vm-mh-app. Ik heb hem dezelfde vraag drie keer gesteld. Twee keer zag hij dat er vlak voor de leesacties een Run Command op vm-mh-app was gestart. Eén keer vond hij die niet en concludeerde hij dat er geen aanwijzing was voor een menselijke gebruiker. Het Activity Log liet zien dat ik de Run Command had gestart met mijn eigen account. Wat de agent vindt, controleer ik daarom zelf. De agent is ook niet gratis. Hij kostte 1,36 euro, bijna evenveel als de VM's, zie [docs/05](05-kosten-opruimen.md).

**Grens van deze controle.** In de storage logs staat de VM als lezer en niet de persoon die Run Command startte. Wie Run Command mag gebruiken, kan dus via de managed identity data lezen zonder zelf een datarol te hebben. Het Activity Log laat zien wie Run Command startte. Het script zelf staat er niet in. Door beide logs naast elkaar te leggen, kon ik in deze test de leesacties aan mijn eigen Run Command koppelen. Met meer gebruikers en processen tegelijk is een tijdstip alleen niet genoeg als bewijs. Een Contributor kan ook de diagnostic setting verwijderen. Dan stoppen de logs, maar die wijziging staat wel in het Activity Log.

## Module 09: Back-up en herstel

**Wat ik bouwde.** De Recovery Services vault rsv-mh in Sweden Central, met LRS voor de back-upopslag. De policy pol-mh-dagelijks maakt elke dag om 19:00 een back-up en bewaart die 7 dagen. Het is een Enhanced policy, die Trusted launch ondersteunt. vm-mh-app viel onder deze policy.

**Test A12.** Met Run Command schreef ik op vm-mh-app het bestand /opt/mh/backup-marker.txt, met de tekst "origineel" en de tijd. Een minuut later startte ik een back-up. Toen het herstelpunt er was, overschreef ik het bestand met "gewijzigd na de backup". Script: [backup-markering.sh](../scripts/backup-markering.sh). Bewijs: [P23](../evidence/portal/P23-backup-policy-job.png).

Daarna herstelde ik de schijf met Restore disks. Als staging location gebruikte ik het tijdelijke storage account stmhrestore6fee42. Daar kwamen alleen de instellingen van de VM en een ARM-template in. De herstelde schijf zelf werd een losse managed disk in rg-mh-portal. Het herstel duurde iets meer dan een minuut, omdat het herstelpunt nog als snapshot bestond. Bewijs: [P24](../evidence/portal/P24-restore-job-result.png).

Ik koppelde de herstelde schijf als extra schijf aan vm-mh-web. Met Run Command koppelde ik de partitie alleen-lezen aan een map, met de opties ro en noload. Met noload schrijft Linux ook niets naar het journal van het bestandssysteem. Het script liet zien dat het op vm-mh-web draaide, dat de schijf van vm-mh-app kwam en dat het bestand "origineel 2026-11-25T12:57:46Z" bevatte. Op vm-mh-app zelf stond op dat moment "gewijzigd na de backup". Het herstelpunt bevat dus de schijf zoals die was op het moment van de back-up. Script: [herstel-controleren.sh](../scripts/herstel-controleren.sh). Bewijs: [P25](../evidence/portal/P25-restore-content-verify.png).

Daarna koppelde ik de schijf meteen weer los. Beide schijven hebben hetzelfde label, dus bij een herstart had vm-mh-web van de verkeerde schijf kunnen opstarten.

**Wat opviel.** Ik wilde soft delete in de vault uitzetten, zodat ik hem na de test meteen kon opruimen. Dat kan niet meer. Microsoft heeft soft delete in nieuwe Recovery Services vaults vast aangezet. Ik kon alleen de bewaartermijn kiezen, tussen 14 en 180 dagen. Ik koos 14 dagen, want die zijn gratis. Verder toont de portal tijden door elkaar in UTC en in Nederlandse tijd, soms op hetzelfde scherm. Ook de naam van de herstelde schijf bevat de tijd in UTC.

**Wat misging.** Bij het aanmaken van stmhrestore6fee42 gaf de portal de fout StorageAccountOperationInProgress. De portal stuurde de instellingen voor soft delete al terwijl het account nog werd aangemaakt. Daarna lukte het wel.

**Opruimen.** Na de test verwijderde ik de herstelde schijf en stmhrestore6fee42. De back-up van vm-mh-app stopte ik met Delete Backup Data. Die data blijft 14 dagen in soft delete. rsv-mh kan daarom pas na 9 december weg.

**Grens van deze controle.** Ik heb de inhoud van een herstelde schijf gecontroleerd en geen complete VM teruggezet. Of vm-mh-app na een volledig herstel opstart en de backend weer draait, heb ik niet getest. De test laat ook zien dat wie mag herstellen, bij de data kan. Met Restore disks kun je de schijf aan een andere VM koppelen en alle bestanden lezen.

## Module 10: Troubleshooting

**Wat ik deed.** Ik veroorzaakte vijf storingen in het lab en loste ze steeds op dezelfde manier op, van symptoom en hypothese tot fix en hertest. Ik veranderde niets voordat ik een hypothese had getoetst. Het volledige logboek staat in [docs/04](04-troubleshooting-logboek.md). Daar staat ook de echte storing uit module 07.

**Test A13.** Bij alle vijf storingen wees een controle de oorzaak aan. Na de fix slaagde de hertest. Bewijs: T01 tot en met T05.

**Wat opviel.** T01 en T04 gaven precies hetzelfde symptoom, een 504 na ruim 5 seconden. Pas de eerste controle haalde ze uit elkaar. Bij T02 verwachtte ik een foutmelding, maar de backend bleef gewoon werken via het publieke adres van storage. Dat bleek gedocumenteerd gedrag van Microsoft. Zonder `getent` en het IP-adres waarmee curl verbond, had ik niet gezien dat het pad was veranderd.

## Extra: Key Vault

**Waarom.** De backend van Merelhof haalt track-and-trace op bij een vervoerder met een API-sleutel. De API van de vervoerder accepteert alleen die sleutel en geen token van Entra ID. Daarom kan ik hem niet vervangen door een managed identity. In het basisontwerp is er geen geheim, zie ontwerpkeuze 36. Deze oefening laat zien hoe ik een geheim beheer als het er toch is. Ik gebruikte een dummysleutel en volgde de [best practices van Microsoft voor Key Vault](https://learn.microsoft.com/en-us/azure/key-vault/general/best-practices) en voor [Azure RBAC bij Key Vault](https://learn.microsoft.com/azure/key-vault/general/rbac-guide).

**Wat ik bouwde.** De Key Vault kv-mh-6fee42 in Sweden Central, Standard, met Azure RBAC als permission model. Soft delete bewaart verwijderde objecten 90 dagen en purge protection staat aan. De diagnostic setting diag-kv-law stuurt de auditlogs naar law-mh. Het geheim vervoerder-api-key heeft content type text/plain, een vervaldatum na 90 dagen en de tags toepassing en rotatie. vm-mh-app kreeg de rol Key Vault Secrets User op de vault. De private endpoint pe-mh-kv kreeg 10.20.3.5, met de private DNS zone privatelink.vaultcore.azure.net. Daarna zette ik public network access uit. Bewijs: [P29](../evidence/portal/P29-kv-config.png).

**Test A14.** Met Run Command vroeg vm-mh-app via IMDS een token aan voor Key Vault en las daarmee het geheim. De naam kv-mh-6fee42.vault.azure.net wees naar 10.20.3.5. Het script verving de waarde door VERBORGEN, zodat het geheim niet in de uitvoer van Run Command terechtkwam. Wel zichtbaar waren het content type, de tags, de vervaldatum en recoveryLevel Recoverable. Dat laatste bevestigt dat purge protection aan staat. De instelling zelf staat op [P29](../evidence/portal/P29-kv-config.png). Script: [lees-geheim.sh](../scripts/lees-geheim.sh). Bewijs: [P30](../evidence/portal/P30-kv-read-from-vm.png).

Daarna verwijderde ik mijn eigen rol Key Vault Secrets Officer. De portal gaf meteen "The operation is not allowed by RBAC". Nadat ik public network access had uitgezet, veranderde de melding in "Public network access is disabled and request is not from a trusted service nor via an approved private link". vm-mh-app kon het geheim daarna nog steeds lezen. Bewijs: [P31](../evidence/portal/P31-kv-public-access-disabled.png).

In law-mh stonden de leesacties van de managed identity van vm-mh-app, vanaf 10.20.2.10 en met status 200. Mijn geweigerde pogingen stonden er ook in, met status 403. Ook stond erbij of het netwerk of RBAC de reden was. Bewijs: [P32](../evidence/portal/P32-kv-auditlog.png).

**Wat opviel.** De wizard toont bij Selected networks alleen virtual networks. Een IP-adres kon ik pas na het aanmaken toevoegen. Bij de diagnostic setting liet de portal niet kiezen voor een eigen tabel, dus de logs kwamen in de algemene tabel AzureDiagnostics. Die logs begonnen pas ongeveer twintig minuten na het aanmaken van de diagnostic setting. Het aanmaken van het geheim en de eerste leesactie staan er daardoor niet in. Bij de geweigerde pogingen stond ResultType op Success. Of een verzoek mocht, zie je aan ResultSignature en de statuscode. Content type is in de portal optioneel, maar Azure Policy heeft er een ingebouwde regel voor. Daarom vulde ik het achteraf in. In de auditlog stonden ook twee geweigerde pogingen zonder gebruiker. De user agent liet zien dat ze uit mijn eigen Firefox kwamen. De portal vroeg de lijst met geheimen op met een eigen app-ID, die niet in mijn tenant staat. Zonder de kolommen voor app-ID en user agent had ik die regels niet kunnen verklaren.

**Grens van deze controle.** Wie de rol Key Vault Secrets User op deze vault heeft, kan elk geheim erin lezen en niet alleen deze sleutel. Daarom hoort elke applicatie een eigen vault te hebben. Wie Run Command mag gebruiken op vm-mh-app, kan via de managed identity ook dit geheim lezen, net als de documenten in storage. In de auditlog staat dan de identiteit van de VM en niet de persoon.
