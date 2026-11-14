# Ontwerpkeuzes

Hier leg ik vast welke keuzes ik maakte, waarom, en wat ik daarvoor inleverde. Ik werk dit document bij na elke module.

### 1. Sweden Central als regio voor beide routes

**Waarom:** de regio ligt in de EU, en West Europe was op mijn subscription niet beschikbaar.
**Afweging:** voor dit lab geen. Ik leg de regio één keer vast en wissel niet ongemerkt.

### 2. Beide routes in één subscription, elk in een eigen resource group

**Waarom:** resource providers en quota waren al geregeld, één budget dekt alles, en opruimen kan per resource group.
**Afweging:** geen harde scheiding van facturatie of policy. In een lab zonder productie is daar geen reden voor.

### 3. Budget op de subscription en niet op het billing account

**Waarom:** het budget dekt zo beide routes, en op subscription-niveau kan ik later een action group koppelen.
**Afweging:** een budget waarschuwt alleen en stopt geen uitgaven. Daarom zet ik VM's na elke sessie op deallocated.

### 4. Rechten via groepen en niet via personen

**Waarom:** een nieuwe medewerker zet ik in de juiste groep, zonder opnieuw rollen toe te wijzen.
**Afweging:** een fout in het lidmaatschap van een groep raakt meer mensen tegelijk. Groepen moeten daarom klein en duidelijk blijven.

### 5. Drie subnetten

**Waarom:** web en app hebben elk andere netwerkregels nodig, en een private endpoint hoort niet tussen de VM's.
**Afweging:** iets meer beheer dan één groot subnet.

### 6. Backend zonder publiek IP-adres

**Waarom:** alleen de frontend hoeft bereikbaar te zijn. Elk publiek IP-adres is een extra ingang.
**Afweging:** de backend beheer ik met Run Command in plaats van SSH.

### 7. Default outbound access alleen op snet-app

**Waarom:** de backend moet updates kunnen ophalen zonder publiek IP-adres. Sinds maart 2026 zijn nieuwe subnetten standaard privé.
**Afweging:** dit is geen productie-oplossing. Daar zou ik een NAT Gateway gebruiken, maar die kost doorlopend geld.

### 8. Beheer alleen vanaf mijn eigen IP-adres, zonder Azure Bastion

**Waarom:** Bastion kost per uur. SSH en HTTP staan alleen open voor mijn eigen IP-adres.
**Afweging:** verandert mijn thuis-IP, dan moet ik de NSG-regels bijwerken.

### 9. Standard_D2as_v4 voor de VM's

**Waarom:** de B-serie is in Sweden Central niet beschikbaar voor mijn subscription, en de quota voor DASv5 staat op 0. DASv4 heeft een limiet van 10 vCPU's, genoeg voor twee VM's. De nieuwere v6-groottes werken alleen met NVMe-schijven, wat extra instellingen vraagt.
**Afweging:** duurder dan een B-serie, dus deze VM's draaien alleen als ik oefen.
