# Architectuur en IP-plan

## Diagram

Van buitenaf is alleen de frontend bereikbaar, en alleen vanaf het IP-adres van de beheerder. De backend, het storage account en de Key Vault zijn alleen via het interne netwerk te bereiken.

```mermaid
flowchart LR
  B["Beheerder, eigen IP"] -->|"SSH 22 en HTTP 80"| WEB
  subgraph VNET["vnet-mh 10.20.0.0/16"]
    subgraph SW["snet-web 10.20.1.0/24"]
      WEB["vm-mh-web<br>10.20.1.10"]
    end
    subgraph SA["snet-app 10.20.2.0/24"]
      APP["vm-mh-app<br>10.20.2.10"]
    end
    subgraph SP["snet-private-endpoints 10.20.3.0/24"]
      PE["pe-mh-blob<br>10.20.3.4"]
      PEK["pe-mh-kv<br>10.20.3.5"]
    end
  end
  WEB -->|"TCP 8080"| APP
  APP -->|"HTTPS 443, managed identity"| PE
  APP -->|"HTTPS 443, managed identity"| PEK
  PE --> ST[("Blob Storage<br>public access uit")]
  PEK --> KV[("Key Vault<br>public access uit")]
  X["Externe client"] -. "geblokkeerd" .-> ST
  X -. "geblokkeerd" .-> KV
```

Er zijn drie subnetten. Web en app hebben elk andere netwerkregels nodig. De private endpoints staan in een eigen subnet, los van de VM's. Azure eist dat niet, maar zo blijven de adressen en regels overzichtelijk. De backend krijgt geen publiek IP-adres en is dus niet rechtstreeks vanaf internet bereikbaar. Verkeer naar de backend loopt via de frontend.

## IP-plan

| Segment | Prefix | Component | Vast IP-adres | Blootstelling |
| --- | --- | --- | --- | --- |
| vnet-mh | 10.20.0.0/16 | Overkoepelend netwerk | | Privé |
| snet-web | 10.20.1.0/24 | vm-mh-web | 10.20.1.10 | Publiek IP, alleen bereikbaar vanaf het beheerders-IP |
| snet-app | 10.20.2.0/24 | vm-mh-app | 10.20.2.10 | Geen publiek IP |
| snet-private-endpoints | 10.20.3.0/24 | pe-mh-blob, pe-mh-kv | 10.20.3.4 en 10.20.3.5, toegewezen door Azure | Alleen via het interne netwerk |

Azure reserveert in elk subnet vijf adressen: .0 voor het netwerk, .1 voor de gateway, .2 en .3 voor Azure DNS en .255 als broadcast. Het eerste bruikbare adres is dus .4. Ik gebruik .10, zodat de vaste adressen makkelijk te onthouden zijn.

## Verkeersmatrix

| Bron | Bestemming | Poort | Uitkomst | Geregeld door |
| --- | --- | --- | --- | --- |
| Beheerders-IP | vm-mh-web | TCP 22 | Toegestaan | nsg-web, Allow-SSH-Admin (100) |
| Beheerders-IP | vm-mh-web | TCP 80 | Toegestaan | nsg-web, Allow-HTTP-Admin (110) |
| Ander internetadres | vm-mh-web | TCP 22 en 80 | Geweigerd | nsg-web, DenyAllInBound (65500) |
| vm-mh-web, 10.20.1.10 | vm-mh-app | TCP 8080 | Toegestaan | nsg-app, Allow-8080-From-Web (100) |
| 10.20.3.10, gesimuleerd | vm-mh-app | TCP 8080 | Geweigerd | nsg-app, Deny-8080-From-VNet (200) |
| Internet | vm-mh-app | Alle | Niet bereikbaar | Geen publiek IP |
| vm-mh-app | Blob via pe-mh-blob | TCP 443 | Toegestaan | Private endpoint, Private DNS en Storage Blob Data Reader |
| Externe client | Blob Storage | TCP 443 | Geweigerd | Public network access uit |
| vm-mh-app | Key Vault via pe-mh-kv | TCP 443 | Toegestaan | Private endpoint, Private DNS en Key Vault Secrets User |
| Externe client | Key Vault | TCP 443 | Geweigerd | Public network access uit |

Een subnet alleen zorgt niet voor scheiding. Elke NSG heeft de standaardregel AllowVNetInBound (65000), die al het verkeer binnen het VNet toelaat. Daarom staat op nsg-app eerst een allow voor snet-web op prioriteit 100 en daarna een expliciete deny voor de rest van het VNet op prioriteit 200. De regel met het laagste nummer wordt als eerste bekeken.

De regel met 10.20.3.10 test ik met IP flow verify. Dat is een gesimuleerde beslissing over een pakket en geen echt pakket van een derde machine.

## Naamconventie

Namen volgen het patroon type, klant en functie: rg-mh-portal, vnet-mh, vm-mh-web. Storage accounts mogen geen streepjes bevatten en moeten wereldwijd uniek zijn. Daarom krijgen ze een vaste suffix van zes tekens, bijvoorbeeld stmhportal plus suffix.

| Resource | Naam |
| --- | --- |
| Resource group | rg-mh-portal |
| Netwerk | vnet-mh, snet-web, snet-app, snet-private-endpoints |
| NSG's | nsg-web, nsg-app |
| VM's | vm-mh-web, vm-mh-app |
| Publiek IP | pip-mh-web |
| Storage accounts | stmhportal, tijdelijk stmhfiles en stmhrestore, steeds met suffix |
| Private endpoints | pe-mh-blob, pe-mh-kv |
| Key Vault | kv-mh met suffix |
| Monitoring | law-mh, ag-mh-beheer, alert-web-cpu |
| Backup | rsv-mh, pol-mh-dagelijks |
| Entra-groepen | MH-LAB-Operators, MH-LAB-Viewers, MH-LAB-Storage-Readers |
| Testgebruikers | mh-operator, mh-viewer, mh-reader |

Elke resource krijgt de tags project=AzureInfrastructureLab, environment=lab en owner=student.

## Labafwijking: uitgaand verkeer van snet-app

Nieuwe subnetten zijn sinds 31 maart 2026 standaard privé. Een VM zonder publiek IP heeft dan geen uitgaande internettoegang, tenzij je die expliciet regelt. De backend moet wel packages kunnen installeren en de resultaten van Run Command kunnen terugsturen via TCP 443.

Daarom staat default outbound access alleen op snet-app aan. Op snet-web en snet-private-endpoints staat hij uit. In productie zou ik een NAT Gateway of een centrale uitgang via Azure Firewall gebruiken. Dat doe ik hier niet, omdat een NAT Gateway doorlopend kost. De backend krijgt in geen geval een publiek IP-adres.
