# Azure Infrastructure Lab

Voor een fictieve klant heb ik in Azure een kleine, beveiligde omgeving ontworpen, gebouwd en getest. Wat ik bouwde, waarom, hoe ik het testte en wat er misging, staat in deze repo.

## De opdracht

Merelhof Logistiek is een logistiek bedrijf met twintig medewerkers. Het wil een eenvoudige webapplicatie, een backend die niet vanaf internet bereikbaar is en veilige opslag voor vrachtbrieven en pakbonnen. Rechten lopen via groepen. De omgeving moet bewaakt worden en te herstellen zijn.

```mermaid
flowchart LR
  B["Beheerder, eigen IP"] -->|"SSH en HTTP"| WEB
  subgraph VNET["vnet-mh 10.20.0.0/16"]
    subgraph SW["snet-web"]
      WEB["vm-mh-web<br>Nginx"]
    end
    subgraph SA["snet-app"]
      APP["vm-mh-app<br>backend"]
    end
    subgraph SP["snet-private-endpoints"]
      PEB["pe-mh-blob"]
      PEK["pe-mh-kv"]
    end
  end
  WEB -->|"TCP 8080"| APP
  APP -->|"managed identity"| PEB
  APP -->|"managed identity"| PEK
  PEB --> ST[("Blob Storage")]
  PEK --> KV[("Key Vault")]
```

## Wat ik bouwde

| Laag | Wat er staat |
| --- | --- |
| Netwerk | Een VNet met drie subnetten. NSG's laten van buitenaf alleen mijn eigen IP-adres toe. Poort 8080 van de backend is alleen bereikbaar vanuit het web-subnet. |
| Servers | Een webserver met Nginx en een backend zonder publiek IP-adres |
| Opslag | Een storage account waarop toegang met de account key uit staat, alleen bereikbaar via een private endpoint |
| Geheimen | Een Key Vault voor de API-sleutel van een vervoerder, ook alleen via een private endpoint |
| Toegang | Rechten via groepen. De backend leest met een managed identity, zonder wachtwoord. |
| Monitoring | Log Analytics, een alert op CPU-gebruik en logs van wie welke data las |
| Herstel | Azure Backup voor de backend-VM. In een hersteltest zette ik een schijf terug en las ik het oude bestand weer uit. |

Alle veertien tests zijn geslaagd. Het overzicht staat in het [testplan](docs/03-testplan-resultaten.md).

## Drie dingen die ik leerde

- **Een storing die geen storing leek.** Ik haalde de DNS-koppeling van de private endpoint weg en verwachtte een foutmelding. De backend bleef gewoon werken, alleen via het publieke adres van storage. [Logboek T02](docs/04-troubleshooting-logboek.md#t02-dns)
- **Wie las het document?** De logs van storage wezen de VM aan. Pas het Activity Log liet zien wie er via Run Command achter zat. [Module 08](docs/02-portal-modules.md#module-08-monitoring-en-alerts)
- **Een back-up bewijst pas iets na een hersteltest.** Ik zette een herstelde schijf aan een andere VM en las het oude bestand terug. [Module 09](docs/02-portal-modules.md#module-09-back-up-en-herstel)

## Grenzen van dit lab

- Poort 8080 van de backend is alleen bereikbaar vanuit het web-subnet. Andere poorten binnen het VNet staan nog open via AllowVNetInBound.
- Wie Run Command mag gebruiken, kan via de managed identity van vm-mh-app de documenten en de API-sleutel lezen. In de logs staat dan de VM en niet de persoon.
- Een Contributor kan account key access en public network access weer aanzetten.
- Ik heb een herstelde schijf gecontroleerd, maar geen complete VM teruggezet.
- De backend gaat via default outbound access naar internet. In productie zou ik een NAT Gateway of Azure Firewall gebruiken.
- De demo-website heeft geen HTTPS, geen inlog en geen WAF.

## Wat er staat

| Onderdeel | Waar |
| --- | --- |
| Klantopdracht | [docs/00-klantopdracht.md](docs/00-klantopdracht.md) |
| Architectuur, IP-plan en verkeersmatrix | [docs/01-architectuur-ipplan.md](docs/01-architectuur-ipplan.md) |
| Wat ik per module deed | [docs/02-portal-modules.md](docs/02-portal-modules.md) |
| Testplan en resultaten | [docs/03-testplan-resultaten.md](docs/03-testplan-resultaten.md) |
| Troubleshooting-logboek | [docs/04-troubleshooting-logboek.md](docs/04-troubleshooting-logboek.md) |
| Kosten en opruimen | [docs/05-kosten-opruimen.md](docs/05-kosten-opruimen.md) |
| Ontwerpkeuzes | [docs/06-ontwerpkeuzes.md](docs/06-ontwerpkeuzes.md) |
| Scripts die ik op de VM's draaide | [scripts/](scripts/) |
| Screenshots | [evidence/](evidence/) |

## Over dit lab

Het lab bevat alleen dummydata. Er staat geen sleutel of wachtwoord in deze repository. De scripts in [scripts/](scripts/) heb ik met hulp van AI geschreven. Wat ze doen en waarom, leg ik per module uit.

Geschreven door Maurice Boon. Meer op [mbcyberworks.nl](https://mbcyberworks.nl).
