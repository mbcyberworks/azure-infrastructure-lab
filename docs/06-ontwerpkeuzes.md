# Ontwerpkeuzes

Hier leg ik vast welke keuzes ik maakte, waarom en wat ik daarvoor inleverde. Ik vulde dit document na elke module aan.

### 1. Sweden Central als regio

**Waarom.** De regio ligt in de EU en West Europe was op mijn subscription niet beschikbaar.

**Afweging.** Sweden Central ligt verder weg dan West Europe. Voor een lab maakt die extra vertraging niet uit. Niet elke VM-grootte is er altijd beschikbaar, zoals bleek bij T06.

### 2. Het hele lab in één resource group

**Waarom.** Alles van het lab staat bij elkaar, zodat ik het in één keer kan opruimen.

**Afweging.** Rechten, policy en kosten per onderdeel regelen wordt lastiger. Het kan wel, met rollen op losse resources en met tags, maar het is minder overzichtelijk. In een lab is dat niet nodig. In productie zou ik bijvoorbeeld het netwerk in een eigen resource group zetten, met een eigen beheerder.

### 3. Budget op de subscription en niet op het billing account

**Waarom.** Het budget dekt zo alles in de subscription en op subscription-niveau kan ik later een action group koppelen.

**Afweging.** Een budget waarschuwt alleen en stopt geen uitgaven. Daarom zet ik VM's na elke sessie op deallocated.

### 4. Rechten via groepen en niet via personen

**Waarom.** Een nieuwe medewerker zet ik in de juiste groep, zonder opnieuw rollen toe te wijzen.

**Afweging.** Een fout in het lidmaatschap van een groep raakt meer mensen tegelijk. Groepen moeten daarom klein en duidelijk blijven.

### 5. Drie subnetten

**Waarom.** Web en app hebben elk andere netwerkregels nodig. De private endpoints staan in een eigen subnet, zodat hun adressen en regels los staan van die van de VM's. Azure eist dat niet.

**Afweging.** Het geeft iets meer beheer dan één groot subnet.

### 6. Backend zonder publiek IP-adres

**Waarom.** Alleen de frontend hoeft bereikbaar te zijn. Elk publiek IP-adres is een extra ingang.

**Afweging.** De backend beheer ik met Run Command in plaats van SSH. Run Command voert scripts uit als root. Iedereen met de rol Contributor of Virtual Machine Contributor kan Run Command ook gebruiken en heeft daarmee feitelijk root op de VM. In dit lab geldt dat ook voor de groep MH-LAB-Operators.

### 7. Default outbound access alleen op snet-app

**Waarom.** De backend moet updates kunnen ophalen zonder publiek IP-adres. Sinds maart 2026 zijn nieuwe subnetten standaard privé.

**Afweging.** Dit is geen productie-oplossing. Daar zou ik een NAT Gateway gebruiken, maar die kost doorlopend geld.

### 8. Beheer alleen vanaf mijn eigen IP-adres, zonder Azure Bastion

**Waarom.** Bastion kost per uur. SSH en HTTP staan alleen open voor mijn eigen IP-adres.

**Afweging.** Verandert mijn thuis-IP, dan moet ik de NSG-regels bijwerken.

### 9. Standard_D2ads_v6 voor de VM's

**Waarom.** De B-serie is in Sweden Central niet beschikbaar voor mijn subscription en de quota voor DASv5 staat op 0. Eerst koos ik Standard_D2as_v4, omdat v6 alleen met NVMe werkt en ik dacht dat dat extra werk zou geven.

**Afweging.** Achteraf was dat een verkeerde inschatting. Nadat de VM's een paar dagen op deallocated hadden gestaan, vond Azure in Sweden Central geen capaciteit meer voor de D2as_v4. Ik heb beide VM's omgezet naar Standard_D2ads_v6. Bij een nieuwe VM regelt de portal NVMe zelf. Voortaan kies ik de nieuwste generatie die beschikbaar is. Deze VM's draaien alleen als ik oefen.

### 10. Expliciete deny op poort 8080 voor de rest van het VNet

**Waarom.** AllowVNetInBound laat anders elk subnet bij de backend. Pas de deny zorgt dat alleen snet-web erbij kan.

**Afweging.** De deny geldt alleen voor poort 8080. Andere poorten binnen het VNet blijven open via AllowVNetInBound. In productie zou ik onderaan een brede deny voor alle poorten vanaf VirtualNetwork zetten. De deny weigert ook health probes van een Azure Load Balancer op poort 8080. Komt er een load balancer voor de backend, dan zet ik op prioriteit 150 een allow vanaf de service tag AzureLoadBalancer.

