# Portal-route

Per module: wat ik heb gebouwd, waarom, de test en het resultaat.

## Module 01: Foundation en governance

**Wat ik bouwde.** De resource group rg-mh-portal in Sweden Central, met de tags project=AzureInfrastructureLab, environment=lab en owner=student. Daarnaast een maandbudget van 30 euro op de subscription, met e-mailmeldingen bij 50, 80 en 100 procent van de werkelijke kosten.

**Waarom.** De resource group houdt alle resources van de portal-route bij elkaar, zodat ik ze aan het eind in één keer kan opruimen. Resources nemen tags niet over van hun resource group, dus ik zet ze bij elke resource zelf. Het budget staat op de subscription, zodat het ook de Bicep-route dekt. Een budget waarschuwt alleen en stopt geen uitgaven.

**Lock.** Ik heb tijdelijk een Delete-lock op de resource group gezet. Verwijderen werd daarna geweigerd, ook voor mij als Owner. Daarna heb ik de lock weer verwijderd.

**Wat misging.** Mijn eerste budget kwam op het billing account terecht. In het formulier ligt de scope vast: je kiest hem op de pagina Budgets, voordat je op Add klikt. Ik heb het budget opnieuw gemaakt op de subscription en het oude verwijderd.

**Test A01.** `az group show -n rg-mh-portal` toont de resource group in swedencentral met de drie tags. Bewijs: P01, P02 en P03.

## Module 02: Entra ID en Azure RBAC

**Wat ik bouwde.** Drie testgebruikers, mh-operator, mh-viewer en mh-reader en drie security groups met toegewezen lidmaatschap. MH-LAB-Operators kreeg Contributor op rg-mh-portal en MH-LAB-Viewers kreeg Reader. MH-LAB-Storage-Readers krijgt zijn rol in module 06, op het storage account.

**Waarom groepen.** Rechten hangen aan een groep en niet aan een persoon. Een nieuwe medewerker zet ik in de juiste groep, zonder opnieuw rollen toe te wijzen.

**Rechten van mijn eigen account.** Global Administrator in Entra ID om gebruikers en groepen te maken en Owner op de subscription om rollen toe te wijzen. Global Administrator alleen geeft geen rechten op Azure-resources.

**Tests.** A02: mh-viewer kreeg AuthorizationFailed bij het toevoegen van een tag aan rg-mh-portal. A03: mh-operator kon dezelfde tag wel toevoegen. Daarna heb ik de tag weer verwijderd.

**Wat me opviel.** mh-reader zag geen enkele resource group: zonder rol heb je geen zicht. Check access toonde bij mh-viewer de scope This resource, omdat de rol direct op de resource group staat en via de groep binnenkomt.

## Module 03: VNet en subnetten

**Wat ik bouwde.** vnet-mh met de adresruimte 10.20.0.0/16 en drie subnetten van /24: snet-web (10.20.1.0/24), snet-app (10.20.2.0/24) en snet-private-endpoints (10.20.3.0/24). Elk subnet heeft 251 bruikbare adressen, omdat Azure er vijf reserveert.

**Uitgaand verkeer.** Sinds 31 maart 2026 zijn nieuwe subnetten standaard privé en de portal zette die optie bij alle drie aan. Bij snet-app heb ik hem bewust uitgezet, zodat de backend zonder publiek IP updates kan ophalen. In productie zou ik daar een NAT Gateway voor gebruiken.

**Kosten.** DDoS Network Protection, Bastion en Firewall heb ik uitgelaten. Een VNet en subnetten zijn gratis.

**Controle.** `az network vnet subnet list` toont drie subnetten zonder overlap, met default outbound access alleen op snet-app. Bewijs: P04 en P05.
## Module 04: NSG-regels

**Wat ik bouwde.** Twee Network Security Groups. nsg-web op snet-web laat SSH op poort 22 en HTTP op poort 80 alleen toe vanaf mijn eigen IP-adres. nsg-app op snet-app staat TCP 8080 toe vanaf snet-web op prioriteit 100 en weigert TCP 8080 vanaf de rest van het VNet op prioriteit 200.

**Waarom de deny.** De standaardregel AllowVNetInBound op prioriteit 65000 laat al het verkeer binnen het VNet toe. Zonder de deny kon elk subnet bij poort 8080 van de backend. De allow voor snet-web heeft een lager nummer dan de deny, zodat de web-VM er als eerste doorheen komt.

**Waarschuwingen in de portal.** Bij de deny gaf de portal twee meldingen. De eerste: de service tag VirtualNetwork omvat ook 168.63.129.16, het adres waarvandaan een Azure Load Balancer zijn health probes stuurt. De tweede: de deny gaat vóór AllowVNetInBound. In dit lab hebben ze geen gevolgen, omdat er geen load balancer voor de backend staat en de deny alleen poort 8080 raakt.

**Wat misging.** Bij de eerste regel vulde ik poort 22 in als bronpoort en 8080 als bestemmingspoort. De bronpoort kiest de client zelf, dus die blijft op *. De poort van de dienst hoort bij de bestemming. Het protocol stond twee keer op Any in plaats van TCP. Ook ontbraken de tags op vnet-mh en nsg-web, omdat resources ze niet overnemen van hun resource group. Ik heb ze met één CLI-lus alsnog gezet. In productie zou ik dit afdwingen met de Azure Policy "Inherit a tag from the resource group if missing".

**Controle.** `az network nsg rule list` toont de verwachte regels en beide NSG's hangen aan het juiste subnet. Het echte verkeer test ik in module 05, als de VM's bestaan. Bewijs: P06, P07 en P08.
