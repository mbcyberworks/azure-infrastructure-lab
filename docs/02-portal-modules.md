# Portal-route

Per module: wat ik heb gebouwd, waarom, de test en het resultaat.

## Module 01: Foundation en governance

**Wat ik bouwde.** De resource group rg-mh-portal in Sweden Central, met de tags project=AzureInfrastructureLab, environment=lab en owner=student. Daarnaast een maandbudget van 30 euro op de subscription, met e-mailmeldingen bij 50, 80 en 100 procent van de werkelijke kosten.

**Waarom.** De resource group houdt alle resources van de portal-route bij elkaar, zodat ik ze aan het eind in één keer kan opruimen. Resources nemen tags niet over van hun resource group, dus ik zet ze bij elke resource zelf. Het budget staat op de subscription, zodat het ook de Bicep-route dekt. Een budget waarschuwt alleen en stopt geen uitgaven.

**Lock.** Ik heb tijdelijk een Delete-lock op de resource group gezet. Verwijderen werd daarna geweigerd, ook voor mij als Owner. Daarna heb ik de lock weer verwijderd.

**Wat misging.** Mijn eerste budget kwam op het billing account terecht. In het formulier ligt de scope vast: je kiest hem op de pagina Budgets, voordat je op Add klikt. Ik heb het budget opnieuw gemaakt op de subscription en het oude verwijderd.

**Test A01.** `az group show -n rg-mh-portal` toont de resource group in swedencentral met de drie tags. Bewijs: P01, P02 en P03.

## Module 02: Entra ID en Azure RBAC

**Wat ik bouwde.** Drie testgebruikers, mh-operator, mh-viewer en mh-reader, en drie security groups met toegewezen lidmaatschap. MH-LAB-Operators kreeg Contributor op rg-mh-portal en MH-LAB-Viewers kreeg Reader. MH-LAB-Storage-Readers krijgt zijn rol in module 06, op het storage account.

**Waarom groepen.** Rechten hangen aan een groep en niet aan een persoon. Een nieuwe medewerker zet ik in de juiste groep, zonder opnieuw rollen toe te wijzen.

**Rechten van mijn eigen account.** Global Administrator in Entra ID om gebruikers en groepen te maken, en Owner op de subscription om rollen toe te wijzen. Global Administrator alleen geeft geen rechten op Azure-resources.

**Tests.** A02: mh-viewer kreeg AuthorizationFailed bij het toevoegen van een tag aan rg-mh-portal. A03: mh-operator kon dezelfde tag wel toevoegen. Daarna heb ik de tag weer verwijderd.

**Wat me opviel.** mh-reader zag geen enkele resource group: zonder rol heb je geen zicht. Check access toonde bij mh-viewer de scope This resource, omdat de rol direct op de resource group staat en via de groep binnenkomt.

## Module 03: VNet en subnetten

**Wat ik bouwde.** vnet-mh met de adresruimte 10.20.0.0/16 en drie subnetten van /24: snet-web (10.20.1.0/24), snet-app (10.20.2.0/24) en snet-private-endpoints (10.20.3.0/24). Elk subnet heeft 251 bruikbare adressen, omdat Azure er vijf reserveert.

**Uitgaand verkeer.** Sinds 31 maart 2026 zijn nieuwe subnetten standaard privé, en de portal zette die optie bij alle drie aan. Bij snet-app heb ik hem bewust uitgezet, zodat de backend zonder publiek IP updates kan ophalen. In productie zou ik daar een NAT Gateway voor gebruiken.

**Kosten.** DDoS Network Protection, Bastion en Firewall heb ik uitgelaten. Een VNet en subnetten zijn gratis.

**Wat me opviel.** De portal slaat het bereik van een subnet op in addressPrefixes in plaats van addressPrefix. Mijn eerste CLI-query liet daardoor geen bereik zien.

**Controle.** `az network vnet subnet list` toont drie subnetten zonder overlap, met default outbound access alleen op snet-app. Bewijs: P04 en P05.