### 11. Bron 10.20.1.0/24 en de service tag VirtualNetwork

**Waarom.** Het hele web-subnet mag bij de backend, zodat een tweede web-VM geen nieuwe regel nodig heeft. De service tag beweegt mee als de adresruimte groeit of als er later een VNet wordt gekoppeld.

**Afweging.** Alleen 10.20.1.10 toestaan zou strenger zijn. Dan pas ik de regel wel bij elke nieuwe web-VM aan.

### 12. NSG's op subnetten, niet op NIC's, en geen NSG op snet-private-endpoints

**Waarom.** Op subnetniveau regel ik het op één plek voor alle VM's in dat subnet. Een NSG werkt voor private endpoints alleen als ik network policies aanzet. Dat valt buiten dit lab.

**Afweging.** Een uitzondering voor één VM kan alleen met een extra NSG op die NIC. Toegang tot het storage account en de Key Vault regel ik met DNS, RBAC en public network access.

### 13. Drie vaste tags op elke resource

**Waarom.** Met project zie ik in Cost analysis wat dit lab kost, los van de rest van mijn subscription. Met owner weet ik wie verantwoordelijk is. Met environment houd ik lab en productie uit elkaar.

**Afweging.** Zonder policy moet ik ze bij elke resource zelf invullen. Dat ging bij vnet-mh en nsg-web mis. In productie wijs ik daarvoor een Azure Policy toe.

### 14. Demo-website alleen bereikbaar vanaf mijn eigen IP-adres

**Waarom.** De demo-website heeft geen inlog en draait op gewoon HTTP zonder WAF. De klant vraagt om een applicatie voor medewerkers, niet voor het publiek.

**Afweging.** Niemand anders kan de demo bekijken. In productie zou ik de app achter Application Gateway met WAF zetten, alleen HTTPS toestaan en gebruikers laten inloggen met Entra ID.

### 15. Vaste private IP-adressen, ingesteld op de netwerkkaart

**Waarom.** Mijn IP-plan en de configuratie van Nginx gaan uit van 10.20.1.10 en 10.20.2.10. Met Static kies ik het adres zelf. Ik stel het in Azure in en niet in Ubuntu, zodat de VM via DHCP het juiste adres krijgt.

**Afweging.** Nginx verwijst naar een IP-adres. In productie zou ik een naam in een private DNS zone gebruiken, zodat een nieuwe backend geen aanpassing in Nginx vraagt.

### 16. Auto-shutdown om 21:00 op beide VM's

**Waarom.** De VM's kosten geld zolang ze draaien. Vergeet ik ze na een sessie uit te zetten, dan zet Azure ze om 21:00 alsnog op deallocated.

**Afweging.** Het is een vangnet. Na elke sessie zet ik de VM's zelf uit. In productie past auto-shutdown alleen bij test- en ontwikkelomgevingen.

### 17. Een eenvoudige demo-workload in plaats van een echte applicatie

**Waarom.** Het lab gaat over het netwerk, de rechten en de opslag. Om dat te testen heb ik alleen een dienst nodig die op de juiste poort antwoordt. Nginx op vm-mh-web speelt de frontend en stuurt /api/ door naar de backend. Op vm-mh-app geeft de ingebouwde webserver van Python een vast antwoord op poort 8080. Zo zie ik direct of verkeer aankomt, geweigerd wordt of verdwijnt. Met een echte applicatie zou ik bij een fout niet meteen weten of het aan het netwerk ligt of aan de code.

**Afweging.** Dit is geen productieopstelling. Python raadt zijn ingebouwde webserver zelf af voor productie, omdat die alleen basale beveiligingscontroles doet. Er is ook geen HTTPS en geen inlog. Voor een echte applicatie van Merelhof zou ik App Service of containers gebruiken, met HTTPS en inloggen via Entra ID.

### 18. LRS voor het storage account

**Waarom.** Het lab bevat alleen dummydata. LRS bewaart drie kopieën in één datacenter en is de goedkoopste vorm van redundantie.

**Afweging.** Valt het datacenter uit, dan zijn de documenten tijdelijk niet bereikbaar. Voor echte vrachtbrieven zou ik ZRS kiezen, zodat de data over drie zones verspreid staat. Moet de data ook een regionale storing overleven, dan GZRS.

### 19. Account key access uit

