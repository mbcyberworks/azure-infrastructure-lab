# Azure Infrastructure Lab

Een Azure-omgeving voor de fictieve klant Merelhof Logistiek, ontworpen, gebouwd, getest en opnieuw uitgerold. Eerst met de hand in de Azure Portal, daarna met Azure CLI en eigen Bicep.

```mermaid
flowchart LR
  B[Beheerder vanaf eigen IP] -->|SSH en HTTP| WEB
  subgraph vnet-mh 10.20.0.0/16
    subgraph snet-web
      WEB[vm-mh-web]
    end
    subgraph snet-app
      APP[vm-mh-app]
    end
    subgraph snet-private-endpoints
      PE[pe-mh-blob]
    end
  end
  WEB -->|TCP 8080| APP
  APP -->|HTTPS met managed identity| PE
  PE --> ST[(Blob Storage, public access uit)]
```

## De opdracht

De klant wil een eenvoudige webapplicatie, een niet-publieke backend, toegang tot documenten, rechten via groepen, monitoring en herstelbaarheid.

## Stand van zaken

| Onderdeel | Status |
| --- | --- |
| Route 1, Azure Portal | Module 01 tot en met 07 af |
| Tests | A01 tot en met A10 geslaagd, zie het [testplan](docs/04-testplan-resultaten.md) |
| Volgt | Monitoring, back-up en herstel, troubleshooting, de CLI- en Bicep-route en de vergelijking van beide routes |

## Wat er staat

| Onderdeel | Waar |
| --- | --- |
| Klantopdracht en ontwerp | [docs/00-klantopdracht.md](docs/00-klantopdracht.md), [docs/01-architectuur-ipplan.md](docs/01-architectuur-ipplan.md) |
| Portal-route | [docs/02-portal-modules.md](docs/02-portal-modules.md) |
| CLI- en Bicep-route | [docs/03-cli-bicep-route.md](docs/03-cli-bicep-route.md) (volgt) |
| Testresultaten | [docs/04-testplan-resultaten.md](docs/04-testplan-resultaten.md) |
| Storingen | [docs/05-troubleshooting-logboek.md](docs/05-troubleshooting-logboek.md) (volgt) |
| Kosten en cleanup | [docs/06-kosten-cleanup.md](docs/06-kosten-cleanup.md) (volgt) |
| Vergelijking van de routes | [docs/07-routevergelijking.md](docs/07-routevergelijking.md) (volgt) |
| Ontwerpkeuzes | [docs/08-ontwerpkeuzes.md](docs/08-ontwerpkeuzes.md) |

## Uitrollen met Bicep

Volgt in module 11. Daar rol ik dezelfde omgeving opnieuw uit met Azure CLI en eigen Bicep, in een aparte resource group.

## Over dit lab

Dit is een lab met alleen dummydata. Geen enkele sleutel of wachtwoord staat in deze repository.

De scripts in dit project zijn met AI gemaakt.

Geschreven door Maurice Boon. Meer op [mbcyberworks.nl](https://mbcyberworks.nl).
