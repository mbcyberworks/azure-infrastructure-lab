# Portal-route

Per module: wat ik heb gebouwd, waarom, de test en het resultaat.

## Module 01: Foundation en governance

**Wat ik bouwde.** De resource group rg-mh-portal in Sweden Central, met de tags project=AzureInfrastructureLab, environment=lab en owner=student. Daarnaast een maandbudget van 30 euro op de subscription, met e-mailmeldingen bij 50, 80 en 100 procent van de werkelijke kosten.

**Waarom.** De resource group houdt alle resources van de portal-route bij elkaar, zodat ik ze aan het eind in één keer kan opruimen. Resources nemen tags niet over van hun resource group, dus ik zet ze bij elke resource zelf. Het budget staat op de subscription, zodat het ook de Bicep-route dekt. Een budget waarschuwt alleen en stopt geen uitgaven.

**Lock.** Ik heb tijdelijk een Delete-lock, lock-mh-test, op de resource group gezet. Verwijderen werd daarna geweigerd, ook voor mij als Owner. Daarna heb ik de lock weer verwijderd.

**Wat misging.** Mijn eerste budget kwam op het billing account terecht. In het formulier ligt de scope vast: je kiest hem op de pagina Budgets, voordat je op Add klikt. Ik heb het budget opnieuw gemaakt op de subscription en het oude verwijderd.

**Test A01.** `az group show -n rg-mh-portal` toont de resource group in swedencentral met de drie tags. Bewijs: P01, P02 en P03.