**Waarom.** Een account key geeft volledige toegang tot alle data in het account, zonder dat zichtbaar is wie hem gebruikt. Iedereen met de actie listKeys, zoals een Contributor, kan zo'n key opvragen en daarmee alle documenten lezen. Zonder keys loopt alle toegang via Entra ID en RBAC. Elke actie staat dan in de logs met de identiteit die hem uitvoerde. Bij een managed identity is dat de VM en niet de persoon, zie module 08.

**Afweging.** Account SAS en service SAS werken niet meer, omdat die met de key worden ondertekend. Alleen een user delegation SAS werkt nog. Azure Files via SMB met een key werkt ook niet. Daarom staat de Files-oefening op een apart account.

### 20. Reader en Storage Blob Data Reader voor MH-LAB-Storage-Readers

**Waarom.** De datarol geeft leesrecht op de blobs. De portal toont het storage account alleen aan wie ook een beheerrol heeft, minimaal Reader op het storage account. Zonder Reader zag mh-reader in de portal geen enkel storage account. Beide rollen gelden alleen voor dit storage account.

**Afweging.** Met Reader ziet de groep ook de instellingen van het account. Wijzigen of keys opvragen kan niet. In productie lezen medewerkers documenten via een applicatie en niet via de portal. Dan is de Reader-rol niet nodig.

### 21. Uploadrol tijdelijk en alleen op de container

**Waarom.** Ik had alleen schrijfrecht nodig om één testbestand in documenten te zetten. Op de container geldt de rol niet voor andere containers. Na de upload heb ik hem weer verwijderd.

**Afweging.** Als Owner kan ik mezelf deze rol altijd opnieuw geven. Het is dus geen harde grens, maar het is wel zichtbaar in het Activity Log.

### 22. Lifecycle-regel naar Cool na 30 dagen

**Waarom.** Vrachtbrieven en pakbonnen worden na een maand bijna niet meer geopend. Cool is goedkoper voor opslag.

**Afweging.** Lezen uit Cool kost meer. Een blob die binnen 30 dagen na het verplaatsen wordt verwijderd, kost toch 30 dagen opslag. Archive heb ik niet gebruikt, omdat een document dan pas na uren weer te lezen is.

### 23. Private endpoint in plaats van een service endpoint

**Waarom.** Met een service endpoint blijft het verkeer op het netwerk van Azure, maar houdt het storage account een publiek adres en moet de firewall het subnet toelaten. Een private endpoint geeft het storage account een privé-IP in mijn VNet. Daardoor kan public network access helemaal uit.

**Afweging.** Een private endpoint kost geld per uur en per GB. Hij vraagt ook om private DNS. Een service endpoint is gratis.

### 24. Private DNS zone gekoppeld aan vnet-mh

**Waarom.** De gewone naam moet binnen het VNet naar 10.20.3.4 wijzen, zonder dat applicaties een andere naam gebruiken. De zone group op de private endpoint houdt het A-record vanzelf bij.

**Afweging.** In een omgeving met meerdere VNets en een kantoornetwerk zou ik de zone centraal beheren en Azure DNS Private Resolver gebruiken, zodat ook machines buiten Azure het privé-IP krijgen.

### 25. System-assigned managed identity met alleen de datarol

**Waarom.** De backend leest zonder sleutel of wachtwoord. De identiteit hoort bij vm-mh-app en verdwijnt met de VM. De VM leest via de API en heeft daarom geen Reader-rol nodig.

**Afweging.** Elk proces op de VM kan via IMDS een token ophalen. Wie de VM overneemt, kan dus ook de documenten en de API-sleutel in Key Vault lezen. Hebben meerdere VM's dezelfde rechten nodig, dan kies ik een user-assigned identity.

### 26. Public network access pas uit na een geslaagde test via de private endpoint

**Waarom.** Zolang het publieke endpoint open staat, werkt een client met de verkeerde DNS ook, zonder dat iemand het merkt. Connection troubleshoot liet dat zien. Door eerst het privépad te testen en daarna pas het publieke pad te sluiten, weet ik bij een fout waar het aan ligt.

**Afweging.** Vanaf mijn laptop kan ik geen containers of blobs meer bekijken in de portal. Instellingen en IAM werken wel, omdat die via Azure Resource Manager lopen.

### 27. Static drempel van 60 procent, gemiddeld over 5 minuten

**Waarom.** Door het gemiddelde over 5 minuten geeft een korte piek, zoals bij het opstarten, geen alert. Ik koos Static, omdat Dynamic eerst een paar dagen aan meetgegevens nodig heeft en mijn VM's meestal uit staan.

