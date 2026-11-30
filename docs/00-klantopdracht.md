# Klantopdracht

## De klant

Merelhof Logistiek is een fictief logistiek bedrijf met twintig medewerkers. Het bedrijf wil een eenvoudige webapplicatie met een backend die niet vanaf internet bereikbaar is. Medewerkers moeten documenten kunnen inzien, zoals vrachtbrieven en pakbonnen. Rechten lopen via groepen. De omgeving moet bewaakt worden en na een fout te herstellen zijn. Later vroeg de klant ook om de API-sleutel van een vervoerder veilig te bewaren. Die komt in Key Vault.

Ik bouw geen Microsoft 365-omgeving en geen kantoornetwerk. Drie testgebruikers zijn genoeg om te laten zien dat het rechtenmodel werkt. Alle documenten in dit lab zijn dummydata. Het lab gaat over de infrastructuur en de beveiliging eromheen, niet over een complete applicatie. De demo-app heeft geen inlog voor medewerkers en gebruikt de API-sleutel niet. Dat de backend bij de documenten en de sleutel kan, laat ik zien met Run Command.

## Gebruikersrollen

| Groep | Taak | Azure-rol |
| --- | --- | --- |
| Operators | Beheren de omgeving | Contributor op de resource group |
| Viewers | Kijken mee, maar wijzigen niets | Reader op de resource group |
| Storage Readers | Lezen alleen documenten | Storage Blob Data Reader op het storage account |

De backend-VM leest documenten met zijn eigen managed identity. Daardoor staat er geen wachtwoord of sleutel op de VM.

Account key access staat uit, zodat een Contributor niet met de accountsleutel bij de documenten kan. Een Contributor kan die instelling wel weer aanzetten. Het is dus een controle op sleutelgebruik en geen garantie tegen een kwaadwillende beheerder.

Met Contributor kunnen Operators ook Run Command gebruiken. Zo kunnen ze via de managed identity van vm-mh-app de documenten en de API-sleutel lezen, zonder zelf een datarol te hebben. Zie [ontwerpkeuze 6](06-ontwerpkeuzes.md#6-backend-zonder-publiek-ip-adres).

## Appverkeer

Alleen het IP-adres van de beheerder mag de web-VM bereiken, via SSH voor beheer en via HTTP om de website te testen. De web-VM stuurt verzoeken door naar de backend op TCP-poort 8080. De backend heeft geen publiek IP-adres en is vanaf internet niet bereikbaar. Andere bronnen in het netwerk worden op poort 8080 expliciet geweigerd.

De backend leest documenten uit Blob Storage via een private endpoint, zodat dat verkeer binnen het VNet blijft. Van buitenaf is de opslag niet bereikbaar, omdat public network access uitstaat.

De volledige verkeersmatrix staat in [01-architectuur-ipplan.md](01-architectuur-ipplan.md).

## Acceptatietests

Alle veertien tests staan in [03-testplan-resultaten.md](03-testplan-resultaten.md). Deze vijf laten het best zien of het ontwerp werkt:

| Test | Wat het bewijst |
| --- | --- |
| A05 | De frontend krijgt via TCP 8080 antwoord van de backend. |
| A06 | Een andere bron in het VNet komt niet bij poort 8080. Dat controleer ik met IP flow verify, een gesimuleerde test met bron 10.20.3.10. |
| A08 | De gewone Blob-naam verwijst vanaf de backend naar een privé-IP-adres. |
| A09 | De backend leest een document met zijn managed identity, zonder sleutel of wachtwoord. |
| A10 | Van buiten het netwerk kan niemand de documenten lezen. |

## Kostenrisico's en regio

Deze onderdelen kunnen geld blijven kosten:

- VM's, zolang ze draaien. Na elke sessie zet ik ze op deallocated.
- Schijven, ook als de VM uit staat.
- Het publieke IP-adres van de web-VM.
- De private endpoints en de private DNS zones.
- De Log Analytics workspace, op basis van de hoeveelheid ingelezen data.
- Back-ups in de Recovery Services vault.

Een budget-alert waarschuwt bij oplopende kosten, maar stopt niets. Aan het eind verwijder ik de resource group en de testgebruikers.

Ik gebruik Sweden Central. De regio ligt in de EU en West Europe was op mijn subscription niet beschikbaar.

Voor de VM's werd het `Standard_D2ads_v6`, met 2 vCPU's en 8 GB geheugen. De goedkopere B-serie is in deze regio niet beschikbaar voor mijn subscription. Eerst gebruikte ik de `Standard_D2as_v4`, maar daarvoor vond Azure na een tijd geen capaciteit meer. Ontwerpkeuze 9 legt uit hoe dat ging.
