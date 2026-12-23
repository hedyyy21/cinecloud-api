# Interprétation des résultats

## Scénario de démonstration

Le scénario génère 180 requêtes métier pendant environ une minute, dont 120 requêtes valides et 60 requêtes volontairement en erreur HTTP 404.

## Trafic HTTP

Le trafic atteint un pic d'environ 2,7 requêtes par seconde. Cette valeur est cohérente avec le rythme du scénario de démonstration. Le trafic diminue progressivement après l'arrêt des requêtes.

## Erreurs HTTP

Le taux d'erreurs atteint environ 0,9 requête par seconde. Ces erreurs sont provoquées volontairement par des recherches de films inexistants. Le panneau confirme que l'instrumentation distingue les requêtes réussies des requêtes en erreur.

## Latence p95

La latence p95 estimée reste proche de 4,7 millisecondes pendant la démonstration. Cela signifie qu'environ 95 % des requêtes sont traitées dans ce délai ou moins, dans les conditions du test local.

## Conclusion

Les trois indicateurs confirment le bon fonctionnement de la chaîne d'observabilité : FastAPI produit les métriques, Prometheus les collecte et Grafana les visualise. Les routes techniques sont exclues des métriques métier afin de ne pas fausser les résultats.