**Afweging.** 60 procent is laag. Ik koos dat zodat de test snel resultaat gaf. In productie meet ik eerst wat normaal is en leg ik de drempel hoger.

### 28. Eén action group met alleen e-mail

**Waarom.** Het lab heeft één beheerder. Een action group staat los van de alert rule, dus andere alerts kunnen hem later ook gebruiken.

**Afweging.** Een mail naar één persoon blijft liggen als die persoon er niet is. In productie zou ik een gedeelde mailbox of een koppeling met een ticketsysteem gebruiken.

### 29. Resource logs van de Blob-dienst naar law-mh

**Waarom.** Het Activity Log toont alleen beheeracties. Wie een document leest, zie ik alleen in de resource logs. Ik stuur StorageRead, StorageWrite en StorageDelete door. Dan zie ik per actie welke identiteit het was, vanaf welk IP-adres en hoe die identiteit inlogde.

**Afweging.** Elke leesactie wordt een regel in de workspace en ik betaal per GB. Bij veel verkeer loopt dat op. Voor lang bewaren, bijvoorbeeld voor een audit, zou ik de logs ook naar een goedkoper storage account sturen.

### 30. Activity Log niet doorgestuurd naar law-mh

**Waarom.** Azure bewaart het Activity Log 90 dagen. Voor dit lab is dat genoeg.

**Afweging.** In productie stuur ik het Activity Log wel naar een workspace. Dan bewaar ik het langer en kan ik beheeracties en leesacties in één query naast elkaar zetten.

### 31. Een nieuwe vault rsv-mh in plaats van vault-mwja5roq

**Waarom.** rsv-mh heeft een naam die bij de rest van het lab past en gebruikt LRS als back-upopslag. vault-mwja5roq ontstond vanzelf in module 06.

**Afweging.** Er staan nu tijdelijk twee vaults die ik apart moet opruimen. Omdat soft delete in beide vast aan staat, maakte de keuze voor het opruimen geen verschil.

### 32. LRS voor de back-upopslag

**Waarom.** Het lab bevat alleen dummydata en LRS is het goedkoopst. Deze instelling kan alleen veranderen zolang er nog niets in de vault beschermd wordt.

**Afweging.** Valt de regio uit, dan zijn de back-ups niet bereikbaar. Cross Region Restore werkt alleen met GRS. Voor echte klantdata hangt de keuze af van wat de klant nodig heeft. Moet herstel ook mogelijk zijn als de hele regio uitvalt, dan is GRS nodig.

### 33. Enhanced policy, dagelijks en 7 dagen bewaren

**Waarom.** Ik koos een Enhanced policy, omdat mijn VM's Trusted launch gebruiken. Lange tijd was dat daarvoor verplicht. Inmiddels kan het volgens Microsoft ook met een Standard policy. 7 dagen is genoeg voor een hersteltest.

**Afweging.** In productie hangt de bewaartermijn af van wat de klant nodig heeft. Dan komen er vaak wekelijkse en maandelijkse back-ups bij.

### 34. Herstelde schijf alleen-lezen aan een andere VM koppelen

**Waarom.** Zo kon ik de oude inhoud lezen zonder vm-mh-app te veranderen. Met ro en noload wordt er niets naar de herstelde schijf geschreven.

**Afweging.** Dit test de inhoud van de schijf, niet of de VM na een herstel opstart. Een volledig herstel als nieuwe VM kost meer tijd en geld.

### 35. Back-up direct na de test gestopt

**Waarom.** A12 was bewezen en de rest van het lab heeft deze back-up niet nodig. Met Delete Backup Data betaal ik niet meer voor de beschermde VM en zijn de 14 dagen soft delete gratis.

**Afweging.** vm-mh-app heeft nu geen back-up meer. Bij een echte klant kan dat niet.

### 36. Geen Key Vault in het basisontwerp

**Waarom.** In dit ontwerp is er geen geheim om te bewaren. De backend leest met een managed identity en account key access staat uit. Op de VM's staat alleen de publieke SSH-sleutel. Beheer loopt via mijn eigen Entra-account. Een sleutel die niet bestaat, kan ook niet uitlekken.

**Afweging.** Zodra er toch een geheim nodig is, bijvoorbeeld een API-sleutel van een vervoerder of een TLS-certificaat, komt dat in Key Vault. De backend leest het dan met zijn managed identity, zodat er nog steeds geen sleutel op de VM staat.

### 37. Key Vault voor de API-sleutel van de vervoerder

**Waarom.** De API van de vervoerder accepteert alleen een eigen API-sleutel en geen token van Entra ID. Daarom kan ik deze sleutel niet vervangen door een managed identity. Volgens Microsoft hoort een applicatie Key Vault te benaderen met een managed identity. Zo staat er nog steeds geen sleutel op de VM. Bron: [Best practices for using Azure Key Vault](https://learn.microsoft.com/en-us/azure/key-vault/general/best-practices).

**Afweging.** Key Vault beschermt de sleutel aan mijn kant. Lekt hij bij de vervoerder, dan moet ik hem nog steeds vervangen.

### 38. Een eigen vault voor de backend, met Azure RBAC op de vault

**Waarom.** Microsoft raadt een vault per applicatie per omgeving aan, met rollen op het niveau van de vault. Rollen op losse geheimen zijn bedoeld voor uitzonderingen. Ik koos Azure RBAC in plaats van access policies. Bij access policies kan iedereen met schrijfrechten op de vault, zoals een Contributor, zichzelf toegang tot de geheimen geven. Ook werken access policies niet met PIM. Bron: [Azure RBAC voor Key Vault](https://learn.microsoft.com/azure/key-vault/general/rbac-guide).

**Afweging.** Iedereen met Key Vault Secrets User op deze vault kan alle geheimen erin lezen, ook geheimen die er later bij komen. Daarom mogen er alleen geheimen van de backend in staan. Heeft een andere applicatie een geheim nodig, dan krijgt die een eigen vault.

### 39. Private endpoint en public network access uit

**Waarom.** Microsoft adviseert public network access uit te zetten en alleen private endpoints te gebruiken. Een service endpoint was goedkoper geweest, maar dan houdt de vault een publiek adres dat open moet staan voor het subnet.

**Afweging.** Een private endpoint kost geld per uur. Vanaf mijn laptop kan ik de geheimen niet meer beheren. In productie gebeurt dat via een pipeline of een beheer-VM in het netwerk.

### 40. Soft delete van 90 dagen en purge protection aan

**Waarom.** Microsoft adviseert purge protection. Een verwijderd geheim kan dan tijdens de bewaartermijn door niemand definitief worden gewist, ook niet door een kwaadwillende beheerder.

**Afweging.** Purge protection en de bewaartermijn zijn niet terug te draaien. Na het verwijderen blijft de vault 90 dagen in soft delete en blijft de naam bezet. Dat kost niets.

### 41. Audit logging naar law-mh

**Waarom.** Microsoft adviseert audit logging. Zo zie ik wie een geheim las, vanaf welk IP-adres en of het mocht.

**Afweging.** De logs kwamen in de algemene tabel AzureDiagnostics. Een alert op geweigerde pogingen heb ik niet ingesteld. In productie zou ik dat wel doen.

### 42. Tijdelijke beheerrol in plaats van PIM

**Waarom.** Microsoft adviseert beheerrollen just-in-time via PIM. Daarvoor is Entra ID P2 nodig. Ik gaf mezelf Key Vault Secrets Officer alleen voor het aanmaken van het geheim en verwijderde de rol daarna. Officer en geen Administrator, omdat ik geen rechten hoefde uit te delen.

**Afweging.** Als Owner kan ik mezelf de rol altijd opnieuw geven. Dat is wel zichtbaar in het Activity Log.

### 43. Vervaldatum, content type en tags op het geheim

**Waarom.** Azure Policy heeft ingebouwde regels die een vervaldatum en een content type op geheimen eisen. Een sleutel van een externe partij roteert niet vanzelf. De vervaldatum laat zien wanneer de sleutel vernieuwd moet worden, maar dwingt niets af. Een verlopen geheim blijft gewoon leesbaar. De tags laten zien waarvoor de sleutel is en hoe hij geroteerd wordt, zonder de waarde te openen. Bron: [About Azure Key Vault secrets](https://learn.microsoft.com/en-us/azure/key-vault/secrets/about-secrets).

**Afweging.** Er komt nog geen melding als de vervaldatum nadert. In productie zou ik daarvoor de gebeurtenissen van Key Vault via Event Grid gebruiken.

### 44. Geen Microsoft Defender for Key Vault

**Waarom.** Microsoft raadt Defender for Key Vault aan om verdachte activiteit te signaleren. In dit lab kost het geld, terwijl er geen echte aanvallen zijn om op te vangen.

**Afweging.** In productie zou ik het aanzetten.